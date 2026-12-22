# Dotfiles (MacBook Air M1 — Clean & Lean)

Minimal, modern macOS developer setup tuned for an **8 GB MacBook Air M1**: no Oh My Zsh, no overlapping version managers, no background bloat, automatic latest-stable updates, and update-proof tooling across macOS upgrades.

## Latest Stable Updates & Developer Mindset

- **Unpinned Stable Toolchains:** Core Homebrew formulae (`node`, `gcc`, `uv`, `ripgrep`, `fd`, `fzf`, `bat`, `git-delta`, `starship`) track the latest stable releases cleanly without heavy version managers (`nvm`, `pyenv`, `conda`).
- **One-Stop Maintenance & Post-Update Command (`mac-update`):** Upgrades all Homebrew formulae, GUI casks (`--greedy-latest`, including `antigravity-cli`), `uv` Python + `uv` tools, VS Code extensions (`code --update-extensions`), native Vim 9 packages, syncs `~/.local/bin/g++-brew` + rebuilds `<bits/stdc++.h>` PCH automatically whenever GCC or the macOS SDK updates, syncs `monitor-watcher`, checks `softwareupdate -l`, and finishes with `mac-doctor` (pass `--clean` to also run `mac-cleanup.sh --apply`).
- **Automatic OS, Security & App Store Updates:** The `software_update` group in `scripts/macos-defaults.sh` enables `AutomaticDownload`, `CriticalUpdateInstall`, `ConfigDataInstall`, `AutomaticallyInstallMacOSUpdates`, Rapid Security Responses (`SplatEnabled`), and App Store `AutoUpdate`.
- **Update-Proof Across macOS Upgrades:** `install.sh` and `scripts/macos-defaults.sh` detect `sw_vers` dynamically, apply defaults with best-effort resilience (warn-and-continue instead of crashing if Apple changes a key), point VS Code C++ at the stable `~/.local/bin/g++-brew` symlink, and provide `mac-doctor` (`install.sh --doctor`) to verify everything after any OS update.
- **8 GB M1 Discipline:** Zero idle menu-bar bloat, `vim` as `$EDITOR` (VS Code only for `$VISUAL`), global `fsmonitor` disabled, and Electron/Xcode/build caches cleaned safely via `~/.local/bin/mac-cleanup.sh`.

## Included

| Path | Target | Purpose |
| :--- | :--- | :--- |
| `Brewfile` | Homebrew | Core CLI (`jq`, `rg`, `fd`, `fzf`), `uv`, Node 26 LTS + `typescript-language-server`, Homebrew GCC, essential apps & `antigravity-cli` (+ commented optionals) |
| `CHEATSHEET.md` | Reference + `cheat` CLI | Plain-English daily Mac & SWE productivity guide + 4-week habit plan |
| `install.sh` | Runner | Full 9-step interactive setup wizard & `--doctor` health checker (`--all`, `--brew`, `--brew-extras`, `--macos`, `--python`, `--ssh-github`, `--agents`, `--monitor-watcher`, `--links-only`, `--yes`) |
| `zsh/.zshenv`, `zsh/.zprofile`, `zsh/.zshrc` | `~/.zshenv`, `~/.zprofile`, `~/.zshrc` | XDG Base Directory clutter prevention, Homebrew login setup, zero-fork cached completion, Starship, `fzf`/`fd`/`bat`/`eza`, `zoxide`, `cheat`/`mac-help`, `cpprun`, `mac-update`, `mac-doctor` |
| `git/.gitconfig`, `git/.gitignore_global` | `~/.gitconfig`, `~/.gitignore_global` | Git + `delta` (Catppuccin Mocha), `vim` editor, `zdiff3`, `updateRefs`, `gh` auth helper, OS ignores |
| `config/starship.toml` | `~/.config/starship.toml` | Universal 2-line adaptive prompt (works in Ghostty, VS Code, Antigravity & SSH) |
| `config/ghostty/config` | `~/.config/ghostty/config` | Native GPU terminal config (tabs titlebar, left Option-as-Alt, SSH terminfo) |
| `config/linearmouse/linearmouse.json` | `~/.config/linearmouse/linearmouse.json` | Logitech mouse scroll, pointer speed, and button settings |
| `config/delta/`, `config/bat/` | `~/.config/{delta,bat}/` | Catppuccin Mocha syntax & diff themes |
| `ssh/config` | `~/.ssh/config` | GitHub over port `443` (`ssh.github.com`) |
| `vim/.vimrc`, `vim/colors/catppuccin.vim` | `~/.vimrc`, `~/.config/vim/colors/catppuccin.vim` | Modern Vim 9.1 SWE setup (Catppuccin Mocha/Latte, LSP, fzf, Git, Antigravity CLI) |
| `config/clangd/config.yaml` | `~/Library/Preferences/clangd/config.yaml` | C++20 `<bits/stdc++.h>` LSP config via `g++-brew` |
| `vscode/settings.json` | `~/Library/Application Support/Code/User/settings.json` | Clean VS Code defaults + version-agnostic `~/.local/bin/g++-brew` compiler path |
| `hammerspoon/init.lua` | `~/.hammerspoon/init.lua` | Multi-monitor Focus Follows Mouse + window throw, app-jump & paste hotkeys |
| `scripts/monitor-watcher.swift` | `~/.local/bin/monitor-watcher` | Native LaunchAgent: runs BetterDisplay & Hammerspoon on external display, LinearMouse on external/BT mouse |
| `scripts/macos-defaults.sh` | Interactive script | 13-group interactive macOS developer settings selector (`--dry-run`, `--all`, `--only`, `--no-sudo`, `[p]review`) |
| `scripts/mac-cleanup.sh` | `~/.local/bin/mac-cleanup.sh` | Safe dry-run-by-default developer cache cleaner |

---

## Why Each File Exists (Plain-English Guide)

- **`Brewfile` (Your Software Shopping List):** Lists every essential CLI tool and desktop app (Python via `uv`, Node + `typescript-language-server`, Homebrew `gcc`, Ghostty, VS Code, Antigravity + `antigravity-cli` (`agy`), Obsidian, Hammerspoon, LinearMouse, BetterDisplay, LocalSend) so one command (`brew bundle`) reinstalls your machine cleanly, and `mac-update` keeps them all updated together. Extra tools (`go`, `dotnet@10`, `lazygit`, `btop`, `orbstack`, `stats`, `ffmpeg`, `yt-dlp`) stay commented out so you start with zero bloat and only install what you need later.
- **`CHEATSHEET.md` (Plain-English Productivity & Tool Guide):** Explains what every tool on your Mac actually does, groups daily commands & shortcuts by goal (*"I want to… → Do this"*), powers `cheat --full` (`Ctrl+O` inside `cheat`), and includes a low-overwhelm **3-per-week** habit plan.
- **`install.sh` (The Full Interactive Wizard & `--doctor`):** Launches a 9-step interactive wizard on a terminal covering symlink selection (`[c]ustomize links`), `--force` backup/replace (saved cleanly under `~/.local/state/dotfiles/backups/`), core `Brewfile` + interactive optional tool picker (`--brew-extras`), 13-group macOS settings checklist, latest stable Python via `uv`, SSH key/GitHub CLI auth, `~/.agents` restore, and the native `monitor-watcher` LaunchAgent — plus a read-only `[d]octor` (`--doctor`) health check and `--all` / `--links-only` / `--yes` flags. Maintains `~/.local/bin/g++-brew` and **copies** `ssh/config` with strict `600` permissions.
- **`zsh/.zshenv`, `zsh/.zprofile`, `zsh/.zshrc` (Clean Three-File Zsh Startup):**
  - `.zshenv` sets XDG Base Directory variables (`XDG_*_HOME`), disables Terminal.app `~/.zsh_sessions`, and redirects `less`, `python`, `node`, `sqlite`, `npm`, and `go` history/caches out of `$HOME`.
  - `.zprofile` runs once when a login shell starts — its only job is putting Apple Silicon Homebrew (`/opt/homebrew/bin`) onto `PATH`.
  - `.zshrc` runs every time you open a terminal tab — storing shell history in `~/.local/state/zsh/history` and `zcompdump` in `~/.cache/zsh/zcompdump`, plus setting up `Starship` prompt, `zoxide`, `fzf` + `fd`, `eza`/`bat`, `cheat` (`mac-help` interactive shortcut search), `rgi`/`gcb`/`ports`/`killport`/`tmp`, `cpprun`/`cpp-pch` (fast C++ CP runner with versioned `<bits/stdc++.h>` PCH), `awake`, `mac-update`, and `mac-doctor`.
- **`git/.gitconfig` & `git/.gitignore_global`:** Stores your Git author identity, lightweight `vim` commit editor, modern defaults (`pull.rebase = true`, `rebase.updateRefs = true`, `push.autoSetupRemote = true`, `rerere`, `zdiff3` 3-way conflict view, semver `tag.sort`), `delta` colorized diffs, `gh` HTTPS auth integration, and global macOS junk ignores (`.DS_Store`, `*.swp`) so you never accidentally commit them.
- **`config/starship.toml`:** Universal 2-line adaptive prompt using semantic ANSI colors and clean Unicode symbols — works identically in Ghostty (Catppuccin Mocha), VS Code (Solarized Light), Antigravity, Apple Terminal, and SSH without Powerline seams or Nerd Font glitches, showing directory, Git branch/state/status, active language versions, Docker/direnv, command duration, exit codes, background jobs, and sudo status.
- **`config/delta/catppuccin.gitconfig` & `config/bat/themes/Catppuccin Mocha.tmTheme`:** Matching **Catppuccin Mocha** color palettes used by `delta` (for readable `git diff`) and `bat` (for syntax-highlighted file previews and `man` pages).
- **`config/ghostty/config`:** Tells Ghostty to use JetBrainsMono Nerd Font, Catppuccin Mocha colors, integrated tab titlebar, left `Option` as `Alt` (for terminal/fzf shortcuts while keeping right `Option` for macOS symbols), copy-on-select, and SSH terminfo forwarding.
- **`config/linearmouse/linearmouse.json`:** Preserves your Logitech mouse reverse vertical scroll, high-resolution wheel, pointer speed, middle-click auto-scroll, and back/forward buttons across resets.
- **`ssh/config`:** Routes `git@github.com` over **port 443 (`ssh.github.com`)** with `IdentitiesOnly yes`, plus global Keychain, `ControlMaster` connection reuse, and `ServerAliveInterval` defaults. Contains **zero secret keys** (you generate a fresh `id_ed25519` key after reset).
- **`vim/.vimrc` & `vim/colors/catppuccin.vim`:** Modern Vim 9.1 SWE setup stored cleanly under XDG: custom **Catppuccin Mocha** (dark) + `<leader>bg` **Catppuccin Latte** (light) theme, native Vim 9 LSP (`yegappan/lsp` with `clangd`, `basedpyright`, `ruff`, `typescript-language-server`), `fzf.vim` (`<leader>ff` / `<leader>fg` / `<leader>fb`), `vim-gitgutter`, `vim-fugitive`, `vim-surround`, `lexima.vim` auto-pairs, built-in Vim 9.1 packages (`comment`, `editorconfig`, `hlyank`, `nohlsearch`, `matchit`, `cfilter`), hybrid line numbers, per-language indentation, and built-in terminal toggle (`<leader>t`).
  - *Quick Vim LSP, Git & AI cheat sheet (`Space ?` or `:Cheat` inside Vim opens a floating popup card):* `gd` go-to-definition, `gr` references, `K` hover docs, `<leader>rn` rename, `<leader>ca` code action, `<leader>cf` format, `[d`/`]d` diagnostics, `]c`/`[c` Git hunks, `<leader>gs` Git status, `<leader>gb` Git blame, `<leader>ai` toggle Antigravity CLI (`agy`) split, `<leader>af` ask `agy` about current file.
- **`config/clangd/config.yaml`:** Symlinked to `~/Library/Preferences/clangd/config.yaml` so Apple `clangd` queries `~/.local/bin/g++-brew` with `-std=c++20`, giving zero warnings and full STL IntelliSense on `#include <bits/stdc++.h>`.
- **`vscode/settings.json`:** Restores your VS Code theme (`Solarized Light`), Nerd Font, low-RAM watcher/search excludes, and C++ defaults pointing to `~/.local/bin/g++-brew` so GCC upgrades never break IntelliSense.
- **`hammerspoon/init.lua`:** Custom Focus Follows Mouse + productivity hotkeys: smoothly moves focus across monitors using zero synchronous Accessibility IPC during window drags, plus window throw (`⌃⌥⌘ ↑/↓`), direct app-jumps (`⌃⌥ G/V/A/C/O`), and paste-as-keystrokes (`⌃⌥⌘ V`), with commented extras for window resizing, cursor warp, desk layout, and auto-mute on unplug.
- **`scripts/monitor-watcher.swift`:** Event-driven LaunchAgent (`com.eftikharazim.monitor-watcher`, 0% idle CPU) combining AppKit screen-parameter notifications, `CGDisplayRegisterReconfigurationCallback`, and `IOKit` registry notifications (plus a 20s coalesced drift safety check): automatically starts **BetterDisplay** & **Hammerspoon** when an external monitor connects and **LinearMouse** when an external/Bluetooth mouse connects, and gracefully quits each when disconnected — so none of them run at login or in the background when unused.
  - *BetterDisplay note:* BetterDisplay Free retains native `2560×1440 @ 100Hz` and keyboard DDC brightness/volume forever after its 14-day Pro trial expires (only CLI control and custom HiDPI slider scaling are Pro-only).
  - **Recommended Mi Monitor (`2560×1440`) settings:** runs at `2560×1440 Native @ 100Hz 10bpc` (Mode `52`) for crisp 1:1 sharpness, full workspace, and lowest GPU/RAM footprint on 8 GB M1. Switch scaling anytime via `betterdisplaycli`:
    ```bash
    betterdisplaycli get -name="Mi Monitor" -displayModeList              # find mode number
    betterdisplaycli set -name="Mi Monitor" -displayModeNumber=52         # 2560x1440 Native 100Hz (default)
    betterdisplaycli set -name="Mi Monitor" -displayModeNumber=79         # 2560x1440 HiDPI 100Hz (5K->1440p)
    betterdisplaycli set -name="Mi Monitor" -displayModeNumber=76         # 2048x1152 HiDPI 100Hz (larger UI)
    ```
- **`scripts/macos-defaults.sh`:** Update-proof 13-group interactive selector for macOS developer preferences (detects OS dynamically with best-effort per-setting resilience) — covering Appearance & external-monitor font smoothing, Window Manager (`⌥`-drag tiling with edge-drag snag disabled for multi-monitor dragging), Keyboard + `Ctrl+Cmd` window drag, Trackpad & Mouse, Dock/Spaces/Hot Corners, Finder & `.DS_Store` hygiene, Screenshots, optional `F1–F12` / `CreateDesktop`, and optional `[sudo]` groups (Touch ID for `sudo`, Firewall + Stealth Mode, `pmset` power tuning, and `software_update` automatic stable macOS/Security/App Store updates). Supports `[p]review`, `--dry-run`, `--all`, `--only`, `--no-sudo`, `--yes`, and `--list`.
- **`scripts/mac-cleanup.sh`:** Safe, dry-run-by-default cache cleaner for macOS (`~/.local/bin/mac-cleanup.sh`) to run quarterly so "System Data" never balloons again.

---

## Fresh Mac Setup (~15 Minutes)

### 1. Xcode Command Line Tools & Homebrew
```bash
xcode-select --install
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv zsh)"
```

### 2. Clone Dotfiles & Run the Full Interactive Wizard
```bash
git clone https://github.com/EftikharAzim/dotfiles.git ~/dotfiles
~/dotfiles/install.sh
```
The 9-step interactive wizard lets you toggle dotfile symlinks (`[c]ustomize links`), `--force` backup/replace, core `Brewfile` + optional Homebrew tools picker, the 13-group macOS settings checklist, latest stable `uv` Python, SSH key + `gh auth login`, `~/.agents` restore, and the `monitor-watcher` LaunchAgent — or run `[d]octor` anytime.

For one-shot non-interactive fresh setup:
```bash
~/dotfiles/install.sh --all --yes
```
Open **Ghostty** so everything loads with the new Nerd Font, prompt, and shell config.

### 3. Preview or Re-run macOS Settings Anytime
Preview defaults or re-open the interactive 13-group checklist directly:
```bash
~/dotfiles/scripts/macos-defaults.sh --list
~/dotfiles/scripts/macos-defaults.sh --dry-run
~/dotfiles/scripts/macos-defaults.sh              # interactive checklist (supports [p]review)
```
Non-interactive options: `--all` (include optional `fn_keys` + `hide_desktop`), `--only appearance,software_update`, `--no-sudo`, and `--yes`.
*(Log out and back in once afterward so key repeat, Three-Finger Drag, and `Ctrl+Cmd` window drag apply everywhere.)*

### 4. Generate a Fresh SSH Key & Authenticate GitHub
```bash
ssh-keygen -t ed25519 -C "eftikharazim.107308@gmail.com"
eval "$(ssh-agent -s)"
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
gh auth login   # choose SSH, upload ~/.ssh/id_ed25519.pub, and configure git
```
Switch `~/dotfiles` origin to SSH if desired:
```bash
git -C ~/dotfiles remote set-url origin git@github.com:EftikharAzim/dotfiles.git
```
*(Optional: upload `~/.ssh/id_ed25519.pub` on GitHub as a **Signing Key** and uncomment the `[gpg]`/`[commit]` SSH-signing block in `git/.gitconfig`.)*

### 5. Install Latest Stable Python via `uv` *(or toggle step 6 in `install.sh`)*
```bash
uv python install --default --upgrade
```

### 6. Restore Agent Skills & Shared Memory (When Needed)
```bash
git clone --recurse-submodules git@github.com:EftikharAzim/agent-skills.git ~/.agents
```
*(If using Claude Code or Codex later, also clone `claude-config` / `codex-config` and run `~/.agents/scripts/install-shared-sync.sh`.)*

### 7. Manual System Settings Checklist
*(Touch ID for `sudo`, Firewall + Stealth Mode, `pmset` power tuning, and automatic OS/App Store updates are handled as selectable `[sudo]` groups inside `macos-defaults.sh`, and `install.sh` offers to open these panes automatically at the end:)*
- **Privacy & Security → Accessibility:** enable **Hammerspoon** & **LinearMouse**
- **Privacy & Security → Developer Tools:** enable **Ghostty** & **Visual Studio Code** *(speeds up local C++ compile/run loops)*
- **Privacy & Security → FileVault:** ON
- **Keyboard → Keyboard Shortcuts → Modifier Keys:** remap **Caps Lock → Escape** *(great for Vim)*
- **Spotlight → Search Privacy:** exclude heavy project/build folders if needed
- **Battery → Battery Health:** **Optimized Battery Charging** ON
- **BetterDisplay / Hammerspoon / LinearMouse:** turn **OFF** built-in "Start/Launch at login" inside each app (and remove from *Login Items*) so `monitor-watcher` manages their lifecycle automatically
- **Focus:** create a **Coding Focus** mode that auto-enables when Ghostty or VS Code is open
- **General → Login Items & Extensions:** keep minimal
- **Apple Account → iCloud:** Passwords, iCloud Drive, Photos, and Find My Mac ON

---

## Built-In Interactive Cheat Sheets & Daily Productivity

> Full plain-English guide, task-by-task tables, and 4-week habit plan: see **[`CHEATSHEET.md`](./CHEATSHEET.md)**.
> - **In any terminal:** run `cheat` (or `cheat vim`, `cheat git`, `cheat mac`, `cheat --full`) for an interactive fuzzy-searchable reference.
> - **Inside Vim:** press `Space ?` (or `:Cheat`) to open a floating quick-reference popup card right over your code.

### Hammerspoon Hotkeys *(active whenever an external monitor is connected)*
| Shortcut | Action |
| :--- | :--- |
| `⌃⌥⌘ ↑` / `↓` | Throw focused window to the north/south monitor |
| `⌃⌥ G` / `V` / `A` / `C` / `O` | Jump straight to Ghostty / VS Code / Antigravity / Chrome / Obsidian |
| `⌃⌥⌘ V` | Paste clipboard as keystrokes (bypasses paste-blocked fields) |
| `⌃⌥⌘ R` / `T` / `D` / `C` | Reload config / Toggle FFM / Show debug state / Clear focus memory |

*(Commented optional blocks in `hammerspoon/init.lua`: `⌃⌥⌘ 0/F/←/→` resize/center, `⌃⌥⌘ M` cursor warp, `⌃⌥⌘ 1` coding desk layout, auto-mute on unplug.)*

### Shell, Ghostty & 8 GB M1 Workflow
- **Fast navigation & fuzzy search:** `z <part>` / `zi` (`zoxide`), `Ctrl+R` (history), `Ctrl+T` (files with `bat` preview), `Left-⌥ + C` (directory tree jump), plus `rgi` (interactive `rg` + `fzf`), `gcb` (fuzzy branch switch), `ports`/`killport`, and `tmp` (scratch dir).
- **C++ & Python speedups:** `cpp-pch` + `cpprun file.cpp` (zero `a.out` clutter in `~/.cache/cpprun`), `uvx <tool>` for ephemeral CLIs, `ruff check --fix . && ruff format .`.
- **Ghostty splits:** `⌘D` (vertical split), `⌘⇧D` (horizontal split), `⌘⌥Arrows` (switch pane), `⌘⇧Enter` (zoom pane).
- **8 GB M1 RAM discipline:** Enable **Chrome Memory Saver = Maximum** (`chrome://settings/performance`), use Safari for passive reading/videos, use `⌃⌘ + drag` anywhere to move windows, and `⌥ + drag` when you want snap-tiling.

---

## Ongoing Maintenance

- **One-stop post-update & weekly maintenance (Homebrew, casks, GCC/PCH, `uv`, VS Code, Vim packages, `monitor-watcher`, `softwareupdate`, and `mac-doctor`):**
  ```bash
  mac-update           # standard update + full 20-point doctor check
  mac-update --clean   # same + runs ~/.local/bin/mac-cleanup.sh --apply
  ```
- **Verify health after any macOS update (strictly read-only):**
  ```bash
  mac-doctor    # runs ~/dotfiles/install.sh --doctor
  ```
- **Quarterly cache cleanup (dry run first):**
  ```bash
  ~/.local/bin/mac-cleanup.sh
  ~/.local/bin/mac-cleanup.sh --apply
  ```
