# ============================================================
# ~/.zshenv — XDG Base Directory & $HOME clutter prevention
# Runs for all zsh shells (login, interactive, and scripts)
# ============================================================

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

# Expose user binaries (uv Python, g++-brew, scripts) to non-interactive shells too
export PATH="$HOME/.local/bin:$PATH"

# Stop macOS Terminal.app from creating ~/.zsh_sessions
export SHELL_SESSIONS_DISABLE=1

# Keep $HOME clean from tool history, caches, and state files
export LESSHISTFILE="-"
export PYTHON_HISTORY="$XDG_STATE_HOME/python/history"
export NODE_REPL_HISTORY="$XDG_STATE_HOME/node/repl_history"
export SQLITE_HISTORY="$XDG_STATE_HOME/sqlite/history"
export npm_config_cache="$XDG_CACHE_HOME/npm"
export npm_config_userconfig="$XDG_CONFIG_HOME/npm/npmrc"
export GOPATH="$XDG_DATA_HOME/go"
export GOMODCACHE="$XDG_CACHE_HOME/go/mod"

# Local LLM (Ollama — 8 GB M1 Air safe defaults; run on demand via `ollama serve`)
export OLLAMA_MODELS="$XDG_DATA_HOME/ollama/models"
export OLLAMA_KEEP_ALIVE="2m"
export OLLAMA_MAX_LOADED_MODELS="1"
export OLLAMA_NUM_PARALLEL="1"
export OLLAMA_FLASH_ATTENTION="1"
export OLLAMA_KV_CACHE_TYPE="q8_0"
