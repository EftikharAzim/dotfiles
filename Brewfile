# ============================================================
# Brewfile — Clean, Necessary-Only MacBook Air M1 (8 GB) Setup
# Install: brew bundle --file=Brewfile
# ============================================================

# --- Core CLI & Shell ---------------------------------------
# brew "git"
brew "gh"
brew "git-delta"
brew "ripgrep"
brew "fd"
brew "fzf"
brew "jq"
brew "bat"
brew "eza"
brew "zoxide"
brew "starship"
brew "zsh-autosuggestions"
brew "zsh-syntax-highlighting"

# --- Languages & Toolchains (Python via uv, Node, C++) ------
# uv manages Python versions (install 3.15 via: uv python install 3.15 --default)
brew "uv"
# Node.js Active LTS (v26) + TypeScript/JavaScript LSP
brew "node"
brew "typescript-language-server"
# Homebrew GCC/g++ (for C++ CP <bits/stdc++.h>)
brew "gcc"

# --- Local AI (CLI only; run on demand via `ollama serve`) --
brew "ollama"

# --- Essential Desktop Apps & Fonts -------------------------
cask "font-jetbrains-mono-nerd-font"
cask "ghostty"
cask "google-chrome"
cask "visual-studio-code"
cask "antigravity"
cask "antigravity-cli"
cask "obsidian"
cask "hammerspoon"
cask "linearmouse"
cask "betterdisplay"
cask "localsend"

# --- Optional (Uncomment or install only when needed) -------
# brew "go"             # Go stable
# brew "dotnet@10"      # .NET 10 LTS (for C# projects)
# brew "lazygit"        # Fast terminal Git UI (pairs great with delta)
# brew "btop"           # On-demand CPU/RAM/swap monitor (0 background RAM)
# brew "tealdeer"       # Instant example-driven tldr man pages
# brew "direnv"         # Auto-load per-project .env / environments
# brew "shellcheck"     # Linter for shell scripts
# cask "iterm2"         # Feature-rich terminal alternative to Ghostty
# cask "orbstack"       # Fast, low-RAM Docker/Linux replacement on M1
# cask "stats"          # Menu-bar CPU / Memory Pressure monitor
# brew "ffmpeg"         # Required by youtube-to-skill frame extraction
# brew "yt-dlp"         # Required by youtube-to-skill transcript/video fetch
# brew "poppler"        # PDF CLI tools (pdftotext, pdfinfo)
# brew "libpq"          # PostgreSQL client (psql/pg_dump without server daemon)
# brew "postgresql@18"  # Full local PostgreSQL server if not using OrbStack
