import AppKit
import CoreGraphics
import Foundation
import IOKit

// ==============================================================================
// monitor-watcher.swift — Event-driven display & mouse app lifecycle manager
// ==============================================================================
// Keeps BetterDisplay + Hammerspoon stopped unless an external monitor is
// connected, and keeps LinearMouse stopped unless an external/Bluetooth mouse
// is connected (0% idle CPU, zero background bloat, zero Input Monitoring TCC).
//
// Usage:
//   monitor-watcher           # Run event-driven LaunchAgent daemon
//   monitor-watcher --once    # Sync once and exit
//   monitor-watcher --status  # Print current display, mouse & app status
// ==============================================================================

struct ManagedApp {
    let name: String
    let bundleId: String
    let appPath: String
}

let betterDisplayApp = ManagedApp(
    name: "BetterDisplay",
    bundleId: "pro.betterdisplay.BetterDisplay",
    appPath: "/Applications/BetterDisplay.app"
)

let hammerspoonApp = ManagedApp(
    name: "Hammerspoon",
    bundleId: "org.hammerspoon.Hammerspoon",
    appPath: "/Applications/Hammerspoon.app"
)

let linearMouseApp = ManagedApp(
    name: "LinearMouse",
    bundleId: "com.lujjjh.LinearMouse",
    appPath: "/Applications/LinearMouse.app"
)

let displayManagedApps = [betterDisplayApp, hammerspoonApp]
let mouseManagedApps = [linearMouseApp]

struct DisplayState {
    let onlineCount: Int
    let hasExternal: Bool
}

struct MouseState {
    let hasExternalMouse: Bool
    let deviceNames: [String]
}

func currentDisplayState() -> DisplayState {
    var count: UInt32 = 0
    let maxDisplays: UInt32 = 16
    var displays = [CGDirectDisplayID](repeating: 0, count: Int(maxDisplays))
    let err = CGGetOnlineDisplayList(maxDisplays, &displays, &count)
    if err != .success {
        return DisplayState(onlineCount: 1, hasExternal: false)
    }

    var external = false
    for i in 0..<Int(count) {
        if CGDisplayIsBuiltin(displays[i]) == 0 {
            external = true
            break
        }
    }
    return DisplayState(onlineCount: Int(count), hasExternal: external)
}

func isMouseProperties(_ props: [String: Any]) -> Bool {
    if let page = props["PrimaryUsagePage"] as? Int,
       let usage = props["PrimaryUsage"] as? Int,
       page == 1, usage == 2 {
        return true
    }
    if let pairs = props["DeviceUsagePairs"] as? [[String: Any]] {
        for pair in pairs {
            if let page = pair["DeviceUsagePage"] as? Int,
               let usage = pair["DeviceUsage"] as? Int,
               page == 1, usage == 2 {
                return true
            }
        }
    }
    return false
}

func isExternalMouseProperties(_ props: [String: Any]) -> Bool {
    guard isMouseProperties(props) else {
        return false
    }
    if let builtIn = props["Built-In"] as? Bool, builtIn {
        return false
    }
    if let builtInNum = props["Built-In"] as? NSNumber, builtInNum.intValue != 0 {
        return false
    }
    if let transport = props["Transport"] as? String {
        let lower = transport.lowercased()
        if lower == "spi" || lower == "internal" || lower == "spu" {
            return false
        }
    }
    if let product = props["Product"] as? String,
       product.localizedCaseInsensitiveContains("Apple Internal") {
        return false
    }
    return true
}

func currentMouseState() -> MouseState {
    var iterator: io_iterator_t = 0
    let kr = IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOHIDDevice"), &iterator)
    guard kr == KERN_SUCCESS, iterator != 0 else {
        return MouseState(hasExternalMouse: false, deviceNames: [])
    }
    defer { IOObjectRelease(iterator) }

    var names = Set<String>()
    var foundExternal = false
    while true {
        let service = IOIteratorNext(iterator)
        if service == 0 { break }
        defer { IOObjectRelease(service) }

        var propsRef: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let props = propsRef?.takeRetainedValue() as? [String: Any] else {
            continue
        }

        guard isExternalMouseProperties(props) else { continue }
        foundExternal = true
        if let product = props["Product"] as? String, !product.isEmpty {
            names.insert(product)
        } else {
            names.insert("External Mouse")
        }
    }

    return MouseState(hasExternalMouse: foundExternal, deviceNames: names.sorted())
}

func drainIterator(_ iter: io_iterator_t) {
    while true {
        let obj = IOIteratorNext(iter)
        if obj == 0 { break }
        IOObjectRelease(obj)
    }
}

func isRunning(bundleId: String) -> Bool {
    !NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).isEmpty
}

func logMsg(_ text: String) {
    let fmt = ISO8601DateFormatter()
    fmt.formatOptions = [.withInternetDateTime]
    print("[\(fmt.string(from: Date()))] \(text)")
}

@MainActor
final class MonitorWatcher {
    static let shared = MonitorWatcher()

    private var isAsleep = false
    private var pendingDisplayWork: DispatchWorkItem?
    private var pendingDisplayToken: UUID?
    private var pendingMouseWork: DispatchWorkItem?
    private var pendingMouseToken: UUID?
    private var driftTimer: DispatchSourceTimer?
    private var screenParamObserver: NSObjectProtocol?
    private var sigTermSource: DispatchSourceSignal?
    private var sigIntSource: DispatchSourceSignal?
    private var reconfigRegistered = false
    private var ioNotifyPort: IONotificationPortRef?
    private var hidAddedIter: io_iterator_t = 0
    private var hidRemovedIter: io_iterator_t = 0

    private init() {}

    func launchQuietly(_ app: ManagedApp, completion: (() -> Void)? = nil) {
        if isRunning(bundleId: app.bundleId) {
            completion?()
            return
        }
        guard FileManager.default.fileExists(atPath: app.appPath) else {
            logMsg("SKIP \(app.name) not found at \(app.appPath)")
            completion?()
            return
        }

        let url = URL(fileURLWithPath: app.appPath)
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        config.hides = false

        NSWorkspace.shared.openApplication(at: url, configuration: config) { _, error in
            if let error {
                logMsg("WARN failed to launch \(app.name): \(error.localizedDescription)")
            } else {
                logMsg("Launched \(app.name)")
            }
            completion?()
        }
    }

    func quitGracefully(_ app: ManagedApp) {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleId)
        guard !running.isEmpty else { return }
        for instance in running {
            if instance.terminate() {
                logMsg("Requested graceful quit for \(app.name)")
            } else {
                logMsg("WARN terminate() returned false for \(app.name)")
            }
        }
    }

    func syncDisplays(reason: String, completion: (() -> Void)? = nil) {
        if isAsleep {
            logMsg("Skipping display sync (\(reason)): system/displays asleep")
            completion?()
            return
        }

        let state = currentDisplayState()
        logMsg("Display sync (\(reason)): online=\(state.onlineCount) external_display=\(state.hasExternal)")

        if state.hasExternal {
            let group = DispatchGroup()
            for app in displayManagedApps {
                group.enter()
                launchQuietly(app) {
                    group.leave()
                }
            }
            group.notify(queue: .main) {
                completion?()
            }
        } else {
            for app in displayManagedApps.reversed() {
                quitGracefully(app)
            }
            completion?()
        }
    }

    func syncMice(reason: String, completion: (() -> Void)? = nil) {
        if isAsleep {
            logMsg("Skipping mouse sync (\(reason)): system/displays asleep")
            completion?()
            return
        }

        let mouse = currentMouseState()
        let namesText = mouse.deviceNames.joined(separator: ",")
        logMsg("Mouse sync (\(reason)): external_mouse=\(mouse.hasExternalMouse)(\(namesText))")

        if mouse.hasExternalMouse {
            let group = DispatchGroup()
            for app in mouseManagedApps {
                group.enter()
                launchQuietly(app) {
                    group.leave()
                }
            }
            group.notify(queue: .main) {
                completion?()
            }
        } else {
            for app in mouseManagedApps.reversed() {
                quitGracefully(app)
            }
            completion?()
        }
    }

    func syncApps(reason: String, completion: (() -> Void)? = nil) {
        if isAsleep {
            logMsg("Skipping sync (\(reason)): system/displays asleep")
            completion?()
            return
        }

        let group = DispatchGroup()
        group.enter()
        syncDisplays(reason: reason) {
            group.leave()
        }
        group.enter()
        syncMice(reason: reason) {
            group.leave()
        }
        group.notify(queue: .main) {
            completion?()
        }
    }

    func scheduleDisplaySync(delay: TimeInterval, reason: String) {
        pendingDisplayWork?.cancel()
        let token = UUID()
        pendingDisplayToken = token
        let item = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                if self.pendingDisplayToken == token {
                    self.pendingDisplayWork = nil
                    self.pendingDisplayToken = nil
                }
                self.syncDisplays(reason: reason)
            }
        }
        pendingDisplayWork = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    func scheduleMouseSync(delay: TimeInterval, reason: String) {
        pendingMouseWork?.cancel()
        let token = UUID()
        pendingMouseToken = token
        let item = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                if self.pendingMouseToken == token {
                    self.pendingMouseWork = nil
                    self.pendingMouseToken = nil
                }
                self.syncMice(reason: reason)
            }
        }
        pendingMouseWork = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    func scheduleFullSync(delay: TimeInterval, reason: String) {
        scheduleDisplaySync(delay: delay, reason: reason)
        scheduleMouseSync(delay: delay, reason: reason)
    }

    func reconcileDriftIfNeeded() {
        guard !isAsleep else { return }

        if pendingDisplayWork == nil {
            let hasExt = currentDisplayState().hasExternal
            let displayDrifted = displayManagedApps.contains { app in
                FileManager.default.fileExists(atPath: app.appPath) && isRunning(bundleId: app.bundleId) != hasExt
            }
            if displayDrifted {
                syncDisplays(reason: "drift-check")
            }
        }

        if pendingMouseWork == nil {
            let hasMouse = currentMouseState().hasExternalMouse
            let mouseDrifted = mouseManagedApps.contains { app in
                FileManager.default.fileExists(atPath: app.appPath) && isRunning(bundleId: app.bundleId) != hasMouse
            }
            if mouseDrifted {
                syncMice(reason: "drift-check")
            }
        }
    }

    func stopDaemon() {
        driftTimer?.cancel()
        driftTimer = nil
        pendingDisplayWork?.cancel()
        pendingDisplayWork = nil
        pendingDisplayToken = nil
        pendingMouseWork?.cancel()
        pendingMouseWork = nil
        pendingMouseToken = nil
        NSApplication.shared.stop(nil)
        if let wakeupEvent = NSEvent.otherEvent(
            with: .applicationDefined,
            location: .zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 0,
            data1: 0,
            data2: 0
        ) {
            NSApplication.shared.postEvent(wakeupEvent, atStart: true)
        }
    }

    func handleDisplayReconfig() {
        let state = currentDisplayState()
        let delay: TimeInterval = state.hasExternal ? 1.0 : 4.0
        scheduleDisplaySync(delay: delay, reason: "display-reconfig")
    }

    func handleMouseReconfig() {
        let state = currentMouseState()
        let delay: TimeInterval = state.hasExternalMouse ? 1.0 : 4.0
        scheduleMouseSync(delay: delay, reason: "mouse-reconfig")
    }

    func setupHIDMonitor() {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else {
            logMsg("WARN IONotificationPortCreate failed")
            return
        }
        ioNotifyPort = port

        let runLoopSource = IONotificationPortGetRunLoopSource(port).takeUnretainedValue()
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, CFRunLoopMode.defaultMode)

        let krAdd = IOServiceAddMatchingNotification(
            port,
            kIOPublishNotification,
            IOServiceMatching("IOHIDDevice"),
            ioServiceCallback,
            nil,
            &hidAddedIter
        )
        if krAdd == KERN_SUCCESS, hidAddedIter != 0 {
            drainIterator(hidAddedIter)
        } else {
            logMsg("WARN IOServiceAddMatchingNotification(publish) failed: \(krAdd)")
        }

        let krRem = IOServiceAddMatchingNotification(
            port,
            kIOTerminatedNotification,
            IOServiceMatching("IOHIDDevice"),
            ioServiceCallback,
            nil,
            &hidRemovedIter
        )
        if krRem == KERN_SUCCESS, hidRemovedIter != 0 {
            drainIterator(hidRemovedIter)
        } else {
            logMsg("WARN IOServiceAddMatchingNotification(terminate) failed: \(krRem)")
        }
    }

    func runDaemon() {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        signal(SIGTERM, SIG_IGN)
        signal(SIGINT, SIG_IGN)

        let termSrc = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        termSrc.setEventHandler {
            logMsg("Received SIGTERM; exiting monitor-watcher")
            Task { @MainActor in
                MonitorWatcher.shared.stopDaemon()
            }
        }
        termSrc.resume()
        sigTermSource = termSrc

        let intSrc = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        intSrc.setEventHandler {
            logMsg("Received SIGINT; exiting monitor-watcher")
            Task { @MainActor in
                MonitorWatcher.shared.stopDaemon()
            }
        }
        intSrc.resume()
        sigIntSource = intSrc

        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in
                MonitorWatcher.shared.isAsleep = true
                MonitorWatcher.shared.pendingDisplayWork?.cancel()
                MonitorWatcher.shared.pendingDisplayWork = nil
                MonitorWatcher.shared.pendingDisplayToken = nil
                MonitorWatcher.shared.pendingMouseWork?.cancel()
                MonitorWatcher.shared.pendingMouseWork = nil
                MonitorWatcher.shared.pendingMouseToken = nil
                logMsg("System will sleep; pausing sync")
            }
        }
        nc.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in
                MonitorWatcher.shared.isAsleep = true
                MonitorWatcher.shared.pendingDisplayWork?.cancel()
                MonitorWatcher.shared.pendingDisplayWork = nil
                MonitorWatcher.shared.pendingDisplayToken = nil
                MonitorWatcher.shared.pendingMouseWork?.cancel()
                MonitorWatcher.shared.pendingMouseWork = nil
                MonitorWatcher.shared.pendingMouseToken = nil
                logMsg("Displays did sleep; pausing sync")
            }
        }
        nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in
                MonitorWatcher.shared.isAsleep = false
                MonitorWatcher.shared.scheduleFullSync(delay: 6.0, reason: "system-wake")
            }
        }
        nc.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in
                MonitorWatcher.shared.isAsleep = false
                MonitorWatcher.shared.scheduleFullSync(delay: 6.0, reason: "screens-wake")
            }
        }

        screenParamObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                MonitorWatcher.shared.handleDisplayReconfig()
            }
        }

        let err = CGDisplayRegisterReconfigurationCallback(displayReconfigCallback, nil)
        if err == .success {
            reconfigRegistered = true
        } else {
            logMsg("WARN CGDisplayRegisterReconfigurationCallback failed: \(err.rawValue)")
        }

        setupHIDMonitor()

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + 20, repeating: .seconds(20), leeway: .seconds(5))
        timer.setEventHandler {
            Task { @MainActor in
                MonitorWatcher.shared.reconcileDriftIfNeeded()
            }
        }
        timer.resume()
        driftTimer = timer

        logMsg("monitor-watcher daemon started")
        syncApps(reason: "startup")
        app.run()

        if let observer = screenParamObserver {
            NotificationCenter.default.removeObserver(observer)
            screenParamObserver = nil
        }
        driftTimer?.cancel()
        driftTimer = nil
        if reconfigRegistered {
            CGDisplayRemoveReconfigurationCallback(displayReconfigCallback, nil)
        }
        if hidAddedIter != 0 { IOObjectRelease(hidAddedIter) }
        if hidRemovedIter != 0 { IOObjectRelease(hidRemovedIter) }
        if let port = ioNotifyPort { IONotificationPortDestroy(port) }
    }
}

let displayReconfigCallback: CGDisplayReconfigurationCallBack = { _, flags, _ in
    if flags.contains(.beginConfigurationFlag) {
        return
    }
    Task { @MainActor in
        MonitorWatcher.shared.handleDisplayReconfig()
    }
}

let ioServiceCallback: IOServiceMatchingCallback = { _, iterator in
    drainIterator(iterator)
    Task { @MainActor in
        MonitorWatcher.shared.handleMouseReconfig()
    }
}

setbuf(stdout, nil)
setbuf(stderr, nil)

let args = Array(CommandLine.arguments.dropFirst())
if args.contains("--status") {
    let display = currentDisplayState()
    let mouse = currentMouseState()
    let namesText = mouse.deviceNames.joined(separator: ",")
    let bd = isRunning(bundleId: betterDisplayApp.bundleId) ? "running" : "stopped"
    let hs = isRunning(bundleId: hammerspoonApp.bundleId) ? "running" : "stopped"
    let lm = isRunning(bundleId: linearMouseApp.bundleId) ? "running" : "stopped"
    print("displays=\(display.onlineCount) external_display=\(display.hasExternal) external_mouse=\(mouse.hasExternalMouse)(\(namesText)) betterdisplay=\(bd) hammerspoon=\(hs) linearmouse=\(lm)")
    exit(0)
} else if args.contains("--once") {
    var done = false
    MainActor.assumeIsolated {
        MonitorWatcher.shared.syncApps(reason: "once") {
            done = true
        }
    }
    let deadline = Date().addingTimeInterval(3.0)
    while !done && Date() < deadline {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(0)
} else if args.contains("--help") || args.contains("-h") {
    print("""
    Usage: monitor-watcher [--once | --status | --help]
      (default)  Run event-driven LaunchAgent daemon
      --once     Sync BetterDisplay, Hammerspoon & LinearMouse once and exit
      --status   Print current display, mouse & app status and exit
    """)
    exit(0)
} else {
    MainActor.assumeIsolated {
        MonitorWatcher.shared.runDaemon()
    }
}
