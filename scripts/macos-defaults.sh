#!/usr/bin/env bash
# ==============================================================================
# macos-defaults.sh — Interactive macOS Developer Settings Script
# ==============================================================================
# Configures verified macOS user preferences and optional [sudo] system tweaks
# across 13 selectable groups, with dynamic OS detection and best-effort
# resilience across future macOS updates.
#
# USAGE:
#   ./scripts/macos-defaults.sh                 # Interactive selector on TTY
#   ./scripts/macos-defaults.sh --interactive   # Force interactive checklist
#   ./scripts/macos-defaults.sh --dry-run       # Preview default selections
#   ./scripts/macos-defaults.sh --all --dry-run # Preview all 13 groups
#   ./scripts/macos-defaults.sh --only a,b      # Run specific group keys
#   ./scripts/macos-defaults.sh --no-sudo       # Skip [sudo] system groups
#   ./scripts/macos-defaults.sh --yes           # Apply defaults non-interactively
#   ./scripts/macos-defaults.sh --list          # List group keys and descriptions
# ==============================================================================

set -Eeuo pipefail

# ------------------------------------------------------------------------------
# Dynamic OS Detection
# ------------------------------------------------------------------------------

OS_NAME="$(uname -s 2>/dev/null || echo unknown)"
MACOS_VER="$(sw_vers -productVersion 2>/dev/null || echo unknown)"
MACOS_ARCH="$(uname -m 2>/dev/null || echo unknown)"
MACOS_MAJOR="${MACOS_VER%%.*}"

# ------------------------------------------------------------------------------
# Colors
# ------------------------------------------------------------------------------

if [[ -t 1 ]]; then
  GREEN=$'\033[0;32m'
  YELLOW=$'\033[0;33m'
  RED=$'\033[0;31m'
  BLUE=$'\033[0;34m'
  BOLD=$'\033[1m'
  DIM=$'\033[2m'
  RESET=$'\033[0m'
else
  GREEN=''
  YELLOW=''
  RED=''
  BLUE=''
  BOLD=''
  DIM=''
  RESET=''
fi

# ------------------------------------------------------------------------------
# Setting Groups (Bash 3.2 compatible parallel indexed arrays)
# ------------------------------------------------------------------------------

GROUP_KEYS=(
  "appearance"
  "window_manager"
  "keyboard"
  "trackpad"
  "dock"
  "finder"
  "screenshots"
  "fn_keys"
  "hide_desktop"
  "touchid_sudo"
  "firewall"
  "power"
  "software_update"
)

GROUP_LABELS=(
  "Appearance, Clock, Control Center & Spotlight Clipboard"
  "Window Manager & Edge-to-Edge Native Tiling"
  "Keyboard, Typing & Ctrl+Cmd Window Drag"
  "Trackpad & Mouse (Tap to Click, 3-Finger Drag, Silent Light Click)"
  "Dock, Mission Control, Spaces & Control-Guarded Hot Corners"
  "Finder, Dialogs & .DS_Store Hygiene"
  "Screenshots (~/Pictures/Screenshots, PNG, No Shadow, Floating Thumbnail)"
  "Standard F1-F12 Function Keys (optional)"
  "Hide All Desktop Icons Completely (optional)"
  "Touch ID for sudo (/etc/pam.d/sudo_local) [sudo]"
  "macOS Firewall + Stealth Mode [sudo]"
  "Developer Power Tuning (pmset: no charger sleep, battery low-power & no Power Nap, TTY awake) [sudo]"
  "Automatic Stable macOS, Security & App Store Updates [sudo]"
)

GROUP_DEFAULTS=(1 1 1 1 1 1 1 0 0 1 1 1 1)
GROUP_SELECTED=(1 1 1 1 1 1 1 0 0 1 1 1 1)
GROUP_NEEDS_SUDO=(0 0 0 0 0 0 0 0 0 1 1 1 1)

# ------------------------------------------------------------------------------
# CLI Options
# ------------------------------------------------------------------------------

DRY_RUN=false
FORCE_INTERACTIVE=false
NON_INTERACTIVE=false
SELECT_ALL=false
NO_SUDO=false
LIST_ONLY=false
ONLY_CSV=""

usage() {
  cat <<'EOF'
Usage: macos-defaults.sh [options]

Options:
  -i, --interactive   Open interactive checklist to toggle setting groups
  -n, --dry-run       Preview every command without modifying your Mac or calling sudo
  -y, --yes           Non-interactive mode: apply currently selected groups
  -a, --all           Select all 13 groups (including optional default-OFF groups)
      --no-sudo       Deselect all [sudo] groups (touchid_sudo, firewall, power, software_update)
      --only <csv>    Select only comma-separated group keys (e.g. appearance,dock)
      --list          List available group keys, defaults, and descriptions
  -h, --help          Display this help message
EOF
}

list_groups() {
  local i mark
  printf '%-4s %-16s %-9s %s\n' "#" "Key" "Default" "Description"
  printf '%-4s %-16s %-9s %s\n' "---" "--------------" "-------" "----------------------------------------------------"
  for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
    if [[ "${GROUP_DEFAULTS[$i]}" -eq 1 ]]; then
      mark="on"
    else
      mark="off"
    fi
    printf '%-4d %-16s %-9s %s\n' "$((i + 1))" "${GROUP_KEYS[$i]}" "$mark" "${GROUP_LABELS[$i]}"
  done
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --interactive|-i)
      FORCE_INTERACTIVE=true
      ;;
    --dry-run|-n)
      DRY_RUN=true
      ;;
    --yes|-y)
      NON_INTERACTIVE=true
      ;;
    --all|-a)
      SELECT_ALL=true
      ;;
    --no-sudo)
      NO_SUDO=true
      ;;
    --only)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --only requires a comma-separated list of group keys" >&2
        exit 2
      fi
      ONLY_CSV="$2"
      shift
      ;;
    --only=*)
      ONLY_CSV="${1#*=}"
      if [[ -z "$ONLY_CSV" ]]; then
        echo "Error: --only requires a comma-separated list of group keys" >&2
        exit 2
      fi
      ;;
    --list)
      LIST_ONLY=true
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1 (try --help)" >&2
      exit 2
      ;;
  esac
  shift
done

if [[ "$LIST_ONLY" == true ]]; then
  list_groups
  exit 0
fi

# ------------------------------------------------------------------------------
# Apply Selection Modifiers
# ------------------------------------------------------------------------------

find_group_index_by_key() {
  local key="$1"
  local i
  for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
    if [[ "${GROUP_KEYS[$i]}" == "$key" ]]; then
      echo "$i"
      return 0
    fi
  done
  return 1
}

init_selections() {
  local i
  for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
    if [[ "$SELECT_ALL" == true ]]; then
      GROUP_SELECTED[$i]=1
    else
      GROUP_SELECTED[$i]="${GROUP_DEFAULTS[$i]}"
    fi
  done

  if [[ -n "$ONLY_CSV" ]]; then
    for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
      GROUP_SELECTED[$i]=0
    done

    local rest="$ONLY_CSV"
    local token idx
    while true; do
      if [[ "$rest" == *,* ]]; then
        token="${rest%%,*}"
        rest="${rest#*,}"
      else
        token="$rest"
        rest=""
      fi

      token="${token#"${token%%[![:space:]]*}"}"
      token="${token%"${token##*[![:space:]]}"}"

      if [[ -z "$token" ]]; then
        echo "Error: empty group key in --only list '$ONLY_CSV'" >&2
        exit 2
      fi

      if idx="$(find_group_index_by_key "$token")"; then
        GROUP_SELECTED[$idx]=1
      else
        echo "Error: unknown group key '$token' (run --list to see valid keys)" >&2
        exit 2
      fi

      [[ -z "$rest" ]] && break
    done
  fi

  if [[ "$NO_SUDO" == true ]]; then
    for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
      if [[ "${GROUP_NEEDS_SUDO[$i]}" -eq 1 ]]; then
        GROUP_SELECTED[$i]=0
      fi
    done
  fi
}

# ------------------------------------------------------------------------------
# Execution Helpers (RUN_DRY_RUN is scoped per execution pass)
# ------------------------------------------------------------------------------

RUN_DRY_RUN=false
WARN_COUNT=0

check_os_compatibility() {
  if [[ "$OS_NAME" != "Darwin" ]]; then
    printf '%sWARN%s  Detected OS %s (this script targets macOS).\n' "$YELLOW" "$RESET" "$OS_NAME" >&2
  elif [[ "$MACOS_MAJOR" =~ ^[0-9]+$ ]] && [[ "$MACOS_MAJOR" -gt 27 ]]; then
    printf '%sNOTE%s  Running on macOS %s (newer than tested 27.x baseline); best-effort mode is active.\n' \
      "$BLUE" "$RESET" "$MACOS_VER"
  fi
}

apply_default() {
  if [[ "$RUN_DRY_RUN" == true ]]; then
    printf '  [dry-run] defaults write'
    printf ' %q' "$@"
    printf '\n'
  else
    if defaults write "$@"; then
      printf '  ✓ %s -> %s\n' "$1" "$2"
    else
      WARN_COUNT=$((WARN_COUNT + 1))
      printf '  %sWARN%s  Skipped (unsupported or locked on macOS %s): defaults write %s %s\n' \
        "$YELLOW" "$RESET" "$MACOS_VER" "$1" "$2" >&2
    fi
  fi
}

apply_host_default() {
  if [[ "$RUN_DRY_RUN" == true ]]; then
    printf '  [dry-run] defaults -currentHost write'
    printf ' %q' "$@"
    printf '\n'
  else
    if defaults -currentHost write "$@"; then
      printf '  ✓ [host] %s -> %s\n' "$1" "$2"
    else
      WARN_COUNT=$((WARN_COUNT + 1))
      printf '  %sWARN%s  Skipped (unsupported or locked on macOS %s): defaults -currentHost write %s %s\n' \
        "$YELLOW" "$RESET" "$MACOS_VER" "$1" "$2" >&2
    fi
  fi
}

apply_sudo_cmd() {
  if [[ "$RUN_DRY_RUN" == true ]]; then
    printf '  [dry-run] sudo'
    printf ' %q' "$@"
    printf '\n'
  else
    if sudo "$@"; then
      printf '  ✓ [sudo] %s\n' "$*"
    else
      WARN_COUNT=$((WARN_COUNT + 1))
      printf '  %sWARN%s  Skipped (failed or unsupported on macOS %s): sudo %s\n' \
        "$YELLOW" "$RESET" "$MACOS_VER" "$*" >&2
    fi
  fi
}

ensure_dir() {
  if [[ "$RUN_DRY_RUN" == true ]]; then
    printf '  [dry-run] mkdir -p %q\n' "$1"
  else
    mkdir -p "$1"
  fi
}

section() {
  printf '\n%s%s%s\n' "$BOLD" "$1" "$RESET"
}

# ------------------------------------------------------------------------------
# Group Implementations
# ------------------------------------------------------------------------------

apply_group_appearance() {
  section "1. Appearance, Clock, Control Center & Spotlight Clipboard"
  apply_default NSGlobalDomain AppleInterfaceStyle -string "Dark"
  apply_default NSGlobalDomain AppleFontSmoothing -int 1
  apply_default com.apple.menuextra.clock ShowSeconds -bool true
  apply_default com.apple.menuextra.clock ShowDate -int 0
  apply_default com.apple.menuextra.clock ShowAMPM -bool true
  apply_default com.apple.menuextra.clock ShowDayOfWeek -bool true
  apply_host_default com.apple.controlcenter BatteryShowPercentage -bool true
  apply_host_default com.apple.controlcenter Bluetooth -int 2
  apply_default com.apple.controlcenter AutoHideMenuBarOption -int 2
  apply_default com.apple.Spotlight PasteboardHistoryEnabled -bool true
}

apply_group_window_manager() {
  section "2. Window Manager & Tiling (Option-Drag Tile, No Edge Snag)"
  apply_default com.apple.WindowManager EnableTiledWindowMargins -bool false
  apply_default com.apple.WindowManager EnableTilingByEdgeDrag -bool false
  apply_default com.apple.WindowManager EnableTopTilingByEdgeDrag -bool false
  apply_default com.apple.WindowManager EnableTilingOptionAccelerator -bool true
  apply_default com.apple.WindowManager GloballyEnabled -bool false
  apply_default com.apple.WindowManager EnableStandardClickToShowDesktop -bool false
  apply_default com.apple.WindowManager HideDesktop -int 1
  apply_default com.apple.WindowManager AppWindowGroupingBehavior -int 1
}

apply_group_keyboard() {
  section "3. Keyboard, Typing & Ctrl+Cmd Window Drag"
  apply_default NSGlobalDomain KeyRepeat -int 2
  apply_default NSGlobalDomain InitialKeyRepeat -int 15
  apply_default NSGlobalDomain ApplePressAndHoldEnabled -bool false
  apply_default NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
  apply_default NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
  apply_default NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
  apply_default NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
  apply_default NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
  apply_default NSGlobalDomain AppleKeyboardUIMode -int 2
  apply_default NSGlobalDomain NSWindowShouldDragOnGesture -bool true
}

apply_group_trackpad() {
  section "4. Trackpad & Mouse"
  apply_default com.apple.AppleMultitouchTrackpad Clicking -bool true
  apply_default com.apple.AppleMultitouchTrackpad Dragging -bool false
  apply_default com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
  apply_default com.apple.AppleMultitouchTrackpad TrackpadRightClick -bool true
  apply_default com.apple.AppleMultitouchTrackpad FirstClickThreshold -int 0
  apply_default com.apple.AppleMultitouchTrackpad ActuationStrength -int 0
  apply_default com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
  apply_default com.apple.driver.AppleBluetoothMultitouch.trackpad Dragging -bool false
  apply_default com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true
  apply_default com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool true
  apply_host_default -g com.apple.mouse.tapBehavior -int 1
  apply_host_default -g com.apple.trackpad.threeFingerDragGesture -bool true
  apply_host_default -g com.apple.trackpad.enableSecondaryClick -bool true
  apply_default NSGlobalDomain com.apple.mouse.tapBehavior -int 1
  apply_default NSGlobalDomain com.apple.swipescrolldirection -bool true
  apply_default NSGlobalDomain com.apple.trackpad.scaling -float 1.5
  apply_default NSGlobalDomain com.apple.mouse.scaling -float 3
}

apply_group_dock() {
  section "5. Dock, Mission Control, Spaces & Control-Guarded Hot Corners"
  apply_default com.apple.dock autohide -bool true
  apply_default com.apple.dock autohide-delay -float 0.15
  apply_default com.apple.dock autohide-time-modifier -float 0.15
  apply_default com.apple.dock tilesize -int 72
  apply_default com.apple.dock magnification -bool true
  apply_default com.apple.dock show-recents -bool false
  apply_default com.apple.dock minimize-to-application -bool true
  apply_default com.apple.dock mineffect -string "scale"
  apply_default com.apple.dock launchanim -bool false
  apply_default com.apple.dock showhidden -bool true
  apply_default com.apple.dock mru-spaces -bool false
  apply_default com.apple.dock expose-group-apps -bool true
  apply_default com.apple.spaces spans-displays -bool false
  # Hot corners guarded with Control modifier (262144): 1=Off, 2=Mission Control, 13=Lock, 14=Quick Note
  apply_default com.apple.dock wvous-tl-corner -int 1
  apply_default com.apple.dock wvous-tl-modifier -int 0
  apply_default com.apple.dock wvous-tr-corner -int 2
  apply_default com.apple.dock wvous-tr-modifier -int 262144
  apply_default com.apple.dock wvous-bl-corner -int 13
  apply_default com.apple.dock wvous-bl-modifier -int 262144
  apply_default com.apple.dock wvous-br-corner -int 14
  apply_default com.apple.dock wvous-br-modifier -int 262144
  # Keep Hammerspoon running in the menu bar without a Dock icon, and keep BetterDisplay auto-updated.
  apply_default org.hammerspoon.Hammerspoon MJShowDockIconKey -bool false
  apply_default pro.betterdisplay.BetterDisplay SUEnableAutomaticChecks -bool true
  apply_default pro.betterdisplay.BetterDisplay SUAutomaticallyUpdate -bool true
}

apply_group_finder() {
  section "6. Finder, Dialogs & .DS_Store Hygiene"
  apply_default NSGlobalDomain AppleShowAllExtensions -bool true
  apply_default com.apple.finder AppleShowAllFiles -bool true
  apply_default com.apple.finder ShowPathbar -bool true
  apply_default com.apple.finder ShowStatusBar -bool true
  apply_default com.apple.finder FXPreferredViewStyle -string "clmv"
  apply_default com.apple.finder FXDefaultSearchScope -string "SCcf"
  apply_default com.apple.finder _FXSortFoldersFirst -bool true
  apply_default com.apple.finder FXEnableExtensionChangeWarning -bool false
  apply_default com.apple.finder FXRemoveOldTrashItems -bool true
  apply_default com.apple.finder NewWindowTarget -string "PfHm"
  apply_default com.apple.finder NewWindowTargetPath -string "file://${HOME}/"
  apply_default com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
  apply_default com.apple.finder ShowHardDrivesOnDesktop -bool false
  apply_default com.apple.desktopservices DSDontWriteNetworkStores -bool true
  apply_default com.apple.desktopservices DSDontWriteUSBStores -bool true
  apply_default NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
  apply_default NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
  apply_default NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
  apply_default NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true
  apply_default NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false
}

apply_group_screenshots() {
  section "7. Screenshots"
  ensure_dir "$HOME/Pictures/Screenshots"
  apply_default com.apple.screencapture location -string "$HOME/Pictures/Screenshots"
  apply_default com.apple.screencapture disable-shadow -bool true
  apply_default com.apple.screencapture type -string "png"
  apply_default com.apple.screencapture show-thumbnail -bool true
}

apply_group_fn_keys() {
  section "8. Standard F1-F12 Function Keys"
  apply_default NSGlobalDomain com.apple.keyboard.fnState -bool true
}

apply_group_hide_desktop() {
  section "9. Hide All Desktop Icons"
  apply_default com.apple.finder CreateDesktop -bool false
}

apply_group_touchid_sudo() {
  section "10. Touch ID for sudo (/etc/pam.d/sudo_local) [sudo]"
  if [[ -f /etc/pam.d/sudo_local ]] && grep -Eq '^[[:space:]]*auth[[:space:]]+(sufficient|required)[[:space:]]+pam_tid\.so' /etc/pam.d/sudo_local; then
    if [[ "$RUN_DRY_RUN" == true ]]; then
      printf '  [dry-run] Touch ID for sudo already enabled (/etc/pam.d/sudo_local)\n'
    else
      printf '  ✓ Touch ID for sudo already enabled (/etc/pam.d/sudo_local)\n'
    fi
    return 0
  fi

  if [[ "$RUN_DRY_RUN" == true ]]; then
    printf "  [dry-run] sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local >/dev/null && sudo chmod 444 /etc/pam.d/sudo_local\n"
    return 0
  fi

  if [[ ! -f /etc/pam.d/sudo_local.template ]]; then
    WARN_COUNT=$((WARN_COUNT + 1))
    printf '  %sWARN%s  /etc/pam.d/sudo_local.template not found; skipping Touch ID sudo\n' "$YELLOW" "$RESET" >&2
    return 0
  fi

  if sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local >/dev/null && sudo chmod 444 /etc/pam.d/sudo_local; then
    printf '  ✓ [sudo] Touch ID for sudo enabled (/etc/pam.d/sudo_local)\n'
  else
    WARN_COUNT=$((WARN_COUNT + 1))
    printf '  %sWARN%s  Could not write /etc/pam.d/sudo_local\n' "$YELLOW" "$RESET" >&2
  fi
}

apply_group_firewall() {
  section "11. macOS Firewall + Stealth Mode [sudo]"
  if [[ "$RUN_DRY_RUN" == false && ! -x /usr/libexec/ApplicationFirewall/socketfilterfw ]]; then
    WARN_COUNT=$((WARN_COUNT + 1))
    printf '  %sWARN%s  socketfilterfw not found on macOS %s; skipping firewall\n' "$YELLOW" "$RESET" "$MACOS_VER" >&2
    return 0
  fi
  apply_sudo_cmd /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on
  apply_sudo_cmd /usr/libexec/ApplicationFirewall/socketfilterfw --setstealthmode on
}

apply_group_power() {
  section "12. Developer Power Tuning (pmset) [sudo]"
  if [[ "$RUN_DRY_RUN" == false ]] && ! command -v pmset >/dev/null 2>&1; then
    WARN_COUNT=$((WARN_COUNT + 1))
    printf '  %sWARN%s  pmset not found on macOS %s; skipping power tuning\n' "$YELLOW" "$RESET" "$MACOS_VER" >&2
    return 0
  fi
  apply_sudo_cmd pmset -c sleep 0 displaysleep 15
  apply_sudo_cmd pmset -b lowpowermode 1 displaysleep 5 powernap 0
  apply_sudo_cmd pmset -a ttyskeepawake 1
}

apply_group_software_update() {
  section "13. Automatic Stable macOS, Security & App Store Updates [sudo]"
  apply_sudo_cmd defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool true
  apply_sudo_cmd defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload -bool true
  apply_sudo_cmd defaults write /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall -bool true
  apply_sudo_cmd defaults write /Library/Preferences/com.apple.SoftwareUpdate ConfigDataInstall -bool true
  apply_sudo_cmd defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates -bool true
  apply_sudo_cmd defaults write /Library/Preferences/com.apple.SoftwareUpdate SplatEnabled -bool true
  apply_sudo_cmd defaults write /Library/Preferences/com.apple.commerce AutoUpdate -bool true
}

# ------------------------------------------------------------------------------
# Execution Runner
# ------------------------------------------------------------------------------

run_selected_groups() {
  local dry_mode="$1"
  local i selected_count=0 any_sudo=false any_ui=false

  WARN_COUNT=0

  for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
    if [[ "${GROUP_SELECTED[$i]}" -eq 1 ]]; then
      selected_count=$((selected_count + 1))
      if [[ "${GROUP_NEEDS_SUDO[$i]}" -eq 1 ]]; then
        any_sudo=true
      else
        any_ui=true
      fi
    fi
  done

  if [[ "$selected_count" -eq 0 ]]; then
    echo
    echo "No setting groups selected. Nothing to do."
    return 0
  fi

  RUN_DRY_RUN="$dry_mode"

  if [[ "$RUN_DRY_RUN" == true ]]; then
    echo
    printf '%sPreview mode (--dry-run) for macOS %s (%s): nothing on your Mac will be changed.%s\n' \
      "$BLUE" "$MACOS_VER" "$MACOS_ARCH" "$RESET"
  else
    echo
    printf '%sApplying selected macOS %s (%s) preferences (%d group(s))...%s\n' \
      "$BLUE" "$MACOS_VER" "$MACOS_ARCH" "$selected_count" "$RESET"
    # Close System Settings so cached panes do not overwrite these writes.
    osascript -e 'tell application "System Settings" to quit' 2>/dev/null || true

    if [[ "$any_sudo" == true ]]; then
      echo
      printf '%sAdministrator password required for [sudo] system groups...%s\n' "$YELLOW" "$RESET"
      sudo -v
    fi
  fi

  for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
    [[ "${GROUP_SELECTED[$i]}" -eq 1 ]] || continue
    "apply_group_${GROUP_KEYS[$i]}"
  done

  if [[ "$RUN_DRY_RUN" == true ]]; then
    echo
    echo "Dry run complete. Run without --dry-run to apply."
  else
    if [[ "$any_ui" == true ]]; then
      killall cfprefsd 2>/dev/null || true
      killall Dock Finder SystemUIServer ControlCenter WindowManager 2>/dev/null || true
    fi

    if [[ "$WARN_COUNT" -gt 0 ]]; then
      printf '\n%sCompleted with %d skipped setting warning(s) above; all other preferences applied.%s\n' \
        "$YELLOW" "$WARN_COUNT" "$RESET"
    fi

    cat <<'EOF'

All selected preferences written!

Next cozy steps:
  1. Log out & back in (or restart once) so key repeat & Ctrl+Cmd window drag apply everywhere.
  2. Manual System Settings checklist (cannot be scripted under SIP/TCC):
     • Privacy & Security -> Accessibility: enable Hammerspoon & LinearMouse
     • Privacy & Security -> Developer Tools: enable Ghostty & Visual Studio Code
     • Privacy & Security -> FileVault: ON
     • Keyboard -> Keyboard Shortcuts -> Modifier Keys: remap Caps Lock -> Escape (for Vim)
     • Spotlight -> Search Privacy: exclude heavy project/build folders if needed
     • Battery -> Battery Health: Optimized Battery Charging ON
     • BetterDisplay (menu bar): Mi Monitor runs 2560x1440 Native @ 100Hz (Mode 52); keep "Start at login" OFF for BetterDisplay, Hammerspoon & LinearMouse (managed by monitor-watcher)
     • General -> Login Items & Extensions + Software Update: keep minimal, Auto Updates ON
     • Apple Account -> iCloud: Passwords, iCloud Drive, Photos, and Find My Mac ON
EOF
  fi

  RUN_DRY_RUN=false
}

# ------------------------------------------------------------------------------
# Interactive Menu
# ------------------------------------------------------------------------------

print_interactive_menu() {
  local i mark
  echo
  printf '%s============================================================%s\n' "$BLUE" "$RESET"
  printf '%s  macOS %s (%s) Developer Settings Selector%s\n' "$BOLD" "$MACOS_VER" "$MACOS_ARCH" "$RESET"
  printf '%s============================================================%s\n' "$BLUE" "$RESET"
  for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
    if [[ "${GROUP_SELECTED[$i]}" -eq 1 ]]; then
      mark="${GREEN}[x]${RESET}"
    else
      mark="${DIM}[ ]${RESET}"
    fi
    printf '  %2d. %b %s\n' "$((i + 1))" "$mark" "${GROUP_LABELS[$i]}"
  done
  echo
  printf '%sActions:%s toggle numbers (e.g. 8 11), [a]ll, [n]one, [d]efaults, [p]review, [q]uit, or %sEnter%s to apply\n' \
    "$BOLD" "$RESET" "$BOLD" "$RESET"
}

select_groups_interactive() {
  local input tokens_str tok i idx

  while true; do
    print_interactive_menu
    printf '> '
    if ! read -r input; then
      echo
      echo "Cancelled. No changes made."
      exit 0
    fi

    # Trim leading and trailing whitespace (Bash 3.2 compatible)
    input="${input#"${input%%[![:space:]]*}"}"
    input="${input%"${input##*[![:space:]]}"}"

    case "$input" in
      "")
        break
        ;;
      q|Q|quit|QUIT)
        echo "Cancelled. No changes made."
        exit 0
        ;;
      a|A|all|ALL)
        for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
          GROUP_SELECTED[$i]=1
        done
        ;;
      n|N|none|NONE)
        for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
          GROUP_SELECTED[$i]=0
        done
        ;;
      d|D|defaults|DEFAULTS)
        for ((i = 0; i < ${#GROUP_KEYS[@]}; i++)); do
          GROUP_SELECTED[$i]="${GROUP_DEFAULTS[$i]}"
        done
        ;;
      p|P|preview|PREVIEW)
        run_selected_groups true
        ;;
      *)
        tokens_str="${input//,/ }"
        for tok in $tokens_str; do
          if [[ "$tok" =~ ^[0-9]+$ ]] && [[ "$tok" -ge 1 && "$tok" -le "${#GROUP_KEYS[@]}" ]]; then
            idx=$((tok - 1))
            if [[ "${GROUP_SELECTED[$idx]}" -eq 1 ]]; then
              GROUP_SELECTED[$idx]=0
            else
              GROUP_SELECTED[$idx]=1
            fi
          elif idx="$(find_group_index_by_key "$tok")"; then
            if [[ "${GROUP_SELECTED[$idx]}" -eq 1 ]]; then
              GROUP_SELECTED[$idx]=0
            else
              GROUP_SELECTED[$idx]=1
            fi
          else
            printf '%sWARN%s  Ignoring unknown item: %s\n' "$YELLOW" "$RESET" "$tok"
          fi
        done
        ;;
    esac
  done
}

# ------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------

main() {
  check_os_compatibility
  init_selections

  if [[ "$FORCE_INTERACTIVE" == true ]]; then
    select_groups_interactive
  elif [[ "$NON_INTERACTIVE" == true || "$DRY_RUN" == true || -n "$ONLY_CSV" ]]; then
    :
  elif [[ -t 0 && -t 1 ]]; then
    select_groups_interactive
  fi

  run_selected_groups "$DRY_RUN"
}

main
