# ============================================================
# ~/.zshrc — clean, fast interactive zsh configuration
#   Prompt : Starship (Catppuccin Mocha)
#   Plugins: zsh-autosuggestions, zsh-syntax-highlighting (Homebrew)
# ============================================================

# --- XDG Base Directory fallbacks & lazy dir creation -----------------------
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

for _xdg_dir in \
  "$XDG_CACHE_HOME/zsh" \
  "$XDG_STATE_HOME/zsh" \
  "$XDG_STATE_HOME/python" \
  "$XDG_STATE_HOME/node" \
  "$XDG_STATE_HOME/sqlite"; do
  [ -d "$_xdg_dir" ] || mkdir -p "$_xdg_dir"
done
unset _xdg_dir

# --- Homebrew prefix ----------------------------------------------------------
BREW_PREFIX="${HOMEBREW_PREFIX:-}"
if [ -z "$BREW_PREFIX" ] && command -v brew >/dev/null 2>&1; then
  BREW_PREFIX="$(brew --prefix 2>/dev/null)"
fi

# --- PATH (deduplicated automatically on reload) ------------------------------
typeset -U path PATH fpath FPATH
export PATH="$HOME/.local/bin:${GOPATH:-$XDG_DATA_HOME/go}/bin:$PATH"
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

# --- Completion system (cached for 24h in XDG cache) -------------------------
[ -n "$BREW_PREFIX" ] && fpath=("$BREW_PREFIX/share/zsh/site-functions" $fpath)
ZSH_COMPDUMP="$XDG_CACHE_HOME/zsh/zcompdump"
autoload -Uz compinit
if [[ -n ${ZSH_COMPDUMP}(#qN.mh-24) ]]; then
  compinit -i -C -d "$ZSH_COMPDUMP"
else
  compinit -i -d "$ZSH_COMPDUMP"
fi

zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{cyan}%d%f'

# --- History (stored under XDG_STATE_HOME to keep $HOME clean) ----------------
HISTFILE="$XDG_STATE_HOME/zsh/history"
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
[[ "${TERM:-}" != "dumb" ]] && command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"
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
alias fix-dock="killall Dock Spotlight"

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

ports() {
  lsof -nP -iTCP -sTCP:LISTEN
}

killport() {
  if [ $# -lt 1 ]; then
    echo "Usage: killport <port>" >&2
    return 2
  fi
  local pids
  pids=("${(@f)$(lsof -tiTCP:"$1" -sTCP:LISTEN 2>/dev/null)}")
  pids=(${pids:#})
  if (( ${#pids} == 0 )); then
    echo "killport: nothing listening on TCP port $1" >&2
    return 1
  fi
  kill "${pids[@]}" && echo "Sent SIGTERM to PID(s) on port $1: ${pids[*]}"
}

rgi() {
  command -v rg >/dev/null 2>&1 && command -v fzf >/dev/null 2>&1 || {
    echo "rgi: requires rg and fzf" >&2
    return 1
  }
  local rg_cmd='rg --column --line-number --no-heading --color=always --smart-case'
  local selected file line
  selected="$(fzf --ansi --disabled --query "$*" \
    --bind "start:reload:[ -n {q} ] && $rg_cmd {q} || true" \
    --bind "change:reload:[ -n {q} ] && $rg_cmd {q} || true" \
    --delimiter : \
    --preview 'bat --color=always --highlight-line {2} {1} 2>/dev/null || sed -n "{2}p" {1}' \
    --preview-window 'up,60%,border-bottom,+{2}+3/3,~3')" || return 0
  file="${selected%%:*}"
  line="${selected#*:}"
  line="${line%%:*}"
  [ -n "$file" ] && "${EDITOR:-vim}" "+${line:-1}" "$file"
}

gcb() {
  command -v fzf >/dev/null 2>&1 || { echo "gcb: requires fzf" >&2; return 1; }
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "gcb: not a git repository" >&2; return 1; }
  local branch
  branch="$(git branch --sort=-committerdate --format='%(refname:short)' | \
    fzf --height 40% --prompt 'branch> ' --preview 'git log --oneline --color=always -20 {}')" || return 0
  [ -n "$branch" ] && git switch "$branch"
}

tmp() {
  local dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/scratch.XXXXXX")" && cd "$dir" && pwd
}

_find_brew_gpp() {
  if [ -x "$HOME/.local/bin/g++-brew" ]; then
    echo "$HOME/.local/bin/g++-brew"
    return 0
  fi
  local _gpp_list=(/opt/homebrew/bin/g++-[0-9]*(Nn))
  if (( ${#_gpp_list} )); then
    echo "${_gpp_list[-1]}"
    return 0
  fi
  command -v g++ 2>/dev/null
}

cpp-pch() {
  local gpp_bin
  gpp_bin="$(_find_brew_gpp)" || { echo "cpp-pch: g++ not found" >&2; return 1; }
  local gpp_ver pch_dir hdr dir
  gpp_ver="$("$gpp_bin" -dumpfullversion 2>/dev/null || "$gpp_bin" -dumpversion)"
  pch_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cpprun/pch/$gpp_ver"

  while IFS= read -r dir; do
    if [ -f "$dir/bits/stdc++.h" ]; then
      hdr="$dir/bits/stdc++.h"
      break
    fi
  done < <("$gpp_bin" -E -x c++ - -v </dev/null 2>&1 | awk '/#include <\.\.\.> search starts here:/{f=1;next} /^End of search list\./{f=0} f{gsub(/^ +/,""); print}')

  if [ -z "${hdr:-}" ]; then
    echo "cpp-pch: <bits/stdc++.h> not found (install Homebrew gcc)" >&2
    return 1
  fi

  mkdir -p "$pch_dir/bits"
  "$gpp_bin" -std=c++20 -O2 -Wall -Wextra -Wshadow -x c++-header "$hdr" -o "$pch_dir/bits/stdc++.h.gch" && \
    echo "Precompiled <bits/stdc++.h> -> $pch_dir/bits/stdc++.h.gch"
}

cpprun() {
  if [ $# -lt 1 ]; then
    echo "Usage: cpprun <file.cpp> [program args...]" >&2
    return 2
  fi
  local src="$1"
  shift
  [ -f "$src" ] || { echo "cpprun: '$src' not found" >&2; return 1; }

  local gpp_bin gpp_ver cache_dir pch_dir out_bin
  gpp_bin="$(_find_brew_gpp)" || { echo "cpprun: g++ not found" >&2; return 1; }
  gpp_ver="$("$gpp_bin" -dumpfullversion 2>/dev/null || "$gpp_bin" -dumpversion)"
  cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cpprun"
  pch_dir="$cache_dir/pch/$gpp_ver"
  out_bin="$cache_dir/${src:t:r}"

  mkdir -p "$cache_dir"
  local flags=(-std=c++20 -O2 -Wall -Wextra -Wshadow)
  [ -f "$pch_dir/bits/stdc++.h.gch" ] && flags=(-I"$pch_dir" "${flags[@]}")

  "$gpp_bin" "${flags[@]}" "$src" -o "$out_bin" && "$out_bin" "$@"
}

mac-update() {
  brew update && brew upgrade && brew upgrade --cask --greedy-latest && brew cleanup
  local _gpp_list=(/opt/homebrew/bin/g++-[0-9]*(Nn))
  if (( ${#_gpp_list} )); then
    mkdir -p "$HOME/.local/bin"
    ln -sfn "${_gpp_list[-1]}" "$HOME/.local/bin/g++-brew"
    local _pch_root="${XDG_CACHE_HOME:-$HOME/.cache}/cpprun/pch"
    if [ -d "$_pch_root" ]; then
      local _cur_ver
      _cur_ver="$("${_gpp_list[-1]}" -dumpfullversion 2>/dev/null || "${_gpp_list[-1]}" -dumpversion)"
      local _old
      for _old in "$_pch_root"/*(N/); do
        [ "${_old:t}" = "$_cur_ver" ] || rm -rf "$_old"
      done
      [ -f "$_pch_root/$_cur_ver/bits/stdc++.h.gch" ] || cpp-pch
    fi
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
  local _vim_pack_dir="${XDG_DATA_HOME:-$HOME/.local/share}/vim/pack/plugins/start"
  if [ -d "$_vim_pack_dir" ]; then
    local _vp
    for _vp in "$_vim_pack_dir"/*(N/); do
      [ -d "$_vp/.git" ] && git -C "$_vp" pull --ff-only --quiet
    done
    command -v vim >/dev/null 2>&1 && vim --not-a-term -c 'silent! helptags ALL | qa!' >/dev/null 2>&1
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
