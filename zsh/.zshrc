# ============================================================
# ~/.zshrc — clean, fast interactive zsh configuration
#   Prompt : Starship (Catppuccin Mocha)
#   Plugins: zsh-autosuggestions, zsh-syntax-highlighting (Homebrew)
# ============================================================

# --- Homebrew prefix ----------------------------------------------------------
BREW_PREFIX="${HOMEBREW_PREFIX:-}"
if [ -z "$BREW_PREFIX" ] && command -v brew >/dev/null 2>&1; then
  BREW_PREFIX="$(brew --prefix 2>/dev/null)"
fi

# --- PATH (deduplicated automatically on reload) ------------------------------
typeset -U path PATH fpath FPATH
export PATH="$HOME/.local/bin:$HOME/go/bin:$PATH"
if [ -n "$BREW_PREFIX" ] && [ -d "$BREW_PREFIX/opt/libpq/bin" ]; then
  export PATH="$BREW_PREFIX/opt/libpq/bin:$PATH"
fi
if [ -n "$BREW_PREFIX" ] && [ -d "$BREW_PREFIX/opt/dotnet@10/libexec" ]; then
  export DOTNET_ROOT="$BREW_PREFIX/opt/dotnet@10/libexec"
  export PATH="$BREW_PREFIX/opt/dotnet@10/bin:$HOME/.dotnet/tools:$PATH"
elif [ -d "$HOME/.dotnet" ]; then
  export DOTNET_ROOT="$HOME/.dotnet"
  export PATH="$DOTNET_ROOT:$DOTNET_ROOT/tools:$PATH"
fi

# --- Completion system (cached for 24h for fast shell startup) ----------------
[ -n "$BREW_PREFIX" ] && fpath=("$BREW_PREFIX/share/zsh/site-functions" $fpath)
autoload -Uz compinit
if [[ -n ${HOME}/.zcompdump(#qN.mh-24) ]]; then
  compinit -i -C
else
  compinit -i
fi

zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{cyan}%d%f'

# --- History ------------------------------------------------------------------
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY EXTENDED_HISTORY HIST_VERIFY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS

# --- Shell behaviour ----------------------------------------------------------
setopt AUTO_CD
setopt INTERACTIVE_COMMENTS

# --- Editor (lightweight Vim in terminal, VS Code for GUI visual edits) -------
export EDITOR="vim"
if command -v code >/dev/null 2>&1; then
  export VISUAL="code --wait"
else
  export VISUAL="vim"
fi

# --- Prompt & Smart Navigation ------------------------------------------------
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"
command -v zoxide >/dev/null 2>&1   && eval "$(zoxide init zsh)"

# --- Modern CLI Tools & Theming (Catppuccin Mocha) ----------------------------
export BAT_THEME="Catppuccin Mocha"

if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons --group-directories-first"
  alias ll="eza -la --icons --git --group-directories-first"
  alias la="eza -a --icons --group-directories-first"
  alias lt="eza --tree --level=2 --icons --group-directories-first"
fi

if command -v bat >/dev/null 2>&1; then
  alias cat="bat"
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
  export MANROFFOPT="-c"
fi

if command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
  if command -v fd >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='fd --hidden --strip-cwd-prefix --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_ALT_C_COMMAND='fd --type=d --hidden --strip-cwd-prefix --exclude .git'
  fi
  export FZF_DEFAULT_OPTS="--height 60% --layout reverse --border --info inline --color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8,fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc,marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8,selected-bg:#45475a,border:#585b70,label:#cdd6f4"
  command -v bat >/dev/null 2>&1 && export FZF_CTRL_T_OPTS="--preview 'bat -n --color=always {} 2>/dev/null || eza -la --color=always {}'"
  command -v eza >/dev/null 2>&1 && export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always {} | head -200'"
fi

# --- Homebrew GCC (for C++ CP <bits/stdc++.h>, version-agnostic) --------------
_gpp_list=(/opt/homebrew/bin/g++-[0-9]*(Nn))
(( ${#_gpp_list} )) && alias g++="${_gpp_list[-1]}"
unset _gpp_list

# --- Aliases ------------------------------------------------------------------
alias ..="cd .."
alias ...="cd ../.."
alias grep="grep --color=auto"
alias reload="source ~/.zshrc"
alias path='echo $PATH | tr ":" "\n"'
alias awake="caffeinate -dimsu"
alias mac-doctor="$HOME/dotfiles/install.sh --doctor"

# Git shortcuts
alias g="git"
alias gst="git status"
alias ga="git add"
alias gaa="git add --all"
alias gc="git commit -v"
alias gcm="git commit -m"
alias gco="git checkout"
alias gsw="git switch"
alias gb="git branch"
alias gd="git diff"
alias gp="git push"
alias gl="git pull"
alias glog="git log --oneline --graph --decorate"
alias glo="git log --oneline -20"

# --- Functions ----------------------------------------------------------------
mkcd() { mkdir -p "$1" && cd "$1"; }

extract() {
  [ -f "$1" ] || { echo "extract: '$1' is not a file"; return 1; }
  case "$1" in
    *.tar.bz2) tar xjf "$1" ;; *.tar.gz)  tar xzf "$1" ;;
    *.tar.xz)  tar xJf "$1" ;; *.tbz2)    tar xjf "$1" ;;
    *.tgz)     tar xzf "$1" ;; *.tar)     tar xf  "$1" ;;
    *.bz2)     bunzip2 "$1" ;; *.gz)      gunzip  "$1" ;;
    *.zip)     unzip   "$1" ;; *.Z)       uncompress "$1" ;;
    *.7z)      7z x    "$1" ;; *)         echo "extract: unsupported archive '$1'" ;;
  esac
}

mac-update() {
  brew update && brew upgrade && brew upgrade --cask --greedy-latest && brew cleanup
  local _gpp_list=(/opt/homebrew/bin/g++-[0-9]*(Nn))
  if (( ${#_gpp_list} )); then
    mkdir -p "$HOME/.local/bin"
    ln -sfn "${_gpp_list[-1]}" "$HOME/.local/bin/g++-brew"
  fi
  if command -v uv >/dev/null 2>&1; then
    case "$(command -v uv)" in
      /opt/homebrew/*|/usr/local/*) ;;
      *) uv self update ;;
    esac
    uv python upgrade
    uv tool upgrade --all
  fi
  if command -v code >/dev/null 2>&1; then
    code --update-extensions
  fi
  echo "Check macOS updates: softwareupdate -l  |  Post-update health check: mac-doctor"
}

# --- Plugins (syntax-highlighting MUST be sourced last) -----------------------
if [ -n "$BREW_PREFIX" ]; then
  _asug="$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
  _hl="$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  [ -f "$_asug" ] && source "$_asug"
  [ -f "$_hl" ]   && source "$_hl"
  unset _asug _hl
fi
