#!/usr/bin/env bash
#
# Idempotent macOS dotfiles wizard & update-proof health checker
# Repository: EftikharAzim/dotfiles
#
# Usage:
#   ./install.sh                # Interactive setup wizard on TTY (links only on non-TTY)
#   ./install.sh --all          # Fresh Mac: Brewfile + force links + macOS settings + Python
#   ./install.sh --all --yes    # Non-interactive fresh Mac setup
#   ./install.sh --links-only   # Symlinks, SSH config, g++-brew & bat cache only
#   ./install.sh --doctor       # Read-only post-update & setup health check
#   ./install.sh --help
#

set -Eeuo pipefail

# ------------------------------------------------------------
# Configuration & Dynamic OS Detection
# ------------------------------------------------------------

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.local/state/dotfiles/backups/$(date +%Y%m%d_%H%M%S)_$$"

MACOS_VER="$(sw_vers -productVersion 2>/dev/null || echo unknown)"
MACOS_ARCH="$(uname -m 2>/dev/null || echo unknown)"

DO_LINKS=true
LINK_SSH=true
FORCE=false
DO_BREW=false
DO_BREW_EXTRAS=false
DO_MACOS=false
MACOS_DRY_RUN=false
DO_PYTHON=false
DO_SSH_GITHUB=false
DO_AGENTS=false
DO_MONITOR_WATCHER=false
DO_DOCTOR=false
AUTO_YES=false
FORCE_INTERACTIVE=false
LINKS_ONLY=false
EXPLICIT_FORCE=false
EXPLICIT_LINKS=false

# ------------------------------------------------------------
# Colors
# ------------------------------------------------------------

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

info() {
  printf "${BLUE}INFO${RESET}  %s\n" "$1"
}

success() {
  printf "${GREEN}OK${RESET}    %s\n" "$1"
}

warning() {
  printf "${YELLOW}WARN${RESET}  %s\n" "$1"
}

skip_msg() {
  printf "${YELLOW}SKIP${RESET}  %s\n" "$1"
}

error() {
  printf "${RED}ERROR${RESET} %s\n" "$1" >&2
}

# ------------------------------------------------------------
# Usage & Arguments
# ------------------------------------------------------------

usage() {
  cat <<'EOF'
Usage: install.sh [options]

Without flags on an interactive terminal, opens the full setup wizard to choose
dotfiles links, Homebrew core/optional packages, macOS settings, Python (uv),
SSH/GitHub auth, agent skills, or run the read-only --doctor check.

Options:
      --force           Back up and replace conflicting dotfiles
      --brew            Install/update core packages & apps from Brewfile
      --brew-extras     Pick and install optional Homebrew tools from Brewfile
      --macos           Configure macOS settings via scripts/macos-defaults.sh
      --macos-dry-run   Preview macOS settings without altering files or defaults
      --python          Install/upgrade latest stable Python via uv
      --ssh-github      Configure SSH key, Keychain, gh CLI auth & SSH remote
      --agents          Clone/update EftikharAzim/agent-skills into ~/.agents
      --monitor-watcher Build & enable monitor-watcher LaunchAgent (display & mouse lifecycle)
      --all             Enable --brew, --force links, --macos, --python & --monitor-watcher
      --links-only      Link dotfiles, SSH config, g++-brew & bat cache only
      --doctor          Run read-only post-update / setup health check and exit
  -i, --interactive     Force the top-level interactive setup wizard
  -y, --yes             Skip interactive prompts (apply defaults automatically)
  -h, --help            Display this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force)
      FORCE=true
      EXPLICIT_FORCE=true
      ;;
    --brew)
      DO_BREW=true
      ;;
    --brew-extras)
      DO_BREW_EXTRAS=true
      ;;
    --macos)
      DO_MACOS=true
      ;;
    --macos-dry-run)
      MACOS_DRY_RUN=true
      ;;
    --python)
      DO_PYTHON=true
      ;;
    --ssh-github)
      DO_SSH_GITHUB=true
      ;;
    --agents)
      DO_AGENTS=true
      ;;
    --monitor-watcher)
      DO_MONITOR_WATCHER=true
      ;;
    --all)
      DO_LINKS=true
      FORCE=true
      DO_BREW=true
      DO_MACOS=true
      DO_PYTHON=true
      DO_MONITOR_WATCHER=true
      EXPLICIT_FORCE=true
      EXPLICIT_LINKS=true
      ;;
    --links-only)
      DO_LINKS=true
      LINKS_ONLY=true
      EXPLICIT_LINKS=true
      ;;
    --doctor)
      DO_DOCTOR=true
      ;;
    --interactive|-i)
      FORCE_INTERACTIVE=true
      ;;
    --yes|-y)
      AUTO_YES=true
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      error "Unknown option: $1"
      exit 2
      ;;
  esac
  shift
done

# Running --macos-dry-run alone should preview macOS settings without altering dotfiles.
if [[ "$MACOS_DRY_RUN" == true && "$EXPLICIT_LINKS" == false && "$EXPLICIT_FORCE" == false ]]; then
  DO_LINKS=false
fi

# ------------------------------------------------------------
# File mappings (Bash 3.2 parallel arrays for per-file selection)
# ------------------------------------------------------------

LINKS=(
  "zsh/.zshenv|$HOME/.zshenv"
  "zsh/.zprofile|$HOME/.zprofile"
  "zsh/.zshrc|$HOME/.zshrc"
  "git/.gitconfig|$HOME/.gitconfig"
  "git/.gitignore_global|$HOME/.gitignore_global"
  "config/starship.toml|$HOME/.config/starship.toml"
  "config/delta/catppuccin.gitconfig|$HOME/.config/delta/catppuccin.gitconfig"
  "config/bat/themes/Catppuccin Mocha.tmTheme|$HOME/.config/bat/themes/Catppuccin Mocha.tmTheme"
  "config/ghostty/config|$HOME/.config/ghostty/config"
  "config/linearmouse/linearmouse.json|$HOME/.config/linearmouse/linearmouse.json"
  "vim/.vimrc|$HOME/.vimrc"
  "vim/colors/catppuccin.vim|$HOME/.config/vim/colors/catppuccin.vim"
  "config/clangd/config.yaml|$HOME/Library/Preferences/clangd/config.yaml"
  "hammerspoon/init.lua|$HOME/.hammerspoon/init.lua"
  "vscode/settings.json|$HOME/Library/Application Support/Code/User/settings.json"
  "scripts/mac-cleanup.sh|$HOME/.local/bin/mac-cleanup.sh"
)

LINK_SELECTED=()
for ((i = 0; i < ${#LINKS[@]}; i++)); do
  LINK_SELECTED[$i]=1
done

# ------------------------------------------------------------
# Interactive Sub-Menus & Setup Wizard
# ------------------------------------------------------------

toggle_bool() {
  if [[ "$1" == true ]]; then
    echo "false"
  else
    echo "true"
  fi
}

format_mark() {
  if [[ "$1" == true ]]; then
    printf '%b' "${GREEN}[x]${RESET}"
  else
    printf '%b' "${DIM}[ ]${RESET}"
  fi
}

select_links_interactive() {
  local input tokens_str tok i idx src dst mark total ssh_idx
  total="${#LINKS[@]}"
  ssh_idx=$((total + 1))

  while true; do
    echo
    printf '%s------------------------------------------------------------%s\n' "$BLUE" "$RESET"
    printf '%s  Customize Dotfiles Links%s\n' "$BOLD" "$RESET"
    printf '%s------------------------------------------------------------%s\n' "$BLUE" "$RESET"
    for ((i = 0; i < total; i++)); do
      IFS='|' read -r src dst <<< "${LINKS[$i]}"
      if [[ "${LINK_SELECTED[$i]}" -eq 1 ]]; then
        mark="${GREEN}[x]${RESET}"
      else
        mark="${DIM}[ ]${RESET}"
      fi
      printf '  %2d. %b %s\n' "$((i + 1))" "$mark" "$src"
    done
    printf '  %2d. %s ssh/config (copied with chmod 600)\n' "$ssh_idx" "$(format_mark "$LINK_SSH")"
    echo
    printf '%sActions:%s toggle numbers, [a]ll, [n]one, or %sEnter%s / [q] back to wizard\n' \
      "$BOLD" "$RESET" "$BOLD" "$RESET"
    printf '> '
    if ! read -r input; then
      return 0
    fi

    input="${input#"${input%%[![:space:]]*}"}"
    input="${input%"${input##*[![:space:]]}"}"

    case "$input" in
      ""|q|Q|back|b|B)
        return 0
        ;;
      a|A|all|ALL)
        for ((i = 0; i < total; i++)); do
          LINK_SELECTED[$i]=1
        done
        LINK_SSH=true
        ;;
      n|N|none|NONE)
        for ((i = 0; i < total; i++)); do
          LINK_SELECTED[$i]=0
        done
        LINK_SSH=false
        ;;
      *)
        tokens_str="${input//,/ }"
        for tok in $tokens_str; do
          if [[ "$tok" =~ ^[0-9]+$ ]] && [[ "$tok" -ge 1 && "$tok" -le "$total" ]]; then
            idx=$((tok - 1))
            if [[ "${LINK_SELECTED[$idx]}" -eq 1 ]]; then
              LINK_SELECTED[$idx]=0
            else
              LINK_SELECTED[$idx]=1
            fi
          elif [[ "$tok" == "$ssh_idx" ]]; then
            LINK_SSH="$(toggle_bool "$LINK_SSH")"
          else
            warning "Ignoring unknown link number: $tok"
          fi
        done
        ;;
    esac
  done
}

print_install_menu() {
  echo
  printf '%s============================================================%s\n' "$BLUE" "$RESET"
  printf '%s  Dotfiles Interactive Wizard  (macOS %s %s)%s\n' "$BOLD" "$MACOS_VER" "$MACOS_ARCH" "$RESET"
  printf '%s============================================================%s\n' "$BLUE" "$RESET"
  printf '  1. %s Link dotfiles, SSH config, g++-brew symlink & bat cache\n' "$(format_mark "$DO_LINKS")"
  printf '  2. %s Back up & replace conflicting files (--force)\n' "$(format_mark "$FORCE")"
  printf '  3. %s Install/update core Homebrew packages & apps (Brewfile)\n' "$(format_mark "$DO_BREW")"
  printf '  4. %s Pick optional Homebrew tools (go, lazygit, btop, orbstack, ...)\n' "$(format_mark "$DO_BREW_EXTRAS")"
  printf '  5. %s Configure macOS settings (13-group checklist + [p]review)\n' "$(format_mark "$DO_MACOS")"
  printf '  6. %s Install/upgrade latest stable Python via uv\n' "$(format_mark "$DO_PYTHON")"
  printf '  7. %s Setup SSH key (~/.ssh/id_ed25519) & GitHub CLI auth (gh)\n' "$(format_mark "$DO_SSH_GITHUB")"
  printf '  8. %s Clone/update agent-skills (~/.agents)\n' "$(format_mark "$DO_AGENTS")"
  printf '  9. %s Install monitor-watcher LaunchAgent (BetterDisplay/Hammerspoon on monitor, LinearMouse on mouse)\n' "$(format_mark "$DO_MONITOR_WATCHER")"
  echo
  printf '%sActions:%s toggle 1-9, [a]ll, [n]one, [c]ustomize links, [d]octor, [q]uit, or %sEnter%s to run\n' \
    "$BOLD" "$RESET" "$BOLD" "$RESET"
}

select_install_steps() {
  local input tokens_str tok

  # In interactive mode, offer macOS configuration by default unless dry-run was requested.
  if [[ "$MACOS_DRY_RUN" == false ]]; then
    DO_MACOS=true
  fi

  while true; do
    print_install_menu
    printf '> '
    if ! read -r input; then
      echo
      echo "Cancelled. No changes made."
      exit 0
    fi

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
        DO_LINKS=true
        FORCE=true
        DO_BREW=true
        DO_BREW_EXTRAS=true
        DO_MACOS=true
        DO_PYTHON=true
        DO_SSH_GITHUB=true
        DO_AGENTS=true
        DO_MONITOR_WATCHER=true
        ;;
      n|N|none|NONE)
        DO_LINKS=false
        FORCE=false
        DO_BREW=false
        DO_BREW_EXTRAS=false
        DO_MACOS=false
        DO_PYTHON=false
        DO_SSH_GITHUB=false
        DO_AGENTS=false
        DO_MONITOR_WATCHER=false
        ;;
      c|C|customize)
        select_links_interactive
        ;;
      d|D|doctor)
        run_doctor
        ;;
      *)
        tokens_str="${input//,/ }"
        for tok in $tokens_str; do
          case "$tok" in
            1) DO_LINKS="$(toggle_bool "$DO_LINKS")" ;;
            2) FORCE="$(toggle_bool "$FORCE")" ;;
            3) DO_BREW="$(toggle_bool "$DO_BREW")" ;;
            4) DO_BREW_EXTRAS="$(toggle_bool "$DO_BREW_EXTRAS")" ;;
            5) DO_MACOS="$(toggle_bool "$DO_MACOS")" ;;
            6) DO_PYTHON="$(toggle_bool "$DO_PYTHON")" ;;
            7) DO_SSH_GITHUB="$(toggle_bool "$DO_SSH_GITHUB")" ;;
            8) DO_AGENTS="$(toggle_bool "$DO_AGENTS")" ;;
            9) DO_MONITOR_WATCHER="$(toggle_bool "$DO_MONITOR_WATCHER")" ;;
            *)
              warning "Ignoring unknown option: $tok"
              ;;
          esac
        done
        ;;
    esac
  done
}

# ------------------------------------------------------------
# Homebrew & Optional Tools Picker
# ------------------------------------------------------------

ensure_brew_in_path() {
  if ! command -v brew >/dev/null 2>&1 && [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
}

run_brew_bundle() {
  if ! command -v brew >/dev/null 2>&1; then
    error "Homebrew is not installed. Install Homebrew first, then re-run with --brew."
    return 1
  fi

  info "Installing/updating core packages from Brewfile..."
  brew bundle --file="$DOTFILES_DIR/Brewfile"
  success "Brewfile bundle complete"
}

OPT_KIND=()
OPT_NAME=()
OPT_DESC=()
OPT_SELECTED=()

parse_brewfile_optionals() {
  local brewfile="$DOTFILES_DIR/Brewfile"
  local in_optional=false
  local line kind name desc
  local re='^#[[:space:]]*(brew|cask)[[:space:]]+"([^"]+)"(.*)$'

  OPT_KIND=()
  OPT_NAME=()
  OPT_DESC=()
  OPT_SELECTED=()

  [[ -f "$brewfile" ]] || return 0

  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == "# --- Optional"* ]]; then
      in_optional=true
      continue
    fi
    [[ "$in_optional" == true ]] || continue

    if [[ "$line" =~ $re ]]; then
      kind="${BASH_REMATCH[1]}"
      name="${BASH_REMATCH[2]}"
      desc="${BASH_REMATCH[3]}"
      if [[ "$desc" == *"#"* ]]; then
        desc="${desc#*#}"
        desc="${desc#"${desc%%[![:space:]]*}"}"
        desc="${desc%"${desc##*[![:space:]]}"}"
      else
        desc=""
      fi
      OPT_KIND[${#OPT_KIND[@]}]="$kind"
      OPT_NAME[${#OPT_NAME[@]}]="$name"
      OPT_DESC[${#OPT_DESC[@]}]="$desc"
      OPT_SELECTED[${#OPT_SELECTED[@]}]=0
    fi
  done < "$brewfile"
}

select_and_install_brew_extras() {
  parse_brewfile_optionals
  if (( ${#OPT_NAME[@]} == 0 )); then
    skip_msg "No optional Brewfile entries found"
    return 0
  fi

  if [[ "$AUTO_YES" == true ]]; then
    skip_msg "Optional Brewfile picker requires interactive selection; skipping under --yes"
    return 0
  fi

  local input tokens_str tok i idx mark desc_text
  while true; do
    echo
    printf '%s------------------------------------------------------------%s\n' "$BLUE" "$RESET"
    printf '%s  Optional Homebrew Tools (from Brewfile)%s\n' "$BOLD" "$RESET"
    printf '%s------------------------------------------------------------%s\n' "$BLUE" "$RESET"
    for ((i = 0; i < ${#OPT_NAME[@]}; i++)); do
      if [[ "${OPT_SELECTED[$i]}" -eq 1 ]]; then
        mark="${GREEN}[x]${RESET}"
      else
        mark="${DIM}[ ]${RESET}"
      fi
      desc_text=""
      [[ -n "${OPT_DESC[$i]}" ]] && desc_text=" - ${OPT_DESC[$i]}"
      printf '  %2d. %b [%s] %s%s\n' "$((i + 1))" "$mark" "${OPT_KIND[$i]}" "${OPT_NAME[$i]}" "$desc_text"
    done
    echo
    printf '%sActions:%s toggle numbers, [a]ll, [n]one, [q]uit/skip, or %sEnter%s to install selected\n' \
      "$BOLD" "$RESET" "$BOLD" "$RESET"
    printf '> '
    if ! read -r input; then
      echo
      skip_msg "Skipped optional Homebrew tools"
      return 0
    fi

    input="${input#"${input%%[![:space:]]*}"}"
    input="${input%"${input##*[![:space:]]}"}"

    case "$input" in
      "")
        break
        ;;
      q|Q|quit|QUIT|s|S|skip)
        skip_msg "Skipped optional Homebrew tools"
        return 0
        ;;
      a|A|all|ALL)
        for ((i = 0; i < ${#OPT_NAME[@]}; i++)); do
          OPT_SELECTED[$i]=1
        done
        ;;
      n|N|none|NONE)
        for ((i = 0; i < ${#OPT_NAME[@]}; i++)); do
          OPT_SELECTED[$i]=0
        done
        ;;
      *)
        tokens_str="${input//,/ }"
        for tok in $tokens_str; do
          if [[ "$tok" =~ ^[0-9]+$ ]] && [[ "$tok" -ge 1 && "$tok" -le "${#OPT_NAME[@]}" ]]; then
            idx=$((tok - 1))
            if [[ "${OPT_SELECTED[$idx]}" -eq 1 ]]; then
              OPT_SELECTED[$idx]=0
            else
              OPT_SELECTED[$idx]=1
            fi
          else
            warning "Ignoring unknown optional item: $tok"
          fi
        done
        ;;
    esac
  done

  local formulae=()
  local casks=()
  for ((i = 0; i < ${#OPT_NAME[@]}; i++)); do
    [[ "${OPT_SELECTED[$i]}" -eq 1 ]] || continue
    if [[ "${OPT_KIND[$i]}" == "cask" ]]; then
      casks[${#casks[@]}]="${OPT_NAME[$i]}"
    else
      formulae[${#formulae[@]}]="${OPT_NAME[$i]}"
    fi
  done

  if (( ${#formulae[@]} == 0 && ${#casks[@]} == 0 )); then
    skip_msg "No optional Homebrew tools selected"
    return 0
  fi

  if ! command -v brew >/dev/null 2>&1; then
    error "Homebrew is not installed. Install Homebrew first, then re-run."
    return 1
  fi

  if (( ${#formulae[@]} > 0 )); then
    info "Installing optional Homebrew formulae: ${formulae[*]}"
    brew install "${formulae[@]}"
  fi
  if (( ${#casks[@]} > 0 )); then
    info "Installing optional Homebrew casks: ${casks[*]}"
    brew install --cask "${casks[@]}"
  fi
  success "Optional Homebrew tools installed"
}

# ------------------------------------------------------------
# Validate, Backup, Symlinks, SSH & Compilers
# ------------------------------------------------------------

validate_sources() {
  info "Validating dotfiles..."

  local i src dst
  for ((i = 0; i < ${#LINKS[@]}; i++)); do
    [[ "${LINK_SELECTED[$i]}" -eq 1 ]] || continue
    IFS='|' read -r src dst <<< "${LINKS[$i]}"
    if [[ ! -f "$DOTFILES_DIR/$src" ]]; then
      error "Missing source file: $src"
      return 1
    fi
  done

  if [[ "$LINK_SSH" == true && ! -f "$DOTFILES_DIR/ssh/config" ]]; then
    error "Missing source file: ssh/config"
    return 1
  fi

  success "All selected source files found."
}

backup_file() {
  local dst="$1"
  local backup_path

  mkdir -p "$BACKUP_DIR"
  backup_path="$BACKUP_DIR/${dst#"$HOME"/}"
  mkdir -p "$(dirname "$backup_path")"
  mv "$dst" "$backup_path"
  success "Backed up: $dst"
}

link_file() {
  local relative_src="$1"
  local dst="$2"
  local src="$DOTFILES_DIR/$relative_src"

  mkdir -p "$(dirname "$dst")"

  if [[ -L "$dst" ]] && [[ "$(readlink "$dst")" == "$src" ]]; then
    success "Already linked: $dst"
    return 0
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ "$FORCE" == true ]]; then
      backup_file "$dst"
    else
      skip_msg "$dst already exists; use --force to replace"
      return 0
    fi
  fi

  ln -s "$src" "$dst"
  success "Linked: $dst"
}

install_ssh_config() {
  local src="$DOTFILES_DIR/ssh/config"
  local dst="$HOME/.ssh/config"

  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"

  if [[ -f "$dst" && ! -L "$dst" ]] && cmp -s "$src" "$dst"; then
    chmod 600 "$dst"
    success "SSH config already up to date"
    return 0
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ "$FORCE" != true ]]; then
      skip_msg "SSH config already exists; use --force to replace"
      return 0
    fi
    backup_file "$dst"
  fi

  cp "$src" "$dst"
  chmod 600 "$dst"
  success "Installed SSH config"
}

find_latest_brew_gpp() {
  local cand
  local gpp_candidates=()
  local re='^/opt/homebrew/bin/g\+\+-[0-9]+$'

  for cand in /opt/homebrew/bin/g++-[0-9]*; do
    if [[ -x "$cand" && "$cand" =~ $re ]]; then
      gpp_candidates[${#gpp_candidates[@]}]="$cand"
    fi
  done

  if (( ${#gpp_candidates[@]} > 0 )); then
    printf '%s\n' "${gpp_candidates[@]}" | awk -F- '{print $NF, $0}' | sort -n | tail -n 1 | awk '{print $2}'
  fi
}

sync_gpp_symlink() {
  local latest_gpp
  latest_gpp="$(find_latest_brew_gpp || true)"

  if [[ -n "$latest_gpp" ]]; then
    mkdir -p "$HOME/.local/bin"
    ln -sfn "$latest_gpp" "$HOME/.local/bin/g++-brew"
    success "Linked ~/.local/bin/g++-brew -> $latest_gpp"
  else
    skip_msg "Homebrew g++ not found; install gcc via Brewfile then re-run"
  fi
}

ensure_xdg_dirs() {
  mkdir -p \
    "$HOME/.local/state/zsh" \
    "$HOME/.local/state/python" \
    "$HOME/.local/state/node" \
    "$HOME/.local/state/sqlite" \
    "$HOME/.local/state/vim/undo" \
    "$HOME/.local/share/vim/pack/plugins/start" \
    "$HOME/.cache/zsh"
}

sync_vim_plugins() {
  local pack_dir="$HOME/.local/share/vim/pack/plugins/start"
  mkdir -p "$pack_dir"

  if ! command -v git >/dev/null 2>&1; then
    skip_msg "git not installed yet; skipping Vim package install"
    return 0
  fi

  local entries=(
    "lsp|https://github.com/yegappan/lsp.git"
    "fzf.vim|https://github.com/junegunn/fzf.vim.git"
    "vim-gitgutter|https://github.com/airblade/vim-gitgutter.git"
    "vim-fugitive|https://github.com/tpope/vim-fugitive.git"
    "vim-surround|https://github.com/tpope/vim-surround.git"
    "lexima.vim|https://github.com/cohama/lexima.vim.git"
  )

  local entry name url cloned=0 existing=0
  for entry in "${entries[@]}"; do
    IFS='|' read -r name url <<< "$entry"
    if [[ -d "$pack_dir/$name" ]]; then
      existing=$((existing + 1))
    else
      info "Installing Vim package: $name"
      if git clone --depth 1 --quiet "$url" "$pack_dir/$name"; then
        cloned=$((cloned + 1))
      else
        warning "Could not clone Vim package: $name"
      fi
    fi
  done

  if command -v vim >/dev/null 2>&1; then
    vim --not-a-term -c 'silent! helptags ALL | qa!' >/dev/null 2>&1 || true
  fi
  success "Vim 9 packages ready ($existing present, $cloned installed)"
}

build_bat_cache() {
  if command -v bat >/dev/null 2>&1; then
    if bat cache --build >/dev/null 2>&1; then
      success "Built bat theme cache"
    else
      warning "Could not build bat theme cache"
    fi
  else
    skip_msg "bat not installed yet; run 'bat cache --build' after brew bundle"
  fi
}

# ------------------------------------------------------------
# Developer Toolchain & Identity Setup Steps
# ------------------------------------------------------------

setup_uv_python() {
  if ! command -v uv >/dev/null 2>&1; then
    warning "uv not installed yet; run --brew first then re-run --python"
    return 0
  fi

  if [[ "$AUTO_YES" == true ]]; then
    info "Installing/upgrading latest stable Python via uv..."
    uv python install --default --upgrade
    success "uv Python setup complete"
    return 0
  fi

  local ver
  echo
  printf 'Python version to install via uv [Enter for latest stable, e.g. 3.15, or s to skip]: '
  if ! read -r ver; then
    echo
    skip_msg "Skipped uv Python setup"
    return 0
  fi

  ver="${ver#"${ver%%[![:space:]]*}"}"
  ver="${ver%"${ver##*[![:space:]]}"}"

  case "$ver" in
    s|S|skip|SKIP)
      skip_msg "Skipped uv Python setup"
      ;;
    "")
      info "Installing/upgrading latest stable Python via uv..."
      uv python install --default --upgrade
      success "uv Python setup complete"
      ;;
    *)
      info "Installing/upgrading Python $ver via uv..."
      uv python install "$ver" --default --upgrade
      success "uv Python $ver setup complete"
      ;;
  esac
}

setup_ssh_github() {
  local key_path="$HOME/.ssh/id_ed25519"
  local default_email="eftikharazim.107308@gmail.com"
  local email=""

  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"

  if [[ -f "$key_path" ]]; then
    success "SSH key already exists: $key_path"
  else
    if [[ "$AUTO_YES" == true ]]; then
      email="$default_email"
    else
      echo
      printf 'Email for new id_ed25519 SSH key [%s]: ' "$default_email"
      read -r email || email=""
      email="${email#"${email%%[![:space:]]*}"}"
      email="${email%"${email##*[![:space:]]}"}"
      [[ -z "$email" ]] && email="$default_email"
    fi
    ssh-keygen -t ed25519 -C "$email" -f "$key_path"
    success "Generated SSH key: $key_path"
  fi

  eval "$(ssh-agent -s)" >/dev/null
  ssh-add --apple-use-keychain "$key_path"
  success "Loaded SSH key into ssh-agent / Apple Keychain"

  if command -v gh >/dev/null 2>&1; then
    if gh auth status >/dev/null 2>&1; then
      success "GitHub CLI already authenticated"
    else
      info "Launching GitHub CLI authentication..."
      gh auth login
    fi
  else
    skip_msg "gh CLI not installed; run 'brew bundle' then 'gh auth login'"
  fi

  local origin_url=""
  origin_url="$(git -C "$DOTFILES_DIR" remote get-url origin 2>/dev/null || true)"
  if [[ "$origin_url" == https://github.com/EftikharAzim/dotfiles* ]]; then
    if [[ "$AUTO_YES" == true ]]; then
      git -C "$DOTFILES_DIR" remote set-url origin "git@github.com:EftikharAzim/dotfiles.git"
      success "Switched ~/dotfiles remote origin to SSH"
    else
      local switch_reply=""
      printf 'Switch ~/dotfiles origin from HTTPS to SSH (git@github.com:EftikharAzim/dotfiles.git)? [Y/n] '
      read -r switch_reply || switch_reply=""
      case "$switch_reply" in
        [Nn]*)
          skip_msg "Kept existing dotfiles origin: $origin_url"
          ;;
        *)
          git -C "$DOTFILES_DIR" remote set-url origin "git@github.com:EftikharAzim/dotfiles.git"
          success "Switched ~/dotfiles remote origin to SSH"
          ;;
      esac
    fi
  fi
}

setup_agent_skills() {
  local agents_dir="$HOME/.agents"
  if [[ -d "$agents_dir/.git" ]]; then
    info "Updating ~/.agents repository and submodules..."
    git -C "$agents_dir" pull --ff-only
    git -C "$agents_dir" submodule update --init --recursive
    success "Updated ~/.agents"
  else
    info "Cloning EftikharAzim/agent-skills into ~/.agents..."
    git clone --recurse-submodules git@github.com:EftikharAzim/agent-skills.git "$agents_dir"
    success "Cloned ~/.agents"
  fi
}

setup_monitor_watcher() {
  local src="$DOTFILES_DIR/scripts/monitor-watcher.swift"
  local bin="$HOME/.local/bin/monitor-watcher"
  local state_dir="$HOME/.local/state/monitor-watcher"
  local log_file="$state_dir/monitor-watcher.log"
  local agents_dir="$HOME/Library/LaunchAgents"
  local plist="$agents_dir/com.eftikharazim.monitor-watcher.plist"
  local uid
  uid="$(id -u)"

  if [[ ! -f "$src" ]]; then
    error "Missing monitor-watcher source: $src"
    return 1
  fi

  if ! command -v swiftc >/dev/null 2>&1; then
    warning "swiftc not found; install Xcode Command Line Tools (xcode-select --install) then re-run --monitor-watcher"
    return 0
  fi

  mkdir -p "$HOME/.local/bin" "$state_dir" "$agents_dir"
  info "Compiling native monitor-watcher binary..."
  swiftc -O -framework AppKit -framework CoreGraphics -framework IOKit "$src" -o "$bin"
  chmod 755 "$bin"
  success "Compiled $bin"

  cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.eftikharazim.monitor-watcher</string>
  <key>ProgramArguments</key>
  <array>
    <string>$bin</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>ProcessType</key>
  <string>Background</string>
  <key>StandardOutPath</key>
  <string>$log_file</string>
  <key>StandardErrorPath</key>
  <string>$log_file</string>
</dict>
</plist>
EOF
  chmod 644 "$plist"

  if launchctl bootout "gui/$uid/com.eftikharazim.monitor-watcher" 2>/dev/null; then
    local retries=0
    while launchctl print "gui/$uid/com.eftikharazim.monitor-watcher" >/dev/null 2>&1 && [[ $retries -lt 25 ]]; do
      sleep 0.1
      retries=$((retries + 1))
    done
  fi
  launchctl bootstrap "gui/$uid" "$plist"
  success "Loaded LaunchAgent: com.eftikharazim.monitor-watcher"
  info "Tip: disable 'Start/Launch at login' inside BetterDisplay, Hammerspoon, and LinearMouse so only monitor-watcher controls them."
}

prompt_open_system_settings() {
  local reply=""
  echo
  printf 'Open manual System Settings panes (Accessibility, Developer Tools, Keyboard, FileVault)? [y/N] '
  if ! read -r reply; then
    echo
    return 0
  fi

  case "$reply" in
    [Yy]*)
      open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" >/dev/null 2>&1 || true
      open "x-apple.systempreferences:com.apple.preference.security?Privacy_DevTools" >/dev/null 2>&1 || true
      open "x-apple.systempreferences:com.apple.Keyboard-Settings.extension" >/dev/null 2>&1 || true
      open "x-apple.systempreferences:com.apple.preference.security?FDE" >/dev/null 2>&1 || true
      info "Opened System Settings panes."
      ;;
  esac
}

# ------------------------------------------------------------
# Post-Update / Setup Health Check (--doctor, strictly read-only)
# ------------------------------------------------------------

run_doctor() {
  local ok_count=0
  local warn_count=0

  doc_ok() {
    ok_count=$((ok_count + 1))
    success "$1"
  }

  doc_warn() {
    warn_count=$((warn_count + 1))
    warning "$1"
  }

  echo
  printf '%s============================================================%s\n' "$BLUE" "$RESET"
  printf '%s  Dotfiles & macOS Post-Update Health Check (--doctor)%s\n' "$BOLD" "$RESET"
  printf '%s============================================================%s\n' "$BLUE" "$RESET"

  ensure_brew_in_path

  # 1. macOS version & arch
  if [[ "$MACOS_VER" != "unknown" ]]; then
    doc_ok "macOS $MACOS_VER ($MACOS_ARCH)"
  else
    doc_warn "Could not detect macOS version via sw_vers"
  fi

  # 2. Xcode Command Line Tools
  local clt_path=""
  clt_path="$(xcode-select -p 2>/dev/null || true)"
  if [[ -n "$clt_path" && -d "$clt_path" ]]; then
    doc_ok "Xcode Command Line Tools: $clt_path"
  else
    doc_warn "Xcode Command Line Tools missing or broken (run: xcode-select --install)"
  fi

  # 3. Homebrew
  if command -v brew >/dev/null 2>&1; then
    local brew_ver=""
    brew_ver="$(brew --version 2>/dev/null | head -n 1 || echo installed)"
    doc_ok "Homebrew: $brew_ver"
  else
    doc_warn "Homebrew not found on PATH"
  fi

  # 4. Dotfile symlinks
  local entry src dst broken_links=0 linked_count=0
  for entry in "${LINKS[@]}"; do
    IFS='|' read -r src dst <<< "$entry"
    if [[ -L "$dst" && "$(readlink "$dst" 2>/dev/null || true)" == "$DOTFILES_DIR/$src" ]]; then
      linked_count=$((linked_count + 1))
    else
      broken_links=$((broken_links + 1))
      doc_warn "Not linked to dotfiles: $dst -> expected $DOTFILES_DIR/$src"
    fi
  done
  if [[ "$broken_links" -eq 0 ]]; then
    doc_ok "All $linked_count dotfile symlinks intact"
  fi

  # 5. SSH config & id_ed25519
  local ssh_cfg="$HOME/.ssh/config"
  if [[ -f "$ssh_cfg" && ! -L "$ssh_cfg" ]]; then
    local ssh_mode=""
    ssh_mode="$(stat -f '%Lp' "$ssh_cfg" 2>/dev/null || true)"
    if [[ "$ssh_mode" == "600" ]]; then
      doc_ok "~/.ssh/config is a regular file with mode 600"
    else
      doc_warn "~/.ssh/config has mode '$ssh_mode' (expected 600)"
    fi
  else
    doc_warn "~/.ssh/config missing or is a symlink (run install.sh --links-only --force)"
  fi

  if [[ -f "$HOME/.ssh/id_ed25519" ]]; then
    doc_ok "SSH key present: ~/.ssh/id_ed25519"
  else
    doc_warn "SSH key ~/.ssh/id_ed25519 not found yet"
  fi

  # 6. g++-brew symlink & newer Homebrew GCC check
  local gpp_link="$HOME/.local/bin/g++-brew"
  local latest_gpp=""
  latest_gpp="$(find_latest_brew_gpp || true)"
  if [[ -L "$gpp_link" && -x "$gpp_link" ]]; then
    local resolved_gpp=""
    resolved_gpp="$(readlink "$gpp_link" 2>/dev/null || true)"
    if [[ -n "$latest_gpp" && "$resolved_gpp" != "$latest_gpp" ]]; then
      doc_warn "g++-brew points to $resolved_gpp, newer $latest_gpp available (run mac-update or install.sh --links-only)"
    else
      doc_ok "g++-brew -> $resolved_gpp"
    fi
  else
    doc_warn "~/.local/bin/g++-brew missing or broken (latest brew g++: ${latest_gpp:-none})"
  fi

  # 7. uv & Python
  if command -v uv >/dev/null 2>&1; then
    local uv_py=""
    uv_py="$(uv python find --managed-python --no-project 2>/dev/null || true)"
    if [[ -n "$uv_py" ]]; then
      doc_ok "uv managed Python ready: $uv_py"
    else
      doc_warn "uv installed, but no managed Python found (run: uv python install --default)"
    fi
  else
    doc_warn "uv not found on PATH"
  fi

  # 8. Core CLI tools
  local tool missing_tools=()
  for tool in node jq rg fd fzf bat delta starship gh; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      missing_tools[${#missing_tools[@]}]="$tool"
    fi
  done
  if (( ${#missing_tools[@]} == 0 )); then
    doc_ok "Core CLI tools available on PATH (node, jq, rg, fd, fzf, bat, delta, starship, gh)"
  else
    doc_warn "Missing core CLI tool(s): ${missing_tools[*]}"
  fi

  # 9. Touch ID for sudo
  if [[ -f /etc/pam.d/sudo_local ]] && grep -Eq '^[[:space:]]*auth[[:space:]]+(sufficient|required)[[:space:]]+pam_tid\.so' /etc/pam.d/sudo_local; then
    doc_ok "Touch ID for sudo enabled (/etc/pam.d/sudo_local)"
  else
    doc_warn "Touch ID for sudo not enabled in /etc/pam.d/sudo_local"
  fi

  # 10. Firewall, Stealth Mode & FileVault
  local fv_state=""
  fv_state="$(fdesetup status 2>/dev/null || true)"
  if [[ "$fv_state" == *"FileVault is On"* ]]; then
    doc_ok "FileVault disk encryption ON"
  else
    doc_warn "FileVault is OFF (enable in System Settings -> Privacy & Security -> FileVault)"
  fi

  local fw_bin="/usr/libexec/ApplicationFirewall/socketfilterfw"
  if [[ -x "$fw_bin" ]]; then
    local fw_state="" stealth_state=""
    fw_state="$("$fw_bin" --getglobalstate 2>/dev/null || true)"
    stealth_state="$("$fw_bin" --getstealthmode 2>/dev/null || true)"
    if [[ "$fw_state" == *"State = 1"* || "$fw_state" == *"enabled"* ]]; then
      doc_ok "macOS Firewall enabled"
    else
      doc_warn "macOS Firewall disabled ($fw_state)"
    fi
    if [[ "$stealth_state" == *"on"* || "$stealth_state" == *"enabled"* ]]; then
      doc_ok "macOS Firewall Stealth Mode ON"
    else
      doc_warn "macOS Firewall Stealth Mode OFF (enable via macos-defaults.sh firewall group)"
    fi
  else
    doc_warn "socketfilterfw not found"
  fi

  # 11. Automatic macOS & App Store updates
  local sw_dl="" sw_splat="" app_auto=""
  sw_dl="$(defaults read /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload 2>/dev/null || true)"
  sw_splat="$(defaults read /Library/Preferences/com.apple.SoftwareUpdate SplatEnabled 2>/dev/null || true)"
  app_auto="$(defaults read /Library/Preferences/com.apple.commerce AutoUpdate 2>/dev/null || true)"
  if [[ "$sw_dl" == "1" && "$sw_splat" == "1" && "$app_auto" == "1" ]]; then
    doc_ok "Automatic macOS, Security (Splat) & App Store updates enabled"
  else
    doc_warn "Auto-update flags incomplete (AutomaticDownload=${sw_dl:-unset}, SplatEnabled=${sw_splat:-unset}, AppStoreAutoUpdate=${app_auto:-unset})"
  fi

  # 12. Extra developer tools, Vim 9 packages & monitor-watcher LaunchAgent
  if command -v ruff >/dev/null 2>&1; then
    doc_ok "ruff available: $(ruff --version 2>/dev/null || echo installed)"
  else
    doc_warn "ruff not found on PATH (run: uv tool install ruff)"
  fi

  local vim_pack_dir="$HOME/.local/share/vim/pack/plugins/start"
  local pkg missing_pkgs=()
  for pkg in lsp fzf.vim vim-gitgutter vim-fugitive vim-surround lexima.vim; do
    if [[ ! -d "$vim_pack_dir/$pkg" ]]; then
      missing_pkgs[${#missing_pkgs[@]}]="$pkg"
    fi
  done
  if (( ${#missing_pkgs[@]} == 0 )); then
    doc_ok "Vim 9 packages installed (lsp, fzf.vim, gitgutter, fugitive, surround, lexima)"
  else
    doc_warn "Missing Vim 9 package(s): ${missing_pkgs[*]} (run: install.sh --links-only)"
  fi

  local lsp_bin missing_lsp=()
  for lsp_bin in clangd basedpyright-langserver ruff typescript-language-server; do
    if ! command -v "$lsp_bin" >/dev/null 2>&1; then
      missing_lsp[${#missing_lsp[@]}]="$lsp_bin"
    fi
  done
  if (( ${#missing_lsp[@]} == 0 )); then
    doc_ok "Vim LSP servers ready (clangd, basedpyright-langserver, ruff, typescript-language-server)"
  else
    doc_warn "Missing Vim LSP server(s): ${missing_lsp[*]}"
  fi

  if command -v agy >/dev/null 2>&1; then
    doc_ok "Antigravity CLI available: $(agy --version 2>/dev/null | head -n 1 || echo installed)"
  else
    doc_warn "agy CLI not found on PATH (run: brew install --cask antigravity-cli)"
  fi

  if [[ -d "/Applications/BetterDisplay.app" ]]; then
    doc_ok "BetterDisplay installed: /Applications/BetterDisplay.app"
  else
    doc_warn "BetterDisplay not installed (run: brew install --cask betterdisplay)"
  fi

  local mw_bin="$HOME/.local/bin/monitor-watcher"
  local mw_plist="$HOME/Library/LaunchAgents/com.eftikharazim.monitor-watcher.plist"
  local uid
  uid="$(id -u)"
  if [[ -x "$mw_bin" && -f "$mw_plist" ]]; then
    if launchctl print "gui/$uid/com.eftikharazim.monitor-watcher" >/dev/null 2>&1; then
      local mw_status=""
      mw_status="$("$mw_bin" --status 2>/dev/null || true)"
      doc_ok "monitor-watcher active (${mw_status:-running})"
    else
      doc_warn "monitor-watcher plist exists, but LaunchAgent is not loaded (run: install.sh --monitor-watcher)"
    fi
  else
    doc_warn "monitor-watcher not installed (run: install.sh --monitor-watcher)"
  fi

  echo
  printf '%sDoctor summary:%s %d passed, %d attention item(s)\n' "$BOLD" "$RESET" "$ok_count" "$warn_count"
}

# ------------------------------------------------------------
# Main
# ------------------------------------------------------------

main() {
  if [[ "$DO_DOCTOR" == true ]]; then
    run_doctor
    exit 0
  fi

  if [[ "$FORCE_INTERACTIVE" == true ]] || {
    [[ "$AUTO_YES" == false && "$LINKS_ONLY" == false && "$MACOS_DRY_RUN" == false && "$DO_BREW" == false && "$DO_BREW_EXTRAS" == false && "$DO_MACOS" == false && "$DO_PYTHON" == false && "$DO_SSH_GITHUB" == false && "$DO_AGENTS" == false && "$DO_MONITOR_WATCHER" == false && -t 0 && -t 1 ]]
  }; then
    select_install_steps
  fi

  if [[ "$DO_BREW" == false && "$DO_BREW_EXTRAS" == false && "$DO_LINKS" == false && "$DO_MACOS" == false && "$MACOS_DRY_RUN" == false && "$DO_PYTHON" == false && "$DO_SSH_GITHUB" == false && "$DO_AGENTS" == false && "$DO_MONITOR_WATCHER" == false ]]; then
    echo
    info "Nothing selected. Exiting."
    exit 0
  fi

  echo
  info "Running dotfiles setup from: $DOTFILES_DIR (macOS $MACOS_VER $MACOS_ARCH)"
  echo

  ensure_brew_in_path

  if [[ "$DO_BREW" == true ]]; then
    run_brew_bundle
    echo
  fi

  if [[ "$DO_BREW_EXTRAS" == true ]]; then
    select_and_install_brew_extras
    echo
  fi

  if [[ "$DO_LINKS" == true ]]; then
    validate_sources

    echo
    info "Creating symbolic links..."

    local i src dst
    for ((i = 0; i < ${#LINKS[@]}; i++)); do
      [[ "${LINK_SELECTED[$i]}" -eq 1 ]] || continue
      IFS='|' read -r src dst <<< "${LINKS[$i]}"
      link_file "$src" "$dst"
    done

    if [[ "$LINK_SSH" == true ]]; then
      echo
      info "Installing SSH configuration..."
      install_ssh_config
    fi

    echo
    info "Creating XDG directories, compiler symlink & optional caches..."
    ensure_xdg_dirs
    sync_gpp_symlink
    build_bat_cache
    sync_vim_plugins
  fi

  if [[ "$MACOS_DRY_RUN" == true ]]; then
    echo
    info "Previewing macOS settings (--dry-run)..."
    "$DOTFILES_DIR/scripts/macos-defaults.sh" --dry-run
  elif [[ "$DO_MACOS" == true ]]; then
    echo
    info "Configuring macOS settings..."
    if [[ "$AUTO_YES" == true ]]; then
      "$DOTFILES_DIR/scripts/macos-defaults.sh" --yes
    else
      "$DOTFILES_DIR/scripts/macos-defaults.sh" --interactive
    fi
  fi

  if [[ "$DO_PYTHON" == true ]]; then
    echo
    info "Setting up Python via uv..."
    setup_uv_python
  fi

  if [[ "$DO_SSH_GITHUB" == true ]]; then
    echo
    info "Setting up SSH key & GitHub CLI..."
    setup_ssh_github
  fi

  if [[ "$DO_AGENTS" == true ]]; then
    echo
    info "Setting up agent-skills (~/.agents)..."
    setup_agent_skills
  fi

  if [[ "$DO_MONITOR_WATCHER" == true ]]; then
    echo
    info "Installing monitor-watcher LaunchAgent..."
    setup_monitor_watcher
  fi

  if [[ "$DO_MACOS" == true && "$AUTO_YES" == false && -t 0 && -t 1 ]]; then
    prompt_open_system_settings
  fi

  echo
  success "Dotfiles setup complete!"

  if [[ -d "$BACKUP_DIR" ]]; then
    info "Backups saved to: $BACKUP_DIR"
  fi

  if [[ "$DO_LINKS" == true ]]; then
    echo
    info "Open a new terminal window to apply your shell configuration."
  fi
  echo
}

main
