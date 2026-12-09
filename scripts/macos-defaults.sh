#!/usr/bin/env bash
# ==============================================================================
# macos-defaults.sh — Your Cozy Post-Reset macOS Preferences Script
# ==============================================================================
# Replays the exact macOS preferences audited from your MacBook Air M1:
#   - Dark Mode & Menu Bar Clock (seconds + day of week)
#   - Fast developer Keyboard (fast key repeat, no accent popup, no auto-quotes)
#   - Trackpad & Mouse (Tap to Click, Three-Finger Drag, speed)
#   - Dock & Control-guarded Hot Corners (never triggers by accident!)
#   - Finder & Screenshots (extensions, hidden files, path/status bars, folder)
#
# USAGE:
#   ./scripts/macos-defaults.sh --dry-run   # Preview every change safely first
#   ./scripts/macos-defaults.sh             # Apply all preferences
#
# NOTE:
#   Nothing here modifies security gates (FileVault, Firewall, Accessibility).
#   A quick checklist at the end lists the 4 toggles to click in System Settings.
# ==============================================================================

set -euo pipefail

DRY_RUN=false
for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=true ;;
    --help|-h)
      sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg (try --dry-run or --help)" >&2
      exit 2
      ;;
  esac
done

apply_default() {
  if [ "$DRY_RUN" = true ]; then
    printf '  [dry-run] defaults write'
    printf ' %q' "$@"
    printf '\n'
  else
    defaults write "$@"
    printf '  ✓ %s -> %s\n' "$1" "$2"
  fi
}

ensure_dir() {
  if [ "$DRY_RUN" = true ]; then
    printf '  [dry-run] mkdir -p %q\n' "$1"
  else
    mkdir -p "$1"
  fi
}

section() {
  printf '\n%s\n' "$1"
}

if [ "$DRY_RUN" = true ]; then
  echo "Preview mode (--dry-run): nothing on your Mac will be changed."
else
  echo "Applying your macOS preferences..."
  # Close System Settings first so macOS doesn't overwrite these with cached values.
  osascript -e 'tell application "System Settings" to quit' 2>/dev/null || true
fi

# ------------------------------------------------------------------------------
# 1. Appearance & Menu Bar Clock
# ------------------------------------------------------------------------------
# Dark Mode across macOS, plus seconds and weekday shown in the menu bar clock.
# Undo in: System Settings -> Appearance / Control Center -> Clock Options.
section "1. Appearance & Menu Bar Clock"
apply_default NSGlobalDomain AppleInterfaceStyle -string "Dark"
apply_default com.apple.menuextra.clock ShowSeconds -bool true
apply_default com.apple.menuextra.clock ShowDate -int 0
apply_default com.apple.menuextra.clock ShowAMPM -bool true
apply_default com.apple.menuextra.clock ShowDayOfWeek -bool true

# ------------------------------------------------------------------------------
# 2. Keyboard (Developer-Friendly Typing & Navigation)
# ------------------------------------------------------------------------------
# - KeyRepeat=2 & InitialKeyRepeat=15: snappy cursor movement when holding arrows/j/k.
# - ApplePressAndHoldEnabled=false: holding a key repeats it instead of showing
#   the accent picker popup (essential for Vim, terminal navigation, and coding).
# - Auto-substitutions OFF: stops macOS from turning `--` into an em-dash or
#   straight `"quotes"` into curly quotes while writing code, SQL, or Markdown.
section "2. Keyboard"
apply_default NSGlobalDomain KeyRepeat -int 2
apply_default NSGlobalDomain InitialKeyRepeat -int 15
apply_default NSGlobalDomain ApplePressAndHoldEnabled -bool false
apply_default NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
apply_default NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
apply_default NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
apply_default NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
apply_default NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false

# ------------------------------------------------------------------------------
# 3. Trackpad & Mouse
# ------------------------------------------------------------------------------
# - Tap to Click & Two-Finger Right Click on built-in and Bluetooth trackpads.
# - Three-Finger Drag: drag windows or select text with 3 fingers without pressing down.
#   (Normally buried under Accessibility -> Pointer Control -> Trackpad Options.)
# - Natural scrolling ON, Trackpad speed 1.5, Mouse speed 3.
section "3. Trackpad & Mouse"
apply_default com.apple.AppleMultitouchTrackpad Clicking -bool true
apply_default com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
apply_default com.apple.AppleMultitouchTrackpad TrackpadRightClick -bool true
apply_default com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
apply_default com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true
apply_default com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool true
apply_default NSGlobalDomain com.apple.mouse.tapBehavior -int 1
apply_default NSGlobalDomain com.apple.swipescrolldirection -bool true
apply_default NSGlobalDomain com.apple.trackpad.scaling -float 1.5
apply_default NSGlobalDomain com.apple.mouse.scaling -float 3

# ------------------------------------------------------------------------------
# 4. Dock & Control-Guarded Hot Corners
# ------------------------------------------------------------------------------
# - Auto-hide Dock (frees vertical space on the 13" M1 screen), hide recent apps,
#   minimize windows into their app icon, and keep magnification ON (size 72).
# - Hot Corners use modifier 262144 (Control key held) so bumping a screen
#   corner by mistake never locks your screen or opens Mission Control!
#   Codes: 1=Disabled, 2=Mission Control, 13=Lock Screen, 14=Quick Note.
section "4. Dock & Hot Corners (hold Control + move to corner)"
apply_default com.apple.dock autohide -bool true
apply_default com.apple.dock tilesize -int 72
apply_default com.apple.dock magnification -bool true
apply_default com.apple.dock show-recents -bool false
apply_default com.apple.dock minimize-to-application -bool true
apply_default com.apple.dock wvous-tl-corner -int 1
apply_default com.apple.dock wvous-tl-modifier -int 0
apply_default com.apple.dock wvous-tr-corner -int 2
apply_default com.apple.dock wvous-tr-modifier -int 262144
apply_default com.apple.dock wvous-bl-corner -int 13
apply_default com.apple.dock wvous-bl-modifier -int 262144
apply_default com.apple.dock wvous-br-corner -int 14
apply_default com.apple.dock wvous-br-modifier -int 262144

# ------------------------------------------------------------------------------
# 5. Finder & Screenshots
# ------------------------------------------------------------------------------
# - Show all file extensions (.py, .md, .sh) and hidden dotfiles (.zshrc, .env).
# - Show Path Bar (breadcrumb at bottom) & Status Bar (item count + free space).
# - Default to Column View ("clmv") and keep Desktop clean (external drives only).
# - Save screenshots into ~/Pictures/Screenshots instead of cluttering Desktop.
section "5. Finder & Screenshots"
apply_default NSGlobalDomain AppleShowAllExtensions -bool true
apply_default com.apple.finder AppleShowAllFiles -bool true
apply_default com.apple.finder ShowPathbar -bool true
apply_default com.apple.finder ShowStatusBar -bool true
apply_default com.apple.finder FXPreferredViewStyle -string "clmv"
apply_default com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
apply_default com.apple.finder ShowHardDrivesOnDesktop -bool false
ensure_dir "$HOME/Pictures/Screenshots"
apply_default com.apple.screencapture location -string "$HOME/Pictures/Screenshots"

# ------------------------------------------------------------------------------
# 6. Restart UI Services & Cozy Reminder
# ------------------------------------------------------------------------------
if [ "$DRY_RUN" = true ]; then
  echo ""
  echo "Dry run complete. Run './scripts/macos-defaults.sh' (without --dry-run) to apply."
else
  killall Dock Finder SystemUIServer 2>/dev/null || true
  cat <<'EOF'

All preferences written!

Next cozy steps:
  1. Log out & back in (or restart once) so Keyboard repeat & Three-Finger Drag take effect everywhere.
  2. In System Settings, verify these security & iCloud toggles manually:
     • Privacy & Security -> Accessibility: enable Hammerspoon (for multi-monitor Focus Follows Mouse)
     • Privacy & Security -> FileVault & Network -> Firewall: ON
     • Battery -> Battery Health: Optimized Battery Charging ON
     • Apple Account -> iCloud: Passwords, iCloud Drive, Photos, and Find My Mac ON
     • General -> Software Update: Automatic Updates ON
EOF
fi
