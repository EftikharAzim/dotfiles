# MacBook Air M1 — Plain-English Developer Productivity Guide

You **never** need to memorize everything in this file at once. Whenever you forget any shortcut or command, use your two built-in lifelines:

- **In any terminal (Ghostty, VS Code, Antigravity):**
  ```bash
  cheat              # Interactive fuzzy-searchable cheat sheet of everything
  cheat vim          # Filter immediately to Vim shortcuts (or: cheat git, cheat mac, cheat cpp)
  cheat --full       # Read this entire guide nicely formatted in terminal
  ```
- **Inside Vim:** press **`Space ?`** (or type `:Cheat`) to pop up a floating quick-reference card right over your code (`q` or `Esc` closes it).

---

## 1. What Every Tool on Your Mac Actually Does (Plain English)

| Tool | What it actually does & why it is installed |
| :--- | :--- |
| **Ghostty** | Fast, native GPU-accelerated terminal (replaces Apple Terminal; supports tabs & split panes natively). |
| **Starship** | Draws your clean 2-line terminal prompt (shows folder, Git branch/changes, Python/Node/C++ version, and slow-command timing). |
| **`zoxide` (`z`)** | Smart `cd` with memory — once you visit `~/Projects/my-api` once, typing `z api` from anywhere jumps straight there. |
| **`fzf`** | Interactive fuzzy finder — powers `Ctrl+R` (history), `Ctrl+T` (files), `cheat`, `rgi`, `gcb`, and Vim's `Space f f`. |
| **`ripgrep` (`rg`) & `fd`** | Blazing-fast replacements for `grep` (text search) and `find` (filename search) that automatically skip `.git` and ignored junk. |
| **`eza` & `bat`** | Modern replacements for `ls` (adds icons, colors, Git status, and `lt` tree view) and `cat` (adds syntax highlighting & colored `man` pages). |
| **`git-delta`** | Turns `git diff` and `git show` into clean, syntax-highlighted side-by-side/inline code reviews automatically. |
| **`uv` & `ruff`** | All-in-one Rust-powered Python manager (`uv` replaces `pyenv` + `pip` + `venv` + `pipx`) and instant Python linter/formatter (`ruff`). |
| **Homebrew `gcc` (`g++-brew`)** | Real GNU `g++` (C++20 + `<bits/stdc++.h>`) paired with `cpprun` & precompiled headers (`cpp-pch`) so competitive programming builds in milliseconds with zero `a.out` clutter. |
| **Vim 9.1 + Native Packages** | Instant terminal code editor (~40 ms startup) upgraded with full IDE features: LSP (`clangd`, `basedpyright`, `ruff`, `typescript-language-server`), `fzf.vim`, GitGutter, Fugitive, Surround, auto-pairs, Catppuccin Mocha/Latte, and Antigravity CLI (`agy`). |
| **Antigravity CLI (`agy`)** | Google's official terminal AI coding agent (works standalone as `agy` or inside Vim via `Space a i` / `Space a f`). |
| **`monitor-watcher`** | Tiny native background agent (0% idle CPU) that **only** runs BetterDisplay & Hammerspoon when your external monitor is plugged in, and **only** runs LinearMouse when your Bluetooth mouse is connected. |
| **BetterDisplay** | Runs your 27" Mi Monitor at crisp `2560×1440 Native @ 100Hz` (Mode `52`) and lets your Mac keyboard brightness/volume keys control the external monitor via hardware DDC. |
| **Hammerspoon** | Gives you lag-free multi-monitor Focus-Follows-Mouse, 1-key app jumping (`⌃⌥ G/V/A/C/O`), window throwing across screens (`⌃⌥⌘ ↑/↓`), and paste-as-keystrokes (`⌃⌥⌘ V`). |
| **LinearMouse** | Gives your Logitech mouse natural trackpad-independent scroll direction, crisp wheel steps, and `0.138` pointer speed (leaving MacBook trackpad untouched). |

---

## 2. Everyday Workflows by Goal ("I Want To… → Do This")

### A. Navigate Folders & Find Files in 1 Second
| Goal | What to type / press |
| :--- | :--- |
| Jump to any folder you've ever visited | `z <part-of-name>` (e.g. `z dot` → `~/dotfiles`) |
| Pick from recent folders interactively | `zi` |
| List files with icons, permissions & Git status | `ll` *(or `la` for hidden files, `lt` for a 2-level folder tree)* |
| Create a new folder and `cd` into it | `mkcd my-project` |
| Jump into a disposable scratch folder for quick tests | `tmp` |
| Fuzzy-pick a file path into your current command | `Ctrl + T` *(shows `bat` syntax preview!)* |
| Fuzzy-jump into a subfolder | `Left-Option + C` *(shows folder tree preview!)* |

### B. Search Command History & Code
| Goal | What to type / press |
| :--- | :--- |
| Fuzzy-search your past 50,000 terminal commands | `Ctrl + R` *(type any fragment, press Enter)* |
| Live-search code across a repo & open in Vim at that line | `rgi` *(or `rgi myFunction`)* |
| Fast raw text search in terminal | `rg "search_term"` |

### C. C++, Python, Node & Localhost Ports
| Goal | What to type / press |
| :--- | :--- |
| Compile & run a C++20 file (with `<bits/stdc++.h>`, zero `a.out` clutter) | `cpprun main.cpp` *(pass args after filename; `< input.txt` works too)* |
| Rebuild precompiled `<bits/stdc++.h>` header (auto-handled on GCC upgrades) | `cpp-pch` |
| Run a Python script or one-off CLI tool via `uv` | `uv run app.py` / `uvx black .` |
| Lint + auto-fix + format Python code | `ruff check --fix . && ruff format .` |
| See what is listening on localhost ports (`3000`, `8000`, `5173`, etc.) | `ports` |
| Stop a stuck dev server hogging a port | `killport 3000` |

### D. Git & GitHub Daily Flow
| Goal | What to type / press |
| :--- | :--- |
| Check status / view syntax-highlighted diff | `gst` / `gd` |
| Switch branches with fuzzy search + commit preview | `gcb` |
| Stage everything & commit (`vim` opens for commit message) | `gaa && gc` *(or `gcm "feat: add parser"`)* |
| Pull (with clean rebase) / Push | `gl` / `gp` |
| Compact visual branch history | `glog` *(or `glo` for last 20 commits)* |
| Discard uncommitted changes in a file | `git discard path/to/file` |

### E. Ghostty Terminal Tabs & Split Panes
| Goal | Shortcut |
| :--- | :--- |
| New tab / close current pane or tab | `⌘ T` / `⌘ W` |
| Split pane right (side-by-side) / split pane down | `⌘ D` / `⌘ ⇧ D` |
| Move focus between split panes | `⌘ ⌥ ← / ↓ / ↑ / →` |
| Zoom current split pane full-window (press again to unzoom) | `⌘ ⇧ Enter` |

### F. Modern Vim 9.1 IDE + AI (`<leader>` = `Space`)
| Goal | Shortcut inside Vim |
| :--- | :--- |
| **Forgot a Vim shortcut?** (Floating popup card) | `Space ?` *(or `:Cheat`)* |
| Save / Quit / Clear search highlight | `Space w` / `Space q` / `Space h` |
| **Fuzzy find files** / **Live ripgrep search** / **Open buffers** | `Space f f` / `Space f g` / `Space f b` |
| Recent files / Git commits / Lines in current file | `Space f r` / `Space f c` / `Space f l` |
| Toggle left file-tree sidebar / Bottom terminal split | `Space e` / `Space t` *(`Esc Esc` exits terminal typing mode)* |
| **Toggle Antigravity AI (`agy`) split** / **Ask `agy` about current file** | `Space a i` / `Space a f` *(`Ctrl+W h`/`l` switches panes)* |
| **LSP:** Go to definition / Find references / Hover docs | `gd` / `gr` / `K` |
| **LSP:** Smart rename / Code action (quick fix) / Format file | `Space r n` / `Space c a` / `Space c f` |
| **LSP:** Jump to previous / next error or warning | `[d` / `]d` *(`Space d` shows current line's diagnostic)* |
| **Comment / uncomment** current line or visual selection | `gcc` *(line)* / `gc` *(visual selection)* |
| **Surround** word with quotes/brackets (`vim-surround`) | `ysiw"` *(add `"`)* · `cs"'` *(change `"` → `'`)* · `ds"` *(remove `"`)* |
| Move highlighted lines up/down with auto-indent | Select lines (`V`) → `K` / `J` |
| **Git:** Next/prev changed hunk · Preview / Stage / Undo hunk | `]c` / `[c` · `Space h p` / `Space h s` / `Space h u` |
| **Git:** Full status window / Line-by-line blame / Side-by-side diff | `Space g s` / `Space g b` / `Space g d` |
| Toggle **Catppuccin Mocha (dark) ↔ Latte (light)** | `Space b g` |
| Trim trailing whitespace / Toggle 100-char ruler | `Space s` / `Space c` |

### G. macOS Windowing, Multi-Monitor & Clipboard Tricks
| Goal | Shortcut / Gesture |
| :--- | :--- |
| **Move any window without hunting for its titlebar** | Hold **`⌃ ⌘` (`Control + Command`)** and drag **anywhere** inside the window |
| **Snap-tile a window** to left/right half or corners | Hold **`⌥` (`Option`)** while dragging the window *(plain drag crosses monitors smoothly without snagging!)* |
| **Clipboard History** (built into macOS 27 Spotlight) | `⌘ Space` → `⌘ 4` |
| **Screenshots** (saved cleanly to `~/Pictures/Screenshots` + bottom-right popup) | `⌘ ⇧ 4` *(area, tap `Space` for clean shadowless window)* / `⌘ ⇧ 5` *(recording & options)* |
| **Instant 1-key App Jump** *(when external monitor connected)* | `⌃ ⌥ G` Ghostty · `V` VS Code · `A` Antigravity · `C` Chrome · `O` Obsidian |
| **Throw focused window** to upper / lower monitor *(when docked)* | `⌃ ⌥ ⌘ ↑` / `⌃ ⌥ ⌘ ↓` |
| **Paste into paste-blocked web inputs** *(when docked)* | `⌃ ⌥ ⌘ V` |

### H. System Care & Troubleshooting
| Goal | Command |
| :--- | :--- |
| **One-stop post-update & weekly maintenance** (Homebrew, casks, GCC + SDK-aware PCH, `uv`, VS Code, Vim plugins, `monitor-watcher`, `softwareupdate`, and `mac-doctor`) | `mac-update` *(add `--clean` to also run cache cleanup)* |
| Run read-only 20-point health check (great after any macOS update) | `mac-doctor` |
| Check or clean developer caches safely (quarterly) | `~/.local/bin/mac-cleanup.sh` *(dry-run)* → add `--apply` to clean |
| Keep Mac awake during a long download/build | `awake` *(`Ctrl+C` when done)* |
| Fix unresponsive macOS Dock / Apps launcher | `fix-dock` |

---

## 3. How to Increase Productivity Without Overwhelm (The "3-Per-Week" Plan)

Trying to use 40 new shortcuts on Day 1 fails for everyone. Instead, use **just 3 habits per week** — by Week 4 they become effortless muscle memory:

1. **Week 1 — Fast Navigation (Stop typing long `cd` paths & hunting history):**
   - Use **`z <name>`** instead of `cd ../../../...`
   - Use **`Ctrl + R`** to recall past commands instead of pressing Up-arrow 30 times
   - Type **`cheat`** whenever you forget a command
2. **Week 2 — Effortless Windows & Terminal Splits:**
   - Hold **`⌃ ⌘` + drag anywhere** to move windows (and **`⌥` + drag** when you want half-screen tiling)
   - Use **`⌘ D`** in Ghostty to split a second terminal pane instead of opening extra windows
   - When docked to your Mi Monitor, use **`⌃ ⌥ G`** (Ghostty), **`⌃ ⌥ V`** (VS Code), **`⌃ ⌥ A`** (Antigravity), and **`⌃ ⌥ C`** (Chrome) instead of `⌘Tab`-cycling
3. **Week 3 — Code Search & Git Speed:**
   - Run **`rgi`** in any project folder to live-search code and jump straight to the matching line
   - Use **`gst`**, **`gd`** (with `delta` highlighting), and **`gcb`** (fuzzy branch switcher)
   - Use **`cpprun file.cpp`** for instant clutter-free C++ runs and **`ports` / `killport`** for stuck servers
4. **Week 4 — Vim IDE & AI Flow:**
   - Press **`Space ?`** inside Vim anytime you need a reminder
   - Use **`Space f f`** (find file), **`gd`** (go to definition), **`K`** (hover docs), and **`gcc`** (toggle comment)
   - Press **`Space a i`** (or **`Space a f`**) to collaborate with **`agy`** right beside your buffer
