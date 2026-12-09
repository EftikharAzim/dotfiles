# Dotfiles (MacBook Air M1 — Clean & Lean)

Minimal, modern macOS developer setup tuned for an **8 GB MacBook Air M1**: no Oh My Zsh, no overlapping version managers, no background bloat, and 1-command updates across Homebrew formulae, casks, and `uv` Python.

## Included

| Path | Target | Purpose |
| :--- | :--- | :--- |
| `Brewfile` | Homebrew | Core CLI, Node 26 LTS, Go 1.27, `uv`, essential apps (+ commented optionals) |
| `zsh/.zprofile`, `zsh/.zshrc` | `~/.zprofile`, `~/.zshrc` | Fast cached `compinit`, Starship, `fzf`+`fd`+`bat`+`eza`, `zoxide`, `awake`, `mac-update` |
| `git/.gitconfig`, `git/.gitignore_global` | `~/.gitconfig`, `~/.gitignore_global` | Git + `delta` (Catppuccin Mocha), `zdiff3`, `fsmonitor`, `gh` auth helper |
| `config/starship.toml` | `~/.config/starship.toml` | Clean Catppuccin Mocha prompt |
| `config/ghostty/config` | `~/.config/ghostty/config` | Native GPU terminal config |
| `config/delta/`, `config/bat/` | `~/.config/{delta,bat}/` | Catppuccin Mocha syntax & diff themes |
| `ssh/config` | `~/.ssh/config` | GitHub over port `443` (`ssh.github.com`) |
| `vim/.vimrc` | `~/.vimrc` | Fast zero-plugin Vim config |
| `vscode/settings.json` | `~/Library/Application Support/Code/User/settings.json` | Clean VS Code defaults |
| `hammerspoon/init.lua` | `~/.hammerspoon/init.lua` | Battery-friendly multi-monitor Focus Follows Mouse |
| `scripts/mac-cleanup.sh` | `~/.local/bin/mac-cleanup.sh` | Safe dry-run-by-default developer cache cleaner |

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

### 3. Generate a Fresh SSH Key & Authenticate GitHub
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

### 4. Install Python via `uv`
```bash
uv python install 3.15 --default
```

### 5. Restore Agent Skills & Shared Memory (When Needed)
```bash
git clone --recurse-submodules git@github.com:EftikharAzim/agent-skills.git ~/.agents
```
*(If using Claude Code or Codex later, also clone `claude-config` / `codex-config` and run `~/.agents/scripts/install-shared-sync.sh`.)*

### 6. Recommended macOS Tweaks
- **Persistent Touch ID for `sudo` (survives macOS updates):**
  ```bash
  sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local >/dev/null
  ```
- **Automatic updates:** Enable macOS automatic security & OS updates in **System Settings → General → Software Update**.
- **Sleep override without extra apps:** Run `awake` (`caffeinate -dimsu`) in a terminal tab whenever needed.

---

## Ongoing Maintenance

- **Update everything (Homebrew formulae, casks, and `uv` Python):**
  ```bash
  mac-update
  ```
- **Quarterly cache cleanup (dry run first):**
  ```bash
  ~/.local/bin/mac-cleanup.sh
  ~/.local/bin/mac-cleanup.sh --apply
  ```
