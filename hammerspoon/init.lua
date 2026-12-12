-- ============================================
-- HAMMERSPOON FFM: Focus Follows Mouse + Productivity Hotkeys
-- Optimized for performance, memory efficiency, and battery life.
-- Managed automatically by `monitor-watcher` (runs only when an external
-- monitor is connected; stopped on battery with built-in screen only).
--
-- Active Hotkeys:
--   ⌃⌥⌘ R     reload config       ⌃⌥⌘ T   toggle FFM on/off
--   ⌃⌥⌘ D     show debug state    ⌃⌥⌘ C   clear focus memory
--   ⌃⌥⌘ ↑/↓   throw window to north/south monitor
--   ⌃⌥⌘ V     paste clipboard as keystrokes (bypasses paste-blocked inputs)
--   ⌃⌥ G/V/A/C/O  jump to Ghostty / VS Code / Antigravity / Chrome / Obsidian
--
-- Set CONFIG.debugConsole = true for verbose logging in the Hammerspoon console.
-- Requires Hammerspoon to have Accessibility permission
-- (System Settings → Privacy & Security → Accessibility).
--
-- Known limitations:
--   * Windows that an app does not expose through Accessibility cannot be
--     selected by this config.
--   * Only windows on currently visible Spaces are eligible. Focus memory
--     must not switch Spaces when the pointer enters another monitor.
-- ============================================

-- ============================================
-- CONFIGURATION
-- ============================================
local CONFIG = {
    debounceSeconds = 0.06,
    focusRetrySeconds = 0.3,         -- Allow time for macOS to activate the requested window
    maxFocusAttempts = 3,           -- Limit retries when no window can be focused
    pollInterval = 2.0,              -- Reduced to 2s for battery savings (was 1.0)
    debugConsole = false,            -- Set to true for troubleshooting
    showAlerts = false,
    maxScreenMemory = 5,             -- Limit focus memory to prevent unbounded growth
    dragDebounceSeconds = 0.3,       -- Wait after cross-screen drag before focusing
    dragEndDetectSeconds = 0.1,      -- Settle time after mouse-up before treating drag as ended
    clickCooldownSeconds = 0.2,      -- Defer FFM briefly after mouse click
    persistEnabled = true,           -- Remember on/off state across reloads (hs.settings)

    -- Alert durations (seconds)
    alertShort = 0.5,
    alertNormal = 1.0,
    alertLong = 3.0,

    -- Hotkeys
    hotkeys = {
        mods        = {"ctrl", "alt", "cmd"},
        reload      = "R",
        toggle      = "T",
        debug       = "D",
        clearMemory = "C",
    },

    excludeApps = {
        "Alfred",
        "Apps",
        "Dock",
        "Raycast",
        "Spotlight",
        "Notification Center",
        "Control Center",
        "BetterDisplay",
        "LinearMouse",
    }
}

local SETTINGS_KEY = "ffm.enabled"

-- ============================================
-- IMPORTS (aliased for readability)
-- ============================================
local mouse       = hs.mouse
local window      = hs.window
local screen      = hs.screen
local timer       = hs.timer
local eventtap    = hs.eventtap
local alert       = hs.alert
local hotkey      = hs.hotkey
local caffeinate  = hs.caffeinate
local application = hs.application
local uielement   = hs.uielement

-- Load IPC so the `hs` command-line tool can introspect this instance,
-- e.g. `hs -c "hs.accessibilityState()"`. Wrapped in pcall so a missing
-- module never breaks config loading.
pcall(require, "hs.ipc")

-- Safe logger: hs.printf treats arg #1 as a format string, so a value
-- containing a literal '%' would error/garble. Always format as a plain string.
local function log(s)
    hs.printf("%s", tostring(s))
end

-- ============================================
-- STATE
-- ============================================
local state = {
    -- Restore persisted on/off state; default ON when nothing stored.
    enabled = (not CONFIG.persistEnabled) or (hs.settings.get(SETTINGS_KEY) ~= false),
    lastScreen = mouse.absolutePosition() and mouse.getCurrentScreen() or nil,
    lastScreenFrame = nil,           -- Cached {x1, y1, x2, y2} (1px inset) of lastScreen:fullFrame()
    focusTimer = nil,
    mouseWatcher = nil,
    pollTimer = nil,
    screenWatcher = nil,
    caffeinateWatcher = nil,         -- Watcher for display/system sleep & lock
    appWatcher = nil,                -- Frontmost-app watcher (replaces hs.window.filter)
    uiWatcher = nil,                 -- Single AX watcher on frontmost app
    uiWatcherPid = nil,              -- PID currently observed by state.uiWatcher
    appAttachTimer = nil,            -- Bounded retry timer when a newly launched app opens late
    lastFocusedWindow = {},          -- {[screenId] = window}
    lastFocusedTime = {},            -- {[screenId] = monotonic seconds} for LRU eviction
    isDragging = false,              -- Track if currently dragging
    displayAsleep = false,           -- Track display sleep
    systemAsleep = false,            -- Track system sleep (handles DarkWake)
    screenLocked = false,            -- Track screen lock independently of display wake
    dragStartScreen = nil,           -- Screen where current button press/drag started
    dragEndTimer = nil,              -- Timer for drag end detection
    lastClickTime = -math.huge,       -- Monotonic time of last mouse press/release
}

-- ============================================
-- UTILITY FUNCTIONS
-- ============================================

-- Safe screen identifier (handles nil)
local function screenId(s)
    return s and (s:id() or tostring(s)) or "nil"
end

-- Compare two screens for equality (do NOT rely on `==` for hs.screen)
local function screensEqual(s1, s2)
    if not (s1 and s2) then return false end
    return s1:id() == s2:id()
end

-- True when 2+ monitors are connected (monitor-only FFM is idle on 1 monitor)
local function hasMultipleScreens()
    if type(screen.allScreens) ~= "function" then return true end
    local ok, screens = pcall(screen.allScreens)
    return not ok or type(screens) ~= "table" or #screens > 1
end

local function isPausedForSleep()
    return state.displayAsleep or state.systemAsleep or state.screenLocked
end

-- Update lastScreen and cache its 1px-inset fullFrame bounds for fast Lua checks
local function updateLastScreen(sc)
    state.lastScreen = sc
    state.lastScreenFrame = nil
    if sc then
        local ok, f = pcall(function() return sc.fullFrame and sc:fullFrame() end)
        if ok and f and f.x and f.y and f.w and f.h and f.w > 2 and f.h > 2 then
            -- Inset by 1px so boundary pixels fall through to mouse.getCurrentScreen()
            state.lastScreenFrame = {
                x1 = f.x + 1,
                y1 = f.y + 1,
                x2 = f.x + f.w - 1,
                y2 = f.y + f.h - 1,
            }
        end
    end
end

-- Fast O(1) check whether a point is strictly inside a cached inset screen frame
local function pointInScreenFrame(pt, f)
    if not (pt and f) then return false end
    local x, y = pt.x or pt[1], pt.y or pt[2]
    if not (x and y) then return false end
    return x > f.x1 and x < f.x2 and y > f.y1 and y < f.y2
end

-- Safe application name for a window (application() can be nil or throw AX error)
local function appName(w)
    if not w then return "?" end
    local ok, name = pcall(function()
        local app = w:application()
        return app and app:name()
    end)
    return (ok and name) or "?"
end

-- Transient system/utility apps ignored by default (replaces hs.window.filter's
-- default exclusion list without creating global AX observers across all apps).
local DEFAULT_TRANSIENT_APPS = {
    ["loginwindow"] = true,
    ["ScreenSaverEngine"] = true,
    ["PressAndHold"] = true,
    ["PopClip"] = true,
    ["Isolator"] = true,
    ["CheatSheet"] = true,
    ["CornerClickBG"] = true,
    ["Alfred 2"] = true,
    ["Moom"] = true,
    ["CursorSense Manager"] = true,
    ["Music Manager"] = true,
    ["Google Drive"] = true,
    ["Dropbox"] = true,
    ["1Password mini"] = true,
    ["Colors for Hue"] = true,
    ["MacID"] = true,
    ["CrashPlan menu bar"] = true,
    ["Flux"] = true,
    ["Jettison"] = true,
    ["Bartender"] = true,
    ["SystemPal"] = true,
    ["BetterSnapTool"] = true,
    ["Grandview"] = true,
    ["Radium"] = true,
    ["MenuMetersApp"] = true,
    ["DemoPro"] = true,
}

-- Check if app is in exclusion list
local function isExcludedApp(name)
    if not name then return false end
    if DEFAULT_TRANSIENT_APPS[name] then return true end
    for _, excluded in ipairs(CONFIG.excludeApps) do
        if name == excluded then return true end
    end
    return false
end

-- Check if window is a valid focus candidate
local function isCandidate(w, sc)
    if not w then return false end
    -- A window can disappear between enumeration and any AX query.
    local ok, valid = pcall(function()
        if not w:id() then return false end
        if not w:isVisible() or w:isMinimized() or not w:isStandard() then return false end
        local app = w:application()
        if not app or isExcludedApp(app:name()) then return false end
        return not sc or screensEqual(w:screen(), sc)
    end)
    return ok and valid
end

-- Window userdata can change between enumerations; compare live IDs instead.
local function windowId(w)
    if not w then return nil end
    local ok, id = pcall(function() return w:id() end)
    return ok and id or nil
end

-- Point-in-rectangle collision detection
local function pointInRect(pt, rect)
    if not (pt and rect) then return false end
    local x, y = pt.x or pt[1], pt.y or pt[2]
    local rx, ry, rw, rh = rect.x, rect.y, rect.w, rect.h
    if not (x and y and rx and ry and rw and rh) then return false end
    return x >= rx and x <= (rx + rw) and y >= ry and y <= (ry + rh)
end

local function nowSeconds()
    return timer.absoluteTime() / 1000000000
end

-- Remember window with LRU memory cap to prevent unbounded growth
local function rememberWindow(scId, win)
    state.lastFocusedWindow[scId] = win
    state.lastFocusedTime[scId] = nowSeconds()

    -- Count entries
    local count = 0
    for _ in pairs(state.lastFocusedWindow) do count = count + 1 end

    -- Clean up least-recently-used screen if limit exceeded
    if count > CONFIG.maxScreenMemory then
        local oldestKey, oldestTime = nil, math.huge
        for k in pairs(state.lastFocusedWindow) do
            if k ~= scId then  -- Don't remove what we just added
                local t = state.lastFocusedTime[k] or -math.huge
                if t < oldestTime then
                    oldestTime = t
                    oldestKey = k
                end
            end
        end
        if oldestKey ~= nil then
            state.lastFocusedWindow[oldestKey] = nil
            state.lastFocusedTime[oldestKey] = nil
            if CONFIG.debugConsole then
                log("Cleaned up focus memory for old screen: " .. tostring(oldestKey))
            end
        end
    end
end

-- ============================================
-- WINDOW MANAGEMENT
-- ============================================

-- Get current-Space candidates in actual front-to-back order.
-- Returns (validWindows, enumeratedOk) so callers distinguish an empty screen from an AX error.
local function getValidWindowsOnScreen(sc)
    if not sc then return {}, false end
    local validWindows = {}

    -- Query orderedWindows() only when a focus change is about to happen,
    -- returning current-Space windows in actual front-to-back order.
    local ok, windows = pcall(window.orderedWindows)
    if not ok then
        if CONFIG.debugConsole then log("Window enumeration failed: " .. tostring(windows)) end
        return validWindows, false
    end

    for _, w in ipairs(windows) do
        if isCandidate(w, sc) then
            table.insert(validWindows, w)
        end
    end

    return validWindows, true
end

-- Find topmost window under cursor on given screen
local function windowUnderPointOnScreen(pt, sc, candidates)
    if not (pt and sc) then return nil end

    local validWindows = candidates or getValidWindowsOnScreen(sc)

    for _, w in ipairs(validWindows) do
        local ok, f = pcall(function() return w:frame() end)
        if ok and pointInRect(pt, f) then
            return w
        end
    end

    return nil
end

local function mouseButtonsDown()
    for _, pressed in pairs(eventtap.checkMouseButtons()) do
        if pressed then return true end
    end
    return false
end

local function canFocus(sc, prioritizeCursor)
    return state.enabled and not isPausedForSleep() and not state.isDragging and not mouseButtonsDown()
        and screensEqual(sc, mouse.getCurrentScreen())
        and (prioritizeCursor or nowSeconds() - state.lastClickTime >= CONFIG.clickCooldownSeconds)
end

-- Request focus in priority order. The timer separately confirms activation.
local function focusWindowOnScreen(sc, prioritizeCursor, failedIds)
    -- Never steal focus while a transient overlay/launcher (Apps, Spotlight,
    -- BetterDisplay popover, Control Center, etc.) is frontmost on any monitor.
    local okFront, frontApp = pcall(application.frontmostApplication)
    if okFront and frontApp and isExcludedApp(frontApp:name()) then
        if CONFIG.debugConsole then
            log("Skipping focus - excluded frontmost app (" .. tostring(frontApp:name()) .. ") is active")
        end
        return nil, true
    end

    -- Don't steal focus from fullscreen windows or active excluded overlays on this screen.
    local scId = screenId(sc)
    local okCurrent, skipReason, currentWin = pcall(function()
        local focused = window.focusedWindow()
        if not focused or not screensEqual(focused:screen(), sc) then
            return nil
        end
        local app = focused:application()
        if app and isExcludedApp(app:name()) then
            return "excluded"
        end
        local fsOk, isFs = pcall(function() return focused:isFullScreen() end)
        if fsOk and isFs then
            return "fullscreen"
        end
        return nil, focused
    end)
    if okCurrent and skipReason then
        if CONFIG.debugConsole then
            log("Skipping focus - " .. skipReason .. " window is active on this screen")
        end
        return nil, true -- A protected window needs no retry.
    end

    -- Compute candidate list once and reuse across all checks below.
    local validWindows, enumeratedOk = getValidWindowsOnScreen(sc)
    if enumeratedOk and #validWindows == 0 then
        if CONFIG.debugConsole then
            log("Skipping focus - no eligible windows on screen " .. scId)
        end
        return nil, true
    end
    local currentWinId = okCurrent and windowId(currentWin) or nil
    local rememberedId = windowId(state.lastFocusedWindow[scId])
    local remembered
    for _, candidate in ipairs(validWindows) do
        local cid = windowId(candidate)
        if currentWinId and cid == currentWinId then
            rememberWindow(scId, candidate)
            if CONFIG.debugConsole then
                log("Skipping focus - " .. appName(candidate) .. " is already focused on screen " .. scId)
            end
            return nil, true
        end
        if not remembered and rememberedId and cid == rememberedId then
            remembered = candidate
        end
    end
    local underCursor = windowUnderPointOnScreen(mouse.absolutePosition(), sc, validWindows)
    if state.lastFocusedWindow[scId] and not rememberedId then
        state.lastFocusedWindow[scId] = nil
        state.lastFocusedTime[scId] = nil
    end

    local ordered, previouslyFailed, seen = {}, {}, {}
    local function addCandidate(w)
        local id = windowId(w)
        if not id or seen[id] then return end
        seen[id] = true
        local list = failedIds[id] and previouslyFailed or ordered
        list[#list + 1] = { window = w, id = id }
    end
    if prioritizeCursor then addCandidate(underCursor) end
    addCandidate(remembered)
    addCandidate(underCursor)
    for _, w in ipairs(validWindows) do addCandidate(w) end
    for _, candidate in ipairs(previouslyFailed) do ordered[#ordered + 1] = candidate end

    for _, candidate in ipairs(ordered) do
        if not canFocus(sc, prioritizeCursor) then return nil, true end
        local w = candidate.window
        if isCandidate(w, sc) then
            local ok, requested = pcall(function()
                -- AX queries can block while the pointer or buttons change.
                if not canFocus(sc, prioritizeCursor) then return false end
                w:raise()
                if not canFocus(sc, prioritizeCursor) then return false end
                w:focus()
                return true
            end)
            if ok and requested then return candidate end
        end
    end

    if CONFIG.debugConsole then
        log("No focus request could be made on screen " .. scId)
    end
end

local function confirmFocus(sc, candidate)
    local ok, focused = pcall(window.focusedWindow)
    if not ok or windowId(focused) ~= candidate.id then return false end
    rememberWindow(screenId(sc), candidate.window)
    if CONFIG.debugConsole or CONFIG.showAlerts then
        local nameOk, name = pcall(appName, candidate.window)
        if nameOk then
            if CONFIG.debugConsole then log("Focused " .. name .. " on screen " .. screenId(sc)) end
            if CONFIG.showAlerts then alert.show(name, CONFIG.alertShort) end
        end
    end
    return true
end

local function cancelFocus()
    if state.focusTimer then
        state.focusTimer:stop()
        state.focusTimer = nil
    end
end

local function cancelDragEnd()
    if state.dragEndTimer then
        state.dragEndTimer:stop()
        state.dragEndTimer = nil
    end
end

-- Recheck interaction state when the timer fires, not only when it is queued.
local function scheduleFocus(sc, prioritizeCursor, delay)
    cancelFocus()
    if not state.enabled or not sc then return end

    local attempts, failedIds, requested = 0, {}, nil
    local function attemptFocus()
        state.focusTimer = nil
        if not canFocus(sc, prioritizeCursor) then return end
        if requested then
            if confirmFocus(sc, requested) then return end
            failedIds[requested.id] = true
        end
        if attempts >= CONFIG.maxFocusAttempts then return end

        attempts = attempts + 1
        local ok, candidate, stop = pcall(focusWindowOnScreen, sc, prioritizeCursor, failedIds)
        if not ok then log("FFM focus failed: " .. tostring(candidate)) end
        if stop then return end
        requested = ok and candidate or nil
        if requested and confirmFocus(sc, requested) then return end
        if requested or attempts < CONFIG.maxFocusAttempts then
            state.focusTimer = timer.doAfter(CONFIG.focusRetrySeconds, attemptFocus)
        end
    end
    state.focusTimer = timer.doAfter(delay or CONFIG.debounceSeconds, attemptFocus)
end

-- Snapshot the currently focused window if it belongs to `sc`, in case
-- app/UI focus watchers missed or delayed the focus event before leaving that screen.
local function rememberScreenFocus(sc)
    if not sc then return end
    local ok, focused = pcall(window.focusedWindow)
    if ok and focused and isCandidate(focused, sc) then
        rememberWindow(screenId(sc), focused)
    end
end

-- Handle plain mouse-move screen change (defers focus if click cooldown is active)
local function handleScreenChange(cur, source)
    if not state.enabled or state.isDragging or mouseButtonsDown() then return end
    state.dragStartScreen = nil
    if not cur or screensEqual(cur, state.lastScreen) then return end

    local prevScreen = state.lastScreen
    if prevScreen then
        timer.doAfter(0, function()
            rememberScreenFocus(prevScreen)
        end)
    end
    updateLastScreen(cur)
    local elapsed = nowSeconds() - state.lastClickTime
    if elapsed < CONFIG.clickCooldownSeconds then
        local remaining = CONFIG.clickCooldownSeconds - elapsed
        if CONFIG.debugConsole then
            log(string.format("Screen change during click cooldown (%s): %s -> %s (deferring %.2fs)",
                source, screenId(prevScreen), screenId(cur), remaining))
        end
        -- Add a small margin so timer jitter or float rounding doesn't trip clickCooldownSeconds in canFocus.
        scheduleFocus(cur, false, math.max(CONFIG.debounceSeconds, remaining + 0.005))
        return
    end

    if CONFIG.debugConsole then
        log(string.format("Screen change detected (%s): %s -> %s",
            source, screenId(prevScreen), screenId(cur)))
    end
    scheduleFocus(cur, false)
end

-- Handle drag end: keep focus on the dragged window if it settled on the target
-- monitor; otherwise fall back to focusing the window under the cursor.
local function onDragEnd()
    if state.enabled and state.isDragging and not mouseButtonsDown() then
        local startScreen = state.dragStartScreen
        state.isDragging = false
        state.dragStartScreen = nil
        local cur = mouse.getCurrentScreen()
        updateLastScreen(cur)

        if cur and startScreen and not screensEqual(cur, startScreen) then
            local okFocus, focused = pcall(window.focusedWindow)
            if okFocus and focused and isCandidate(focused, cur) then
                rememberWindow(screenId(cur), focused)
                if CONFIG.debugConsole then
                    log("Cross-screen drag ended; keeping focus on " .. appName(focused))
                end
            else
                if CONFIG.debugConsole then
                    log("Cross-screen drag ended, focusing window under cursor")
                end
                -- Use longer debounce for drag to let window settle
                scheduleFocus(cur, true, CONFIG.dragDebounceSeconds)
            end
        elseif CONFIG.debugConsole then
            log("Same-screen drag ended, skipping FFM")
        end
    end
end

-- ============================================
-- EVENT WATCHERS
-- ============================================

local syncActiveState

-- Create mouse movement watcher
local function createMouseWatcher()
    local types = eventtap.event.types

    return eventtap.new({
        types.mouseMoved,
        types.leftMouseDown,  -- Track all buttons for cooldown/cancellation
        types.rightMouseDown,
        types.otherMouseDown,
        types.leftMouseDragged,
        types.rightMouseDragged,
        types.otherMouseDragged,
        types.leftMouseUp,
        types.rightMouseUp,
        types.otherMouseUp
    }, function(e)
        if not state.enabled then return false end

        local eventType = e:getType()

        -- Track click time and origin screen
        if eventType == types.leftMouseDown or
           eventType == types.rightMouseDown or
           eventType == types.otherMouseDown then
            cancelFocus()
            cancelDragEnd()
            state.isDragging = false
            local cur = mouse.getCurrentScreen()
            state.dragStartScreen = cur
            state.lastClickTime = nowSeconds()
            updateLastScreen(cur)
            return false  -- Don't block the click

        -- Detect drag events without synchronous AX/screen lookups inside the tap
        elseif eventType == types.leftMouseDragged or
               eventType == types.rightMouseDragged or
               eventType == types.otherMouseDragged then
            if not state.isDragging then
                state.isDragging = true
                cancelFocus()
                cancelDragEnd()
                if not state.dragStartScreen then
                    state.dragStartScreen = state.lastScreen
                end
            end
            return false

        -- Detect drag end
        elseif eventType == types.leftMouseUp or
               eventType == types.rightMouseUp or
               eventType == types.otherMouseUp then
            -- The tap can see a release even when it missed the press.
            cancelFocus()
            cancelDragEnd()
            state.lastClickTime = nowSeconds()
            local cur = mouse.getCurrentScreen()
            updateLastScreen(cur)
            if state.isDragging then
                if cur and state.dragStartScreen and not screensEqual(cur, state.dragStartScreen) then
                    state.dragEndTimer = timer.doAfter(CONFIG.dragEndDetectSeconds, function()
                        state.dragEndTimer = nil
                        onDragEnd()
                    end)
                elseif not mouseButtonsDown() then
                    state.isDragging = false
                    state.dragStartScreen = nil
                end
            elseif not mouseButtonsDown() then
                state.dragStartScreen = nil
            end

        -- Monitor-only movement check: O(1) bounds test skips getCurrentScreen() inside lastScreen
        else
            local f = state.lastScreenFrame
            if f then
                local pos = (e.location and e:location()) or mouse.absolutePosition()
                if pointInScreenFrame(pos, f) then
                    return false
                end
            end
            local cur = mouse.getCurrentScreen()
            if cur and not screensEqual(cur, state.lastScreen) then
                handleScreenChange(cur, "event")
            end
        end

        return false
    end)
end

-- Create polling fallback timer
local function createPollTimer()
    return timer.new(CONFIG.pollInterval, function()
        if not state.enabled then return end
        -- Recover if macOS silently disabled the event tap after sleep or timeout.
        if state.mouseWatcher and not state.mouseWatcher:isEnabled() then
            state.mouseWatcher:start()
        end
        if mouseButtonsDown() then return end
        if state.isDragging then
            -- Recover if the event tap missed mouse-up (e.g. during sleep).
            if not state.dragEndTimer then onDragEnd() end
            return
        end
        if state.lastScreenFrame and pointInScreenFrame(mouse.absolutePosition(), state.lastScreenFrame) then
            return
        end
        local cur = mouse.getCurrentScreen()
        handleScreenChange(cur, "poll")
    end)
end

-- Create screen configuration watcher
local function createScreenWatcher()
    return screen.watcher.new(function()
        if not state.enabled then return end
        if CONFIG.debugConsole then
            log("Screen configuration changed (wake/sleep/connect/disconnect)")
        end
        if not syncActiveState() then return end
        if not isPausedForSleep() and hasMultipleScreens()
            and state.lastScreen and not state.isDragging and not mouseButtonsDown() then
            scheduleFocus(state.lastScreen, false)
        end
    end)
end

-- Pause active watchers when displays sleep, system sleeps, or screen locks
local function createCaffeinateWatcher()
    if not (caffeinate and caffeinate.watcher) then return nil end
    local cw = caffeinate.watcher
    return cw.new(function(event)
        if not state.enabled then return end
        if event == cw.screensDidSleep then
            state.displayAsleep = true
        elseif event == cw.systemWillSleep then
            state.systemAsleep = true
        elseif event == cw.screensDidLock then
            state.screenLocked = true
        elseif event == cw.screensDidWake then
            state.displayAsleep = false
            state.systemAsleep = false
        elseif event == cw.systemDidWake then
            state.systemAsleep = false
        elseif event == cw.screensDidUnlock then
            state.screenLocked = false
            state.displayAsleep = false
            state.systemAsleep = false
        else
            return
        end
        if CONFIG.debugConsole then
            log(string.format("FFM power event (%s); paused = %s",
                tostring(event), tostring(isPausedForSleep())))
        end
        syncActiveState()
    end)
end

-- Track focus memory without hs.window.filter (avoids global AX observers
-- and wfilter missing-registration warnings across background apps).
local function cancelAppAttach()
    if state.appAttachTimer then
        state.appAttachTimer:stop()
        state.appAttachTimer = nil
    end
end

local function recordFocusedWindow(win, sourceLabel)
    if not isCandidate(win) then return false end
    local ok, sc = pcall(function() return win:screen() end)
    if ok and sc then
        local scId = screenId(sc)
        rememberWindow(scId, win)
        cancelAppAttach()
        if CONFIG.debugConsole then
            log(string.format("Tracked focus (%s): %s on screen %s",
                sourceLabel or "event", appName(win), scId))
        end
        return true
    end
    return false
end

local function stopUiWatcher()
    cancelAppAttach()
    if state.uiWatcher then
        pcall(function() state.uiWatcher:stop() end)
        state.uiWatcher = nil
    end
    state.uiWatcherPid = nil
end

local COLD_LAUNCH_RETRY_DELAYS = { 0.25, 0.5, 1.0 }

-- Attach a single AX window observer to the frontmost app only.
local function attachAppFocusWatcher(app, snapshot, launchRetry)
    if not (state.enabled and not isPausedForSleep() and hasMultipleScreens()) then
        stopUiWatcher()
        return
    end
    if not app then
        stopUiWatcher()
        return
    end

    local okPid, pid = pcall(function() return app:pid() end)
    if not okPid or not pid then
        stopUiWatcher()
        return
    end

    local okName, name = pcall(function() return app:name() end)
    if okName and isExcludedApp(name) then
        stopUiWatcher()
        return
    end

    cancelAppAttach()

    -- Snapshot focusedWindow() on live activation/launch, not retroactively on resume.
    local capturedFocus = false
    if snapshot ~= false then
        local okWin, focused = pcall(function() return app:focusedWindow() end)
        if okWin and focused then
            capturedFocus = recordFocusedWindow(focused, "app")
        end
    end

    if not (state.uiWatcher and state.uiWatcherPid == pid) then
        stopUiWatcher()

        local okCreate, watcher = pcall(function()
            return app:newWatcher(function(element, event)
                if not (state.enabled and not isPausedForSleep()) then return end
                if event == uielement.watcher.focusedWindowChanged then
                    local target = element
                    if not windowId(target) then
                        local okCur, curWin = pcall(function() return app:focusedWindow() end)
                        target = okCur and curWin or nil
                    end
                    recordFocusedWindow(target, "ax")
                elseif event == uielement.watcher.windowCreated then
                    local okCur, curWin = pcall(function() return app:focusedWindow() end)
                    if okCur and curWin then
                        recordFocusedWindow(curWin, "ax-created")
                    elseif windowId(element) then
                        recordFocusedWindow(element, "ax-created")
                    end
                end
            end)
        end)

        if okCreate and watcher then
            local okStart = pcall(function()
                watcher:start({
                    uielement.watcher.focusedWindowChanged,
                    uielement.watcher.windowCreated,
                })
            end)
            if okStart then
                state.uiWatcher = watcher
                state.uiWatcherPid = pid
            else
                pcall(function() watcher:stop() end)
            end
        end
    end

    -- Apps launched from the Dock can activate before creating their window or AX tree.
    local attempt = (launchRetry or 0) + 1
    local retryDelay = COLD_LAUNCH_RETRY_DELAYS[attempt]
    if snapshot ~= false and not capturedFocus and retryDelay then
        state.appAttachTimer = timer.doAfter(retryDelay, function()
            state.appAttachTimer = nil
            if not (state.enabled and not isPausedForSleep() and hasMultipleScreens()) then return end
            local okFront, frontApp = pcall(application.frontmostApplication)
            local okFrontPid, frontPid = pcall(function() return frontApp and frontApp:pid() end)
            if okFront and okFrontPid and frontPid == pid then
                attachAppFocusWatcher(frontApp, true, attempt)
            end
        end)
    end
end

-- Create frontmost-application watcher (lightweight replacement for window.filter)
local function createAppWatcher()
    return application.watcher.new(function(_, eventType, app)
        if not (state.enabled and not isPausedForSleep() and hasMultipleScreens()) then
            return
        end

        if eventType == application.watcher.activated then
            attachAppFocusWatcher(app, true)
        elseif eventType == application.watcher.launched then
            local okFront, frontApp = pcall(application.frontmostApplication)
            local okPid, pid = pcall(function() return app and app:pid() end)
            local okFrontPid, frontPid = pcall(function() return frontApp and frontApp:pid() end)
            if okFront and okPid and okFrontPid and pid and frontPid == pid then
                attachAppFocusWatcher(frontApp, true)
            end
        elseif eventType == application.watcher.terminated
            or eventType == application.watcher.hidden
            or eventType == application.watcher.deactivated then
            local okPid, pid = pcall(function() return app and app:pid() end)
            if okPid and pid and pid == state.uiWatcherPid then
                stopUiWatcher()
            end
        end
    end)
end

-- ============================================
-- LIFECYCLE MANAGEMENT
-- ============================================

-- Cleanup all watchers and timers
local function cleanup()
    if state.mouseWatcher then
        state.mouseWatcher:stop()
        state.mouseWatcher = nil
    end
    if state.pollTimer then
        state.pollTimer:stop()
        state.pollTimer = nil
    end
    if state.screenWatcher then
        state.screenWatcher:stop()
        state.screenWatcher = nil
    end
    if state.caffeinateWatcher then
        state.caffeinateWatcher:stop()
        state.caffeinateWatcher = nil
    end
    stopUiWatcher()
    if state.appWatcher then
        state.appWatcher:stop()
        state.appWatcher = nil
    end
    if state.focusTimer then
        state.focusTimer:stop()
        state.focusTimer = nil
    end
    if state.dragEndTimer then
        state.dragEndTimer:stop()
        state.dragEndTimer = nil
    end

    -- Clear focus memory to free memory
    state.lastFocusedWindow = {}
    state.lastFocusedTime = {}
    state.lastScreenFrame = nil
    state.isDragging = false
    state.displayAsleep = false
    state.systemAsleep = false
    state.screenLocked = false
    state.dragStartScreen = nil
    state.lastClickTime = -math.huge

    if CONFIG.debugConsole then
        log("FFM cleanup complete")
    end
end

-- Start or pause active watchers based on enabled, sleep/lock, and multi-monitor state
syncActiveState = function()
    local active = state.enabled and not isPausedForSleep() and hasMultipleScreens()

    if active then
        if state.mouseWatcher and not state.mouseWatcher:isEnabled() then
            state.mouseWatcher:start()
        end
        if state.mouseWatcher and not state.mouseWatcher:isEnabled() then
            alert.show("⚠️ FFM: mouse watcher could not start. Check Accessibility, then reload.", CONFIG.alertLong)
            log("FFM watcher could not start")
            cleanup()
            return false
        end
        if state.pollTimer and not state.pollTimer:running() then
            state.pollTimer:start()
        end
        if state.appWatcher then
            state.appWatcher:start()
        end
        local okApp, frontApp = pcall(application.frontmostApplication)
        attachAppFocusWatcher(okApp and frontApp or nil, false)
        updateLastScreen(mouse.getCurrentScreen())
    else
        cancelFocus()
        cancelDragEnd()
        state.isDragging = false
        state.dragStartScreen = nil
        if state.mouseWatcher then state.mouseWatcher:stop() end
        if state.pollTimer then state.pollTimer:stop() end
        stopUiWatcher()
        if state.appWatcher then state.appWatcher:stop() end
        if not state.enabled then
            if state.screenWatcher then state.screenWatcher:stop() end
            if state.caffeinateWatcher then state.caffeinateWatcher:stop() end
        end
    end

    return true
end

-- Initialize all watchers
local function initialize()
    -- Accessibility is REQUIRED for eventtaps and for window:focus()/raise().
    -- Without it, FFM can still detect screen changes but silently fails to
    -- focus anything — so check up front and guide the user to fix it.
    if not hs.accessibilityState() then
        alert.show("⚠️ FFM needs Accessibility permission.\n" ..
                   "System Settings → Privacy & Security → Accessibility →\n" ..
                   "enable Hammerspoon, then reload (⌃⌥⌘R).", CONFIG.alertLong)
        hs.accessibilityState(true)  -- prompt + open the System Settings pane
        log("FFM init aborted: Accessibility permission not granted")
        return false
    end

    -- Create watchers
    state.appWatcher = createAppWatcher()
    state.mouseWatcher = createMouseWatcher()
    state.pollTimer = createPollTimer()
    state.screenWatcher = createScreenWatcher()
    state.caffeinateWatcher = createCaffeinateWatcher()

    -- Secondary guard: eventtap.new can return nil in rare cases
    if not state.mouseWatcher then
        alert.show("⚠️ FFM: failed to create mouse watcher.", CONFIG.alertLong)
        log("FFM init failed: eventtap.new returned nil")
        cleanup()
        return false
    end

    if state.enabled then
        if state.screenWatcher then state.screenWatcher:start() end
        if state.caffeinateWatcher then state.caffeinateWatcher:start() end
    end

    if not syncActiveState() then
        return false
    end

    alert.show("FFM (monitor→focus) loaded: " .. (state.enabled and "ON" or "OFF"), CONFIG.alertNormal)
    if CONFIG.debugConsole then
        log("FFM initialized; lastScreen = " .. screenId(state.lastScreen)
            .. ", enabled = " .. tostring(state.enabled))
    end
    return true
end

-- ============================================
-- CONTROL
-- ============================================

-- Enable/disable FFM system
local function setEnabled(v)
    state.enabled = v
    if CONFIG.persistEnabled then
        hs.settings.set(SETTINGS_KEY, v)
    end
    cancelFocus()
    cancelDragEnd()
    state.isDragging = false
    state.dragStartScreen = nil
    state.lastClickTime = -math.huge
    updateLastScreen(mouse.getCurrentScreen())

    if state.enabled then
        -- Clear stale sleep/lock flags in case macOS missed a wake/unlock event.
        state.displayAsleep = false
        state.systemAsleep = false
        state.screenLocked = false
        -- Retry initialization after permission or event-tap startup failures.
        if not state.mouseWatcher then
            initialize()
            return
        end
        if state.screenWatcher then state.screenWatcher:start() end
        if state.caffeinateWatcher then state.caffeinateWatcher:start() end
        if not syncActiveState() then
            return
        end
        alert.show("FFM → ON", CONFIG.alertNormal)
        if CONFIG.debugConsole then log("FFM enabled") end
    else
        syncActiveState()
        alert.show("FFM → OFF", CONFIG.alertNormal)
        if CONFIG.debugConsole then log("FFM disabled") end
    end
end

-- ============================================
-- INITIALIZATION
-- ============================================

initialize()

-- ============================================
-- HOTKEYS
-- ============================================
local HK = CONFIG.hotkeys

-- Reload config (with cleanup)
hotkey.bind(HK.mods, HK.reload, function()
    cleanup()
    hs.reload()
end)

-- Toggle FFM
hotkey.bind(HK.mods, HK.toggle, function()
    setEnabled(not state.enabled)
end)

-- Debug: Show current state
hotkey.bind(HK.mods, HK.debug, function()
    local cur = mouse.getCurrentScreen()
    local memCount = 0
    for _ in pairs(state.lastFocusedWindow) do memCount = memCount + 1 end
    local tapActive = state.mouseWatcher and state.mouseWatcher:isEnabled() or false
    local pollRunning = state.pollTimer and state.pollTimer:running() or false

    local msg = string.format(
        "FFM State:\nEnabled: %s\nActive: %s\nPoll: %s\nMulti-screen: %s\nPaused: %s\nAccessibility: %s\nCurrent Screen: %s\nLast Screen: %s\nUI Watcher PID: %s\nMemory: %d screens\nDragging: %s",
        tostring(state.enabled),
        tostring(tapActive),
        tostring(pollRunning),
        tostring(hasMultipleScreens()),
        tostring(isPausedForSleep()),
        tostring(hs.accessibilityState()),
        screenId(cur),
        screenId(state.lastScreen),
        tostring(state.uiWatcherPid),
        memCount,
        tostring(state.isDragging)
    )
    alert.show(msg, CONFIG.alertLong)
    log(msg)
end)

-- Clear focus memory (useful for debugging)
hotkey.bind(HK.mods, HK.clearMemory, function()
    state.lastFocusedWindow = {}
    state.lastFocusedTime = {}
    alert.show("Focus memory cleared", CONFIG.alertNormal)
    if CONFIG.debugConsole then
        log("Focus memory cleared")
    end
end)

-- ============================================
-- ENABLED PRODUCTIVITY HOTKEYS
-- ============================================

-- 1. Throw focused window between monitors (⌃⌥⌘ ↑ / ⌃⌥⌘ ↓)
local function moveFocusedWindowToScreen(direction)
    local win = window.focusedWindow()
    if not win then return end
    local cur = win:screen()
    if not cur then return end

    local target = (direction == "up")
        and (cur:toNorth() or cur:next())
        or (cur:toSouth() or cur:previous())
    if not target or screensEqual(target, cur) then return end

    win:moveToScreen(target, false, true, 0)
    rememberWindow(screenId(target), win)
    win:focus()
    updateLastScreen(mouse.getCurrentScreen())
end

hotkey.bind(HK.mods, "up", function() moveFocusedWindowToScreen("up") end)
hotkey.bind(HK.mods, "down", function() moveFocusedWindowToScreen("down") end)

-- 5. Direct App-Jump Hotkeys (⌃⌥ + letter)
local function jumpToApp(appNameToFocus)
    application.launchOrFocus(appNameToFocus)
    timer.doAfter(0.05, function()
        local ok, focused = pcall(window.focusedWindow)
        if ok and focused then
            recordFocusedWindow(focused, "hotkey")
        end
    end)
end

local APP_JUMP_BINDINGS = {
    { key = "g", app = "Ghostty" },
    { key = "v", app = "Visual Studio Code" },
    { key = "a", app = "Antigravity" },
    { key = "c", app = "Google Chrome" },
    { key = "o", app = "Obsidian" },
}

for _, binding in ipairs(APP_JUMP_BINDINGS) do
    hotkey.bind({"ctrl", "alt"}, binding.key, function()
        jumpToApp(binding.app)
    end)
end

-- 7. Paste-as-Keystrokes (⌃⌥⌘ V) — bypasses paste-blocked password/confirm fields
hotkey.bind(HK.mods, "v", function()
    local text = hs.pasteboard.getContents()
    if text and #text > 0 then
        eventtap.keyStrokes(text)
    end
end)

-- ============================================
-- OPTIONAL EXTRAS (Uncomment any block below to enable, then ⌃⌥⌘ R to reload)
-- ============================================

-- -- 2. Center & Resize for 27" Monitor (⌃⌥⌘ 0 / F / ← / →)
-- local function resizeFocusedUnit(unitRect)
--     local win = window.focusedWindow()
--     if win then win:moveToUnit(unitRect, 0) end
-- end
-- hotkey.bind(HK.mods, "0", function() resizeFocusedUnit({ x = 0.10, y = 0.06, w = 0.80, h = 0.88 }) end)
-- hotkey.bind(HK.mods, "f", function() resizeFocusedUnit({ x = 0, y = 0, w = 1, h = 1 }) end)
-- hotkey.bind(HK.mods, "left", function() resizeFocusedUnit({ x = 0, y = 0, w = 0.5, h = 1 }) end)
-- hotkey.bind(HK.mods, "right", function() resizeFocusedUnit({ x = 0.5, y = 0, w = 0.5, h = 1 }) end)

-- -- 3. Warp Mouse Cursor to Center of Other Monitor (⌃⌥⌘ M)
-- hotkey.bind(HK.mods, "m", function()
--     local cur = mouse.getCurrentScreen()
--     local nextScreen = cur and cur:next()
--     if not nextScreen or screensEqual(cur, nextScreen) then return end
--     local f = nextScreen:frame()
--     mouse.absolutePosition({ x = f.x + f.w / 2, y = f.y + f.h / 2 })
--     handleScreenChange(nextScreen, "warp")
-- end)

-- -- 4. One-Key "Coding Desk Layout" (⌃⌥⌘ 1)
-- -- Snaps VS Code full on external screen, Ghostty + Chrome side-by-side on built-in screen.
-- hotkey.bind(HK.mods, "1", function()
--     local builtin = screen.find("Built-in") or screen.primaryScreen()
--     local external = nil
--     for _, s in ipairs(screen.allScreens()) do
--         if not screensEqual(s, builtin) then external = s; break end
--     end
--     if not external then return end
--     hs.layout.apply({
--         { "Visual Studio Code", nil, external, hs.layout.maximized, nil, nil },
--         { "Ghostty",            nil, builtin,  hs.layout.left50,    nil, nil },
--         { "Google Chrome",      nil, builtin,  hs.layout.right50,   nil, nil },
--     })
-- end)

-- -- 6. Auto-Mute Built-in Speakers When External Monitor Unplugs
-- local muteOnUnplugWatcher = screen.watcher.new(function()
--     if not hasMultipleScreens() then
--         local dev = hs.audiodevice.defaultOutputDevice()
--         if dev and dev:name():match("MacBook") then
--             dev:setMuted(true)
--         end
--     end
-- end):start()
