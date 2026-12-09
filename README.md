# Dotfiles (MacBook Air M1 — Clean & Lean)

Minimal, modern macOS developer setup tuned for an **8 GB MacBook Air M1**: no Oh My Zsh, no overlapping version managers, no background bloat, and 1-command updates across Homebrew formulae, casks, and `uv` Python.

## Included

| Path | Target | Purpose |
| :--- | :--- | :--- |
| `Brewfile` | Homebrew | Core CLI, Node 26 LTS, Go 1.27, `uv`, essential apps (+ commented optionals) |
| `install.sh` | Runner | Idempotent symlink installer (safely backs up existing files on `--force`) |
| `zsh/.zprofile`, `zsh/.zshrc` | `~/.zprofile`, `~/.zshrc` | Homebrew login setup, fast cached completion, Starship, `fzf`/`fd`/`bat`/`eza`, `zoxide`, `awake`, `mac-update` |
| `git/.gitconfig`, `git/.gitignore_global` | `~/.gitconfig`, `~/.gitignore_global` | Git + `delta` (Catppuccin Mocha), `zdiff3`, `fsmonitor`, `gh` auth helper, OS ignores |
| `config/starship.toml` | `~/.config/starship.toml` | Clean Catppuccin Mocha terminal prompt |
| `config/ghostty/config` | `~/.config/ghostty/config` | Native GPU terminal config |
| `config/delta/`, `config/bat/` | `~/.config/{delta,bat}/` | Catppuccin Mocha syntax & diff themes |
| `ssh/config` | `~/.ssh/config` | GitHub over port `443` (`ssh.github.com`) |
| `vim/.vimrc` | `~/.vimrc` | Fast zero-plugin Vim config |
| `vscode/settings.json` | `~/Library/Application Support/Code/User/settings.json` | Clean VS Code defaults |
| `hammerspoon/init.lua` | `~/.hammerspoon/init.lua` | Battery-friendly multi-monitor Focus Follows Mouse |
| `scripts/macos-defaults.sh` | Manual script | Replays your macOS Dock, Hot Corners, Finder, Keyboard, Trackpad & Screenshot settings |
| `scripts/mac-cleanup.sh` | `~/.local/bin/mac-cleanup.sh` | Safe dry-run-by-default developer cache cleaner |

---

## Why Each File Exists (Plain-English Guide)

- **`Brewfile` (Your Software Shopping List):** Lists every essential CLI tool and desktop app so one command (`brew bundle`) reinstalls your machine cleanly, and `mac-update` keeps them all updated together. Extra tools (`orbstack`, `stats`, `dotnet@10`, `gcc`, `ffmpeg`, `yt-dlp`) stay commented out so you start with zero bloat and only install what you need later.
- **`install.sh` (The Wiring Script):** Creates symlinks from `~/dotfiles` into your home directory (so editing a config anywhere stays tracked in Git). Supports `--force` to back up old files first, and **copies** `ssh/config` with strict `600` permissions (OpenSSH ignores symlinks with loose permissions).
- **`zsh/.zprofile` vs `zsh/.zshrc` (Two Shell Startup Files):**
  - `.zprofile` runs once when a login shell starts — its only job is putting Apple Silicon Homebrew (`/opt/homebrew/bin`) onto `PATH`.
  - `.zshrc` runs every time you open a terminal tab — it sets up your history, 24h-cached Tab autocomplete, `Starship` prompt, smart directory jumping (`zoxide`), fuzzy search (`fzf` + `fd`), nicer `ls`/`cat` (`eza`/`bat`), `awake` (keeps Mac awake without an extra app), and `mac-update`.
- **`git/.gitconfig` & `git/.gitignore_global`:** Stores your Git author identity, modern defaults (`pull.rebase = true`, `push.autoSetupRemote = true`, `rerere`, `zdiff3` 3-way conflict view, `fsmonitor` fast status), `delta` colorized diffs, `gh` HTTPS auth integration, and global macOS junk ignores (`.DS_Store`, `*.swp`) so you never accidentally commit them.
- **`config/starship.toml`:** Configures the fast prompt bar at the top of each terminal line — showing just your folder, Git branch/status, active language version (Python/Node/Go/C), and command duration without cluttering a 13" screen.
- **`config/delta/catppuccin.gitconfig` & `config/bat/themes/Catppuccin Mocha.tmTheme`:** Matching **Catppuccin Mocha** color palettes used by `delta` (for readable `git diff`) and `bat` (for syntax-highlighted file previews and `man` pages).
- **`config/ghostty/config`:** Tells Ghostty to use JetBrainsMono Nerd Font, Catppuccin Mocha colors, `Option` as `Alt` (for terminal shortcuts), and copy-on-select.
- **`ssh/config`:** Routes `git@github.com` over **port 443 (`ssh.github.com`)** instead of port 22 — handy on restrictive Wi-Fi networks that block SSH port 22. Contains **zero secret keys** (you generate a fresh `id_ed25519` key after reset).
- **`vim/.vimrc`:** Makes terminal `vim` cozy and fast for quick config/commit edits (line numbers, system clipboard, mouse support, smart search, persistent undo, 4-space indent) with **zero plugins** so it launches instantly.
- **`vscode/settings.json`:** Restores your VS Code theme (`Solarized Light`), Nerd Font, and C++ compiler defaults without dragging along settings for uninstalled extensions.
- **`hammerspoon/init.lua`:** Custom Focus Follows Mouse script: when you plug into an external monitor and move the pointer across screens, focus follows automatically without clicking — and stays idle on 1 screen to save M1 battery.
- **`scripts/macos-defaults.sh`:** Replays your exact macOS preferences (Dark Mode, fast key repeat, Tap to Click, Three-Finger Drag, auto-hide Dock, Finder path/status bars + hidden files, `~/Pictures/Screenshots`, and `⌃ Control`-guarded Hot Corners). Run with `--dry-run` first to preview every line.
- **`scripts/mac-cleanup.sh`:** Safe, dry-run-by-default cache cleaner for macOS (`~/.local/bin/mac-cleanup.sh`) to run quarterly so "System Data" never balloons again.

---

## Fresh Mac Setup (~15 Minutes)

### 1. Xcode Command Line Tools & Homebrew
```bash
xcode-select --install
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv zsh)"
```

### 2. Clone Dotfiles, Install Essential Apps & Tools, Apply Configs
```bash
git clone https://github.com/EftikharAzim/dotfiles.git ~/dotfiles
brew bundle --file=~/dotfiles/Brewfile
~/dotfiles/install.sh --force
```
Open **Ghostty** so everything loads with the new Nerd Font, prompt, and shell config.

### 3. Apply Your macOS System Preferences
Preview first, then apply:
```bash
~/dotfiles/scripts/macos-defaults.sh --dry-run
~/dotfiles/scripts/macos-defaults.sh
```
*(Log out and back in once afterward so keyboard repeat and Three-Finger Drag apply everywhere.)*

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

### 5. Install Python via `uv`
```bash
uv python install 3.15 --default
```

### 6. Restore Agent Skills & Shared Memory (When Needed)
```bash
git clone --recurse-submodules git@github.com:EftikharAzim/agent-skills.git ~/.agents
```
*(If using Claude Code or Codex later, also clone `claude-config` / `codex-config` and run `~/.agents/scripts/install-shared-sync.sh`.)*

### 7. Recommended macOS Tweaks
- **Persistent Touch ID for `sudo` (survives macOS updates):**
  ```bash
  sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local >/dev/null
  ```
- **System Settings checklist:**
  - **Privacy & Security → Accessibility:** enable **Hammerspoon** (for Focus Follows Mouse)
  - **Privacy & Security → FileVault** & **Network → Firewall:** ON
  - **Battery → Battery Health:** **Optimized Battery Charging** ON
  - **General → Software Update:** Automatic Updates ON
  - **Apple Account → iCloud:** Passwords, iCloud Drive, Photos, and Find My Mac ON

---

## Ongoing Maintenance

- **Update everything (Homebrew formulae, `--greedy` casks, and `uv` Python):**
  ```bash
  mac-update
  ```
- **Quarterly cache cleanup (dry run first):**
  ```bash
  ~/.local/bin/mac-cleanup.sh
  ~/.local/bin/mac-cleanup.sh --apply
  ```
