# Dotfiles (MacBook Air M1 — Clean & Lean)

Minimal, modern macOS developer setup tuned for an **8 GB MacBook Air M1**: no Oh My Zsh, no overlapping version managers, no background bloat, automatic latest-stable updates, and update-proof tooling across macOS upgrades.

## Latest Stable Updates & Developer Mindset

- **Unpinned Stable Toolchains:** Core Homebrew formulae (`node`, `gcc`, `uv`, `ripgrep`, `fd`, `fzf`, `bat`, `git-delta`, `starship`) track the latest stable releases cleanly without heavy version managers (`nvm`, `pyenv`, `conda`).
- **One-Command System & App Updates (`mac-update`):** Upgrades all Homebrew formulae, GUI casks (`--greedy-latest`), `uv` Python + `uv` tools, VS Code extensions (`code --update-extensions`), and keeps `~/.local/bin/g++-brew` synced to the latest Homebrew GCC.
- **Automatic OS, Security & App Store Updates:** The `software_update` group in `scripts/macos-defaults.sh` enables `AutomaticDownload`, `CriticalUpdateInstall`, `ConfigDataInstall`, `AutomaticallyInstallMacOSUpdates`, Rapid Security Responses (`SplatEnabled`), and App Store `AutoUpdate`.
- **Update-Proof Across macOS Upgrades:** `install.sh` and `scripts/macos-defaults.sh` detect `sw_vers` dynamically, apply defaults with best-effort resilience (warn-and-continue instead of crashing if Apple changes a key), point VS Code C++ at the stable `~/.local/bin/g++-brew` symlink, and provide `mac-doctor` (`install.sh --doctor`) to verify everything after any OS update.
- **8 GB M1 Discipline:** Zero idle menu-bar bloat, `vim` as `$EDITOR` (VS Code only for `$VISUAL`), global `fsmonitor` disabled, and Electron/Xcode/build caches cleaned safely via `~/.local/bin/mac-cleanup.sh`.

## Included

| Path | Target | Purpose |
| :--- | :--- | :--- |
| `Brewfile` | Homebrew | Core CLI (`jq`, `rg`, `fd`, `fzf`), `uv`, Node 26 LTS, Homebrew GCC, essential apps (+ commented optionals) |
| `install.sh` | Runner | Full 8-step interactive setup wizard & `--doctor` health checker (`--all`, `--brew`, `--brew-extras`, `--macos`, `--python`, `--ssh-github`, `--agents`, `--links-only`, `--yes`) |
| `zsh/.zprofile`, `zsh/.zshrc` | `~/.zprofile`, `~/.zshrc` | Homebrew login setup, zero-fork cached completion, Starship, `fzf`/`fd`/`bat`/`eza`, `zoxide`, `awake`, `mac-update`, `mac-doctor` |
| `git/.gitconfig`, `git/.gitignore_global` | `~/.gitconfig`, `~/.gitignore_global` | Git + `delta` (Catppuccin Mocha), `vim` editor, `zdiff3`, `updateRefs`, `gh` auth helper, OS ignores |
| `config/starship.toml` | `~/.config/starship.toml` | Clean 2-line Catppuccin Mocha terminal prompt |
| `config/ghostty/config` | `~/.config/ghostty/config` | Native GPU terminal config (tabs titlebar, left Option-as-Alt, SSH terminfo) |
| `config/linearmouse/linearmouse.json` | `~/.config/linearmouse/linearmouse.json` | Logitech mouse scroll, pointer speed, and button settings |
| `config/delta/`, `config/bat/` | `~/.config/{delta,bat}/` | Catppuccin Mocha syntax & diff themes |
| `ssh/config` | `~/.ssh/config` | GitHub over port `443` (`ssh.github.com`) |
| `vim/.vimrc` | `~/.vimrc` | Fast zero-plugin Vim config |
| `vscode/settings.json` | `~/Library/Application Support/Code/User/settings.json` | Clean VS Code defaults + version-agnostic `~/.local/bin/g++-brew` compiler path |
| `hammerspoon/init.lua` | `~/.hammerspoon/init.lua` | Battery-friendly multi-monitor Focus Follows Mouse |
| `scripts/macos-defaults.sh` | Interactive script | 13-group interactive macOS developer settings selector (`--dry-run`, `--all`, `--only`, `--no-sudo`, `[p]review`) |
| `scripts/mac-cleanup.sh` | `~/.local/bin/mac-cleanup.sh` | Safe dry-run-by-default developer cache cleaner |

---

## Why Each File Exists (Plain-English Guide)

- **`Brewfile` (Your Software Shopping List):** Lists every essential CLI tool and desktop app (Python via `uv`, Node, Homebrew `gcc`, Ghostty, VS Code, Antigravity, Obsidian, Hammerspoon, LinearMouse, LocalSend) so one command (`brew bundle`) reinstalls your machine cleanly, and `mac-update` keeps them all updated together. Extra tools (`go`, `dotnet@10`, `lazygit`, `btop`, `orbstack`, `stats`, `ffmpeg`, `yt-dlp`) stay commented out so you start with zero bloat and only install what you need later.
- **`install.sh` (The Full Interactive Wizard & `--doctor`):** Launches an 8-step interactive wizard on a terminal covering symlink selection (`[c]ustomize links`), `--force` backup/replace, core `Brewfile` + interactive optional tool picker (`--brew-extras`), 13-group macOS settings checklist, latest stable Python via `uv`, SSH key/GitHub CLI auth, and `~/.agents` restore — plus a read-only `[d]octor` (`--doctor`) health check and `--all` / `--links-only` / `--yes` flags. Maintains `~/.local/bin/g++-brew` and **copies** `ssh/config` with strict `600` permissions.
- **`zsh/.zprofile` vs `zsh/.zshrc` (Two Shell Startup Files):**
  - `.zprofile` runs once when a login shell starts — its only job is putting Apple Silicon Homebrew (`/opt/homebrew/bin`) onto `PATH`.
  - `.zshrc` runs every time you open a terminal tab — it sets up your history, 24h-cached Tab autocomplete, `Starship` prompt, smart directory jumping (`zoxide`), fuzzy search (`fzf` + `fd`), nicer `ls`/`cat` (`eza`/`bat`), `awake` (keeps Mac awake without an extra app), `mac-update`, and `mac-doctor`.
- **`git/.gitconfig` & `git/.gitignore_global`:** Stores your Git author identity, lightweight `vim` commit editor, modern defaults (`pull.rebase = true`, `rebase.updateRefs = true`, `push.autoSetupRemote = true`, `rerere`, `zdiff3` 3-way conflict view, semver `tag.sort`), `delta` colorized diffs, `gh` HTTPS auth integration, and global macOS junk ignores (`.DS_Store`, `*.swp`) so you never accidentally commit them.
- **`config/starship.toml`:** Configures a clean 2-line prompt bar — showing your folder, Git branch/status, active language version (Python/Node/Go/C), time, and command duration on line 1 while leaving full width for typing on a 13" screen.
- **`config/delta/catppuccin.gitconfig` & `config/bat/themes/Catppuccin Mocha.tmTheme`:** Matching **Catppuccin Mocha** color palettes used by `delta` (for readable `git diff`) and `bat` (for syntax-highlighted file previews and `man` pages).
- **`config/ghostty/config`:** Tells Ghostty to use JetBrainsMono Nerd Font, Catppuccin Mocha colors, integrated tab titlebar, left `Option` as `Alt` (for terminal/fzf shortcuts while keeping right `Option` for macOS symbols), copy-on-select, and SSH terminfo forwarding.
- **`config/linearmouse/linearmouse.json`:** Preserves your Logitech mouse reverse vertical scroll, high-resolution wheel, pointer speed, middle-click auto-scroll, and back/forward buttons across resets.
- **`ssh/config`:** Routes `git@github.com` over **port 443 (`ssh.github.com`)** with `IdentitiesOnly yes`, plus global Keychain + `ServerAliveInterval` defaults. Contains **zero secret keys** (you generate a fresh `id_ed25519` key after reset).
- **`vim/.vimrc`:** Makes terminal `vim` cozy and fast for quick config/commit edits (line numbers, system clipboard, mouse support, smart search, persistent undo, 4-space indent) with **zero plugins** so it launches instantly.
- **`vscode/settings.json`:** Restores your VS Code theme (`Solarized Light`), Nerd Font, low-RAM watcher/search excludes, and C++ defaults pointing to `~/.local/bin/g++-brew` so GCC upgrades never break IntelliSense.
- **`hammerspoon/init.lua`:** Custom Focus Follows Mouse script: when you plug into an external monitor and move the pointer across screens, focus follows automatically without clicking — and stays idle on 1 screen to save M1 battery.
- **`scripts/macos-defaults.sh`:** Update-proof 13-group interactive selector for macOS developer preferences (detects OS dynamically with best-effort per-setting resilience) — covering Appearance & Spotlight Clipboard, Window Manager edge-to-edge tiling, Keyboard + `Ctrl+Cmd` window drag, Trackpad & Mouse, Dock/Spaces/Hot Corners, Finder & `.DS_Store` hygiene, Screenshots, optional `F1–F12` / `CreateDesktop`, and optional `[sudo]` groups (Touch ID for `sudo`, Firewall + Stealth Mode, `pmset` power tuning, and `software_update` automatic stable macOS/Security/App Store updates). Supports `[p]review`, `--dry-run`, `--all`, `--only`, `--no-sudo`, `--yes`, and `--list`.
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
The 8-step interactive wizard lets you toggle dotfile symlinks (`[c]ustomize links`), `--force` backup/replace, core `Brewfile` + optional Homebrew tools picker, the 13-group macOS settings checklist, latest stable `uv` Python, SSH key + `gh auth login`, and `~/.agents` restore — or run `[d]octor` anytime.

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
- **General → Login Items & Extensions:** keep minimal
- **Apple Account → iCloud:** Passwords, iCloud Drive, Photos, and Find My Mac ON

---

## Ongoing Maintenance

- **Update everything (Homebrew formulae, `--greedy-latest` casks, `g++-brew`, `uv` Python + tools, and VS Code extensions):**
  ```bash
  mac-update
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
