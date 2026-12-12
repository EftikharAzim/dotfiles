#!/usr/bin/env bash
#
# mac-cleanup.sh — safe, portable developer cache cleanup for macOS
#
#   DRY RUN BY DEFAULT. Nothing is deleted unless you pass --apply.
#
# ─── Design rules ────────────────────────────────────────────────────────────
#
#   1. Explicit allowlist only. Every deletion target is a specific, named path
#      known to be regenerable. No glob sweeps over unknown trees, no
#      "delete anything older than N days" heuristics.
#   2. Every removal passes three guards: must live under $HOME, must not be
#      $HOME itself, and must not match the protected-path denylist.
#   3. Never touches: source code, git repos, documents, browser profiles,
#      keychains, SSH/GPG keys, cloud credentials, iCloud Drive, installed
#      toolchains or binaries, VM images.
#   4. Never uses sudo. Never kills a running process.
#   5. Skips an app's cache while that app is running.
#   6. A dry run writes nothing at all — it will not even invoke a toolchain to
#      ask where its cache lives, because some (Go) write telemetry on any call.
#   7. Idempotent — safe to run as often as you like.
#
# ─── A note on scheduling ────────────────────────────────────────────────────
#
#   Cache clearing is not free. Everything this removes gets re-downloaded or
#   rebuilt the next time you need it. Running this weekly means re-fetching
#   dependencies you actively use.
#
#   Quarterly is a sane cadence. Monthly if you're tight on disk.
#   Run the dry run first, always.
#
# ─── Usage ───────────────────────────────────────────────────────────────────
#
#   ./mac-cleanup.sh                 # dry run: report only, delete nothing
#   ./mac-cleanup.sh --apply         # perform the cleanup
#   ./mac-cleanup.sh --verbose       # also report large caches with no rule,
#                                    #   i.e. what this script is missing on
#                                    #   an unfamiliar machine
#   ./mac-cleanup.sh --apply --models      # + downloaded ML models (large,
#                                          #   re-downloaded; suits a one-off)
#   ./mac-cleanup.sh --apply --empty-trash # + empty Trash (prompts first)
#   ./mac-cleanup.sh --help
#
# ─── Extending it ────────────────────────────────────────────────────────────
#
#   Add a line to the TOOLCHAIN_CACHES table below: "Label|relative/path".
#   Paths are relative to $HOME. Anything that doesn't exist is skipped
#   silently, so it is safe to list caches you don't have.
#
# ─────────────────────────────────────────────────────────────────────────────

set -uo pipefail

VERSION="2.1"
APPLY=0
MODELS=0
EMPTY_TRASH=0
ASSUME_YES=0
VERBOSE=0
VERBOSE_MIN_MB=100     # --verbose reports unknown caches at least this big

# ─── Argument parsing ────────────────────────────────────────────────────────

usage() {
    awk 'NR>1 && /^#/ {sub(/^# ?/,""); print; next} NR>1 && !/^#/ {exit}' "$0"
    exit 0
}

while [ $# -gt 0 ]; do
    case "$1" in
        --apply)                  APPLY=1 ;;
        --models|--chrome-models) MODELS=1 ;;
        --empty-trash)            EMPTY_TRASH=1 ;;
        --verbose|-v)             VERBOSE=1 ;;
        --yes|-y)                 ASSUME_YES=1 ;;
        --help|-h)                usage ;;
        *) printf 'Unknown option: %s (try --help)\n' "$1" >&2; exit 2 ;;
    esac
    shift
done

if [ "$(uname -s 2>/dev/null)" != "Darwin" ]; then
    printf 'Note: this script targets macOS; most paths will not exist here.\n\n' >&2
fi

# ─── Guards ──────────────────────────────────────────────────────────────────
#
# Any path containing one of these fragments is refused, regardless of which
# rule asked for it. This is a backstop against a bad rule, not the primary
# mechanism — the allowlist is. Entries cover credentials, keys, cloud config,
# synced storage, user documents, browser profiles and installed binaries.

PROTECTED_PATTERNS="
/Mobile Documents
/CloudStorage
/Keychains
/vm_bundles
/Chrome/Default
/Chrome/Profile
/Firefox/Profiles
/.ssh
/.gnupg
/.aws
/.kube
/.docker/config.json
/.netrc
/.npmrc
/.pypirc
/.git-credentials
/.config/gh
/gradle.properties
/.cargo/bin
/.cargo/credentials
/Documents
/Desktop
/Pictures
/.git
"

is_protected() {
    local p="$1" pat
    while IFS= read -r pat; do
        [ -z "$pat" ] && continue
        case "$p" in *"$pat"*) return 0 ;; esac
    done <<EOF
$PROTECTED_PATTERNS
EOF
    return 1
}

safe_remove() {
    local target="$1"
    case "$target" in
        "$HOME"/*) ;;
        *) printf '  !! REFUSED (outside $HOME): %s\n' "$target"; return 1 ;;
    esac
    if [ "$target" = "$HOME" ] || [ "$target" = "/" ]; then
        printf '  !! REFUSED (unsafe target): %s\n' "$target"; return 1
    fi
    if is_protected "$target"; then
        printf '  !! REFUSED (protected path): %s\n' "$target"; return 1
    fi
    rm -rf -- "$target"
}

# ─── Helpers ─────────────────────────────────────────────────────────────────

human_kb() {
    awk -v kb="${1:-0}" 'BEGIN{
        if      (kb >= 1048576) printf "%.1fG", kb/1048576;
        else if (kb >= 1024)    printf "%.0fM", kb/1024;
        else                    printf "%dK", kb;
    }'
}

size_kb() {
    [ -e "$1" ] || { printf '0'; return; }
    du -sk "$1" 2>/dev/null | awk 'NR==1{print $1+0; found=1} END{if(!found) print 0}'
}

# Matches if ANY candidate process name is running. App process names vary
# between versions (VS Code has shipped as both "Code" and "Electron"), so we
# check several rather than trusting one.
app_running() {
    local name
    for name in "$@"; do
        pgrep -x "$name" >/dev/null 2>&1 && return 0
        pgrep -f "/$name.app/" >/dev/null 2>&1 && return 0
    done
    return 1
}

TOTAL_KB=0
SKIPPED=""
HANDLED=""      # basenames covered by a rule, for --verbose gap reporting

note_handled() { HANDLED="$HANDLED|$1"; }

is_handled() {
    case "|$HANDLED|" in *"|$1|"*) return 0 ;; esac
    return 1
}

reclaim_path() {
    local label="$1" path="$2" kb
    kb=$(size_kb "$path")
    [ "$kb" -eq 0 ] 2>/dev/null && return 0
    TOTAL_KB=$((TOTAL_KB + kb))
    if [ "$APPLY" -eq 1 ]; then
        if safe_remove "$path"; then
            printf '  removed     %-42s %8s\n' "$label" "$(human_kb "$kb")"
        fi
    else
        printf '  would free  %-42s %8s\n' "$label" "$(human_kb "$kb")"
    fi
}

# Cleanup performed by the tool's own command rather than rm.
reclaim_via_command() {
    local label="$1" path="$2" cmd="$3" before after freed
    before=$(size_kb "$path")
    [ "$before" -eq 0 ] 2>/dev/null && return 0
    if [ "$APPLY" -eq 1 ]; then
        eval "$cmd" >/dev/null 2>&1
        after=$(size_kb "$path")
        freed=$((before - after)); [ "$freed" -lt 0 ] && freed=0
        TOTAL_KB=$((TOTAL_KB + freed))
        printf '  cleared     %-42s %8s\n' "$label" "$(human_kb "$freed")"
    else
        TOTAL_KB=$((TOTAL_KB + before))
        printf '  would free  %-42s %8s\n' "$label" "$(human_kb "$before")"
    fi
}

section() { printf '\n── %s %s\n' "$1" "$(printf '%.0s─' $(seq 1 $((60 - ${#1}))))"; }

skip() {
    printf '  skipped     %-42s %8s\n' "$1" "$2"
    SKIPPED="${SKIPPED}  - $1: $2\n"
}

report_only() {
    local label="$1" path="$2" note="$3" kb
    kb=$(size_kb "$path")
    [ "$kb" -eq 0 ] 2>/dev/null && return 0
    printf '  %-30s %8s   %s\n' "$label" "$(human_kb "$kb")" "$note"
}

# ─── Header ──────────────────────────────────────────────────────────────────

printf 'mac-cleanup.sh v%s — ' "$VERSION"
if [ "$APPLY" -eq 1 ]; then
    printf 'APPLY MODE (files will be deleted)\n'
else
    printf 'DRY RUN (nothing will be deleted)\n'
    printf 'Pass --apply to actually clean.\n'
fi

# ─── 1. Package managers with their own cleanup commands ─────────────────────
#
# In dry-run mode we never invoke these tools — not even to ask where their
# cache lives — because a dry run must write nothing. We use the documented
# default paths instead, and only query the tool when actually cleaning.

section "Package managers"

if command -v npm >/dev/null 2>&1; then
    if [ "$APPLY" -eq 1 ]; then NPM_CACHE=$(npm config get cache 2>/dev/null)
    else                        NPM_CACHE="${npm_config_cache:-}"; fi
    case "$NPM_CACHE" in ""|undefined) NPM_CACHE="$HOME/.npm" ;; esac
    reclaim_via_command "npm cache" "$NPM_CACHE" "npm cache clean --force"
fi

if command -v go >/dev/null 2>&1; then
    if [ "$APPLY" -eq 1 ]; then
        GO_MOD_DIR=$(go env GOMODCACHE 2>/dev/null)
        GO_BUILD_DIR=$(go env GOCACHE 2>/dev/null)
    else
        GO_MOD_DIR="${GOMODCACHE:-}"; GO_BUILD_DIR="${GOCACHE:-}"
    fi
    [ -z "$GO_MOD_DIR" ]   && GO_MOD_DIR="$HOME/go/pkg/mod"
    [ -z "$GO_BUILD_DIR" ] && GO_BUILD_DIR="$HOME/Library/Caches/go-build"
    reclaim_via_command "Go module cache" "$GO_MOD_DIR"   "go clean -modcache"
    reclaim_via_command "Go build cache"  "$GO_BUILD_DIR" "go clean -cache"
    note_handled "go-build"
fi

if command -v dotnet >/dev/null 2>&1; then
    reclaim_via_command "NuGet packages" "$HOME/.nuget/packages" \
        "dotnet nuget locals all --clear"
else
    reclaim_path "NuGet packages" "$HOME/.nuget/packages"
fi

if command -v uv >/dev/null 2>&1; then
    if [ "$APPLY" -eq 1 ]; then UV_CACHE=$(uv cache dir 2>/dev/null)
    else                        UV_CACHE="${UV_CACHE_DIR:-}"; fi
    [ -z "$UV_CACHE" ] && UV_CACHE="$HOME/Library/Caches/uv"
    reclaim_via_command "uv cache" "$UV_CACHE" "uv cache clean"
    note_handled "uv"
fi

if command -v pip3 >/dev/null 2>&1; then
    reclaim_via_command "pip cache" "$HOME/Library/Caches/pip" "pip3 cache purge"
    note_handled "pip"
fi

if command -v brew >/dev/null 2>&1; then
    reclaim_via_command "Homebrew downloads" "$HOME/Library/Caches/Homebrew" \
        "brew cleanup -s"
    note_handled "Homebrew"
fi

# ─── 2. Toolchain caches (table-driven — add your own here) ──────────────────
#
# Format: Label|path relative to $HOME
#
# Deliberately narrow. Note we target sub-paths, never a tool's whole home
# directory: ~/.cargo/registry/cache not ~/.cargo (which holds installed
# binaries), ~/.gradle/caches not ~/.gradle (which holds gradle.properties,
# often containing signing credentials), ~/.m2/repository not ~/.m2 (settings).

TOOLCHAIN_CACHES="
Xcode DerivedData|Library/Developer/Xcode/DerivedData
Cargo registry cache|.cargo/registry/cache
Cargo registry sources|.cargo/registry/src
Maven repository|.m2/repository
Gradle caches|.gradle/caches
CocoaPods cache|Library/Caches/CocoaPods
Yarn cache (global)|Library/Caches/Yarn
Yarn cache (berry)|.yarn/cache
pnpm store|Library/pnpm/store
pnpm store (legacy)|.pnpm-store
JetBrains IDE caches|Library/Caches/JetBrains
Playwright browsers|Library/Caches/ms-playwright
Electron build cache|Library/Caches/electron
electron-builder cache|Library/Caches/electron-builder
Deno cache|Library/Caches/deno
Bun install cache|.bun/install/cache
Dart/Flutter pub cache|.pub-cache
Composer cache|Library/Caches/composer
Poetry cache|Library/Caches/pypoetry
sccache|Library/Caches/Mozilla.sccache
node-gyp headers|Library/Caches/node-gyp
staticcheck cache|Library/Caches/staticcheck
Tectonic LaTeX cache|Library/Caches/Tectonic
Typescript/tsc cache|Library/Caches/typescript
"

section "Toolchain caches"

while IFS='|' read -r label rel; do
    [ -z "$label" ] && continue
    note_handled "$(basename "$rel")"
    reclaim_path "$label" "$HOME/$rel"
done <<EOF
$TOOLCHAIN_CACHES
EOF

# vscode-cpptools holds the C++ IntelliSense browse database. Rebuilt on next
# open, but that is slow on a large project, so only when VS Code is closed.
if [ -d "$HOME/Library/Caches/vscode-cpptools" ]; then
    note_handled "vscode-cpptools"
    if app_running "Code" "Electron" "Visual Studio Code" "Cursor"; then
        skip "vscode-cpptools" "editor is running — quit it first"
    else
        reclaim_path "vscode-cpptools (IntelliSense DB)" \
            "$HOME/Library/Caches/vscode-cpptools"
    fi
fi

# cpprun compiled binaries (preserve precompiled <bits/stdc++.h> PCH under pch/)
if [ -d "$HOME/.cache/cpprun" ]; then
    note_handled "cpprun"
    cpprun_kb=0
    cpprun_n=0
    for f in "$HOME/.cache/cpprun"/*; do
        [ -f "$f" ] || continue
        cpprun_kb=$((cpprun_kb + $(size_kb "$f")))
        cpprun_n=$((cpprun_n + 1))
    done
    if [ "$cpprun_n" -gt 0 ]; then
        TOTAL_KB=$((TOTAL_KB + cpprun_kb))
        if [ "$APPLY" -eq 1 ]; then
            cpprun_ok=1
            for f in "$HOME/.cache/cpprun"/*; do
                [ -f "$f" ] || continue
                safe_remove "$f" || cpprun_ok=0
            done
            if [ "$cpprun_ok" -eq 1 ]; then
                printf '  removed     %-42s %8s\n' "cpprun binaries ($cpprun_n file(s), kept pch/)" "$(human_kb "$cpprun_kb")"
            fi
        else
            printf '  would free  %-42s %8s\n' "cpprun binaries ($cpprun_n file(s), kept pch/)" "$(human_kb "$cpprun_kb")"
        fi
    fi
fi

# ─── 3. Puppeteer / Playwright browser downloads ─────────────────────────────
# These pin a browser build per version; old versions accumulate silently and
# are re-downloaded on demand. Keep the most recently used build, drop the rest.

section "Pinned browser downloads"

PPTR="$HOME/.cache/puppeteer"
note_handled "puppeteer"
note_handled "ms-playwright"
if [ -d "$PPTR" ]; then
    for kind in chrome chrome-headless-shell firefox; do
        d="$PPTR/$kind"
        [ -d "$d" ] || continue
        n=0
        while IFS= read -r v; do
            [ -z "$v" ] && continue
            [ -d "$d/$v" ] || continue
            n=$((n + 1))
            if [ "$n" -eq 1 ]; then
                printf '  keeping     %-42s %8s\n' "$kind/$v (newest)" \
                    "$(human_kb "$(size_kb "$d/$v")")"
            else
                reclaim_path "$kind/$v" "$d/$v"
            fi
        done < <(ls -1t "$d" 2>/dev/null)
        for z in "$d"/*.zip; do
            [ -f "$z" ] && reclaim_path "$kind/$(basename "$z") (leftover)" "$z"
        done
    done
fi

# ─── 4. Electron / desktop application caches ────────────────────────────────
# Chromium-under-Electron caches, rebuilt on demand. App state (IndexedDB,
# Local Storage, Session Storage) is meaningful and never touched.

section "Application caches"

APPSUP="$HOME/Library/Application Support"

# Format: Application Support dir|Label|process name[ process name...]
ELECTRON_APPS="
Antigravity|Antigravity|Antigravity
Claude|Claude desktop|Claude
Code|VS Code|Code Electron Visual Studio Code
Code - Insiders|VS Code Insiders|Code - Insiders
Cursor|Cursor|Cursor
obsidian|Obsidian|Obsidian
Slack|Slack|Slack
discord|Discord|Discord
Notion|Notion|Notion
Figma|Figma|Figma
Postman|Postman|Postman
Signal|Signal|Signal
Spotify|Spotify|Spotify
Linear|Linear|Linear
"

while IFS='|' read -r dir label procs; do
    [ -z "$dir" ] && continue
    app_dir="$APPSUP/$dir"
    [ -d "$app_dir" ] || continue
    # shellcheck disable=SC2086
    if app_running $procs; then
        skip "$label" "app is running — quit it first"
        continue
    fi
    for sub in "Cache" "Code Cache" "GPUCache" "DawnWebGPUCache" \
               "DawnGraphiteCache" "ShaderCache"; do
        [ -e "$app_dir/$sub" ] && reclaim_path "$label / $sub" "$app_dir/$sub"
    done
done <<EOF
$ELECTRON_APPS
EOF

# Chrome's HTTP cache. Separate from the profile data in Application Support —
# no history, cookies or passwords here. Refills gradually as you browse.
note_handled "Google"
if [ -d "$HOME/Library/Caches/Google/Chrome" ]; then
    if app_running "Google Chrome"; then
        skip "Chrome HTTP cache" "Chrome is running — quit it first"
    else
        reclaim_path "Chrome HTTP cache" "$HOME/Library/Caches/Google/Chrome"
    fi
fi

# ─── 5. Downloaded ML models (opt-in) ────────────────────────────────────────
# Opt-in because these are large and get re-downloaded — a poor fit for a
# recurring schedule, fine as a one-off.

section "Downloaded ML models (opt-in: --models)"

CHROME_DIR="$APPSUP/Google/Chrome"
CHROME_MODEL_DIRS="OptGuideOnDeviceModel OptGuideOnDeviceClassifierModel
optimization_guide_model_store screen_ai WasmTtsEngine component_crx_cache
extensions_crx_cache GraphiteDawnCache OnDeviceHeadSuggestModel"

if [ -d "$CHROME_DIR" ]; then
    if [ "$MODELS" -eq 0 ]; then
        c_kb=0
        for sub in $CHROME_MODEL_DIRS; do
            c_kb=$((c_kb + $(size_kb "$CHROME_DIR/$sub")))
        done
        [ "$c_kb" -gt 0 ] && skip "Chrome on-device models" \
            "$(human_kb "$c_kb") available — pass --models"
    elif app_running "Google Chrome"; then
        skip "Chrome on-device models" "Chrome is running — quit it first"
    else
        # Chrome's profiles (Default, Profile N) are in the denylist and are
        # never touched here.
        for sub in $CHROME_MODEL_DIRS; do
            [ -e "$CHROME_DIR/$sub" ] && reclaim_path "Chrome / $sub" "$CHROME_DIR/$sub"
        done
    fi
fi

HF_CACHE="${HF_HOME:-$HOME/.cache/huggingface}"
note_handled "huggingface"
if [ -d "$HF_CACHE" ]; then
    if [ "$MODELS" -eq 0 ]; then
        skip "HuggingFace hub" "$(human_kb "$(size_kb "$HF_CACHE")") available — pass --models"
    else
        reclaim_path "HuggingFace hub" "$HF_CACHE"
    fi
fi

OLLAMA_DIR="$HOME/.ollama/models"
if [ -d "$OLLAMA_DIR" ]; then
    report_only "Ollama models" "$OLLAMA_DIR" \
        "manage with 'ollama rm <model>' — not deleted here"
fi

# ─── 6. Trash (opt-in, prompts) ──────────────────────────────────────────────

section "Trash (opt-in: --empty-trash)"

TRASH="$HOME/.Trash"
TRASH_KB=$(size_kb "$TRASH")
if [ "$TRASH_KB" -eq 0 ] 2>/dev/null; then
    printf '  Trash is empty.\n'
elif [ "$EMPTY_TRASH" -eq 0 ]; then
    skip "Trash" "$(human_kb "$TRASH_KB") — pass --empty-trash"
elif [ "$APPLY" -eq 0 ]; then
    printf '  would free  %-42s %8s\n' "Trash" "$(human_kb "$TRASH_KB")"
    TOTAL_KB=$((TOTAL_KB + TRASH_KB))
else
    proceed=1
    if [ "$ASSUME_YES" -eq 0 ]; then
        printf '  Permanently delete %s from Trash? Cannot be undone. [y/N] ' \
            "$(human_kb "$TRASH_KB")"
        read -r reply </dev/tty || reply=""
        case "$reply" in [Yy]*) ;; *) proceed=0 ;; esac
    fi
    if [ "$proceed" -eq 1 ]; then
        find "$TRASH" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} + 2>/dev/null
        TOTAL_KB=$((TOTAL_KB + TRASH_KB))
        printf '  emptied     %-42s %8s\n' "Trash" "$(human_kb "$TRASH_KB")"
    else
        skip "Trash" "declined"
    fi
fi

# ─── 7. Report only — never deleted automatically ────────────────────────────

section "Report only — never deleted by this script"

report_only "~/Library/Caches (rest)" "$HOME/Library/Caches" \
    "remainder is mostly Apple system cache"
report_only "Claude vm_bundles" "$APPSUP/Claude/vm_bundles" \
    "live VM image — in use"
report_only "iCloud Drive" "$HOME/Library/Mobile Documents" \
    "synced — deleting propagates to all devices"
report_only "Chrome profile" "$CHROME_DIR/Default" \
    "history, passwords, extensions"
report_only "Docker Desktop" "$HOME/Library/Containers/com.docker.docker" \
    "run 'docker system df', then prune deliberately"
report_only "OrbStack" "$HOME/Library/Group Containers/HUAQ24HBR6.dev.orbstack" \
    "manage containers/VMs with 'orb' or 'docker system prune'"
report_only "Xcode iOS DeviceSupport" "$HOME/Library/Developer/Xcode/iOS DeviceSupport" \
    "regenerates per device/OS — delete old ones by hand"
report_only "Xcode Archives" "$HOME/Library/Developer/Xcode/Archives" \
    "shipped builds — keep unless you know otherwise"
report_only "Android emulator images" "$HOME/.android/avd" \
    "AVD data, not cache — remove via Android Studio"

# Project directories: find whichever convention this machine uses.
for pd in dev Projects projects code Code src repos workspace Developer; do
    [ -d "$HOME/$pd" ] || continue
    nm_kb=0
    while IFS= read -r d; do nm_kb=$((nm_kb + $(size_kb "$d"))); done \
        < <(find "$HOME/$pd" -maxdepth 4 -type d -name node_modules -prune -print 2>/dev/null)
    [ "$nm_kb" -gt 0 ] && printf '  %-30s %8s   %s\n' "node_modules in ~/$pd" \
        "$(human_kb "$nm_kb")" "rebuild with 'npm install' — per project by hand"
    bo_kb=0
    while IFS= read -r d; do bo_kb=$((bo_kb + $(size_kb "$d"))); done \
        < <(find "$HOME/$pd" -maxdepth 5 -type d \( -name bin -o -name obj -o -name target \) -prune -print 2>/dev/null)
    [ "$bo_kb" -gt 0 ] && printf '  %-30s %8s   %s\n' "build output in ~/$pd" \
        "$(human_kb "$bo_kb")" "rebuild from source — per project by hand"
done

if [ -d "$HOME/Downloads" ]; then
    inst_kb=0; inst_n=0
    while IFS= read -r f; do
        inst_kb=$((inst_kb + $(size_kb "$f"))); inst_n=$((inst_n + 1))
    done < <(find "$HOME/Downloads" -maxdepth 3 -type f \
             \( -name '*.dmg' -o -name '*.pkg' -o -name '*.iso' \) 2>/dev/null)
    [ "$inst_n" -gt 0 ] && printf '  %-30s %8s   %s\n' "installers in ~/Downloads" \
        "$(human_kb "$inst_kb")" "$inst_n file(s) — delete once installed"
fi

# ─── 8. Gap report (--verbose) ───────────────────────────────────────────────
# What this script has no rule for. On an unfamiliar machine this is the part
# that tells you what you're missing, rather than silently under-cleaning.

if [ "$VERBOSE" -eq 1 ]; then
    section "No rule for these (--verbose)"
    min_kb=$((VERBOSE_MIN_MB * 1024))
    for root in "$HOME/Library/Caches" "$HOME/.cache"; do
        [ -d "$root" ] || continue
        while IFS= read -r d; do
            b=$(basename "$d")
            case "$b" in com.apple.*|.*) continue ;; esac
            is_handled "$b" && continue
            kb=$(size_kb "$d")
            [ "$kb" -lt "$min_kb" ] && continue
            printf '  %-46s %8s   no rule\n' "${d#"$HOME"/}" "$(human_kb "$kb")"
        done < <(find "$root" -mindepth 1 -maxdepth 1 -type d 2>/dev/null)
    done
    printf '  (nothing listed = every cache over %sMB is covered)\n' "$VERBOSE_MIN_MB"
fi

# ─── Summary ─────────────────────────────────────────────────────────────────

printf '\n%s\n' "$(printf '%.0s─' $(seq 1 64))"
if [ "$APPLY" -eq 1 ]; then
    printf 'Reclaimed: %s\n' "$(human_kb "$TOTAL_KB")"
else
    printf 'Would reclaim: %s   (re-run with --apply to do it)\n' "$(human_kb "$TOTAL_KB")"
fi

if [ -n "$SKIPPED" ]; then
    printf '\nSkipped:\n'
    printf '%b' "$SKIPPED"
fi

printf '\nDisk free: '
df -h / 2>/dev/null | awk 'NR==2{print $4" available of "$2}'
