#!/usr/bin/env bash
# Idempotent installer for EftikharAzim/dotfiles
# Usage: ./install.sh [--force]

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles_backup/$(date +%Y%m%d_%H%M%S)"
FORCE=false

for arg in "$@"; do
  case "$arg" in
    --force) FORCE=true ;;
    --help|-h)
      echo "Usage: $0 [--force]"
      echo "  --force  Back up and replace existing conflicting files"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

link_file() {
  local src="$DOTFILES_DIR/$1"
  local dst="$2"
  local dst_dir
  dst_dir="$(dirname "$dst")"

  mkdir -p "$dst_dir"

  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    printf '  ok   %s\n' "$dst"
    return 0
  fi

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    if [ "$FORCE" = true ]; then
      mkdir -p "$BACKUP_DIR"
      mv "$dst" "$BACKUP_DIR/"
      printf '  bak  %s -> %s\n' "$dst" "$BACKUP_DIR/"
    else
      printf '  skip %s (already exists; re-run with --force to replace)\n' "$dst"
      return 0
    fi
  fi

  ln -s "$src" "$dst"
  printf '  link %s -> %s\n' "$dst" "$src"
}

echo "Installing dotfiles from $DOTFILES_DIR..."

link_file "zsh/.zprofile"                         "$HOME/.zprofile"
link_file "zsh/.zshrc"                            "$HOME/.zshrc"
link_file "git/.gitconfig"                        "$HOME/.gitconfig"
link_file "git/.gitignore_global"                 "$HOME/.gitignore_global"
link_file "config/starship.toml"                  "$HOME/.config/starship.toml"
link_file "config/delta/catppuccin.gitconfig"     "$HOME/.config/delta/catppuccin.gitconfig"
link_file "config/bat/themes/Catppuccin Mocha.tmTheme" "$HOME/.config/bat/themes/Catppuccin Mocha.tmTheme"
link_file "config/ghostty/config"                 "$HOME/.config/ghostty/config"
link_file "vim/.vimrc"                            "$HOME/.vimrc"
link_file "hammerspoon/init.lua"                  "$HOME/.hammerspoon/init.lua"
link_file "vscode/settings.json"                  "$HOME/Library/Application Support/Code/User/settings.json"
link_file "scripts/mac-cleanup.sh"                "$HOME/.local/bin/mac-cleanup.sh"

# Copy SSH config instead of symlinking so OpenSSH strict permissions hold
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
if [ ! -e "$HOME/.ssh/config" ] || [ "$FORCE" = true ]; then
  if [ -e "$HOME/.ssh/config" ] && [ "$FORCE" = true ]; then
    mkdir -p "$BACKUP_DIR"
    cp "$HOME/.ssh/config" "$BACKUP_DIR/ssh_config"
  fi
  cp "$DOTFILES_DIR/ssh/config" "$HOME/.ssh/config"
  chmod 600 "$HOME/.ssh/config"
  printf '  copy %s\n' "$HOME/.ssh/config"
else
  printf '  skip %s (already exists)\n' "$HOME/.ssh/config"
fi

if command -v bat >/dev/null 2>&1; then
  bat cache --build >/dev/null 2>&1 || true
fi

echo "Done. Open a new terminal tab or run: source ~/.zprofile && source ~/.zshrc"
