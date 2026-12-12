" ============================================================================
" ~/.vimrc — Modern Vim 9.1 SWE configuration (XDG-clean, 100% free)
"   Theme   : Catppuccin Mocha (dark) / Latte (light) (<leader>bg)
"   Packages: yegappan/lsp, fzf.vim, gitgutter, fugitive, surround, lexima
" ============================================================================

set nocompatible
set encoding=utf-8
scriptencoding utf-8
syntax on
filetype plugin indent on

" --- XDG Base Directory Paths (keeps $HOME clean) ---------------------------
let s:xdg_config = empty($XDG_CONFIG_HOME) ? expand('~/.config') : $XDG_CONFIG_HOME
let s:xdg_data   = empty($XDG_DATA_HOME)   ? expand('~/.local/share') : $XDG_DATA_HOME
let s:xdg_state  = empty($XDG_STATE_HOME)  ? expand('~/.local/state') : $XDG_STATE_HOME

let &runtimepath = s:xdg_config . '/vim,' . &runtimepath . ',' . s:xdg_config . '/vim/after'
let &packpath    = s:xdg_data   . '/vim,' . &packpath    . ',' . s:xdg_data   . '/vim/after'

for s:fzf_dir in ['/opt/homebrew/opt/fzf', '/usr/local/opt/fzf']
  if isdirectory(s:fzf_dir)
    let &runtimepath .= ',' . s:fzf_dir
    break
  endif
endfor

set noswapfile nobackup nowritebackup
set undofile
let s:vim_state = s:xdg_state . '/vim'
if !isdirectory(s:vim_state . '/undo')
  call mkdir(s:vim_state . '/undo', 'p')
endif
let &undodir = s:vim_state . '/undo'
let &viminfofile = s:vim_state . '/viminfo'

" --- Built-in Vim 9.1 Optional Packages (zero third-party cost) -------------
let g:hlyank_hlgroup = 'HighlightedyankRegion'
let g:hlyank_duration = 200
silent! packadd! comment
silent! packadd! editorconfig
silent! packadd! hlyank
silent! packadd! nohlsearch
silent! packadd! matchit
silent! packadd! cfilter

" --- Truecolor & Cursor Shapes ----------------------------------------------
if has('termguicolors') && (&term =~# '256color\|ghostty\|xterm\|tmux\|screen' || $COLORTERM =~# 'truecolor\|24bit')
  if &term =~# 'screen\|tmux'
    let &t_8f = "\<Esc>[38;2;%lu;%lu;%lum"
    let &t_8b = "\<Esc>[48;2;%lu;%lu;%lum"
  endif
  set termguicolors
endif

if &term =~# 'xterm\|ghostty\|tmux'
  let &t_SI = "\<Esc>[6 q"
  let &t_SR = "\<Esc>[4 q"
  let &t_EI = "\<Esc>[2 q"
endif

set background=dark
try
  colorscheme catppuccin
catch /^Vim\%((\a\+)\)\=:E185/
  silent! colorscheme retrobox
endtry

" --- Core UI & Editing UX ---------------------------------------------------
set number relativenumber
set cursorline
set signcolumn=yes
set hidden
set mouse=a
set clipboard=unnamed
set scrolloff=8 sidescrolloff=8
set nowrap
set splitright splitbelow
set updatetime=250
set ttimeoutlen=10
set belloff=all
set showmatch matchtime=2
set showcmd
set noshowmode
set laststatus=2
set confirm
set autoread
set backspace=indent,eol,start
set nrformats-=octal
set formatoptions+=j
set diffopt+=vertical
set completeopt=menuone,noselect,popup

set list
set listchars=tab:»\ ,trail:·,nbsp:␣,extends:›,precedes:‹
set fillchars=vert:│,eob:\ 

" --- Indentation Defaults ---------------------------------------------------
set expandtab
set tabstop=4 shiftwidth=4 softtabstop=4
set autoindent smartindent

" --- Search -----------------------------------------------------------------
set ignorecase smartcase
set incsearch hlsearch

" --- Native Navigation, Ripgrep & Wildmenu PUM ------------------------------
set path+=**
set wildmenu
set wildoptions=pum
set wildmode=longest:full,full
set wildignore+=*/.git/*,*/node_modules/*,*/.venv/*,*/__pycache__/*,*/dist/*,*/build/*,*.o,*.pyc,*/.DS_Store

if executable('rg')
  set grepprg=rg\ --vimgrep\ --smart-case\ --hidden\ --glob\ '!.git'
  set grepformat=%f:%l:%c:%m
endif

let g:netrw_banner = 0
let g:netrw_liststyle = 3
let g:netrw_winsize = 25

" --- Plugin Options (GitGutter, fzf.vim, Lexima) ----------------------------
let g:lexima_accept_pum_with_enter = 0
inoremap <expr> <Tab>   pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

let g:gitgutter_map_keys = 0
let g:gitgutter_sign_added = '▎'
let g:gitgutter_sign_modified = '▎'
let g:gitgutter_sign_removed = '▁'
let g:gitgutter_sign_removed_first_line = '▔'
let g:gitgutter_sign_modified_removed = '▎'

let g:fzf_layout = { 'window': { 'width': 0.9, 'height': 0.85 } }
let g:fzf_preview_window = ['right:55%', 'ctrl-/']

" --- LSP Configuration (yegappan/lsp — Vim 9 native) ------------------------
function! s:SetupLsp() abort
  call LspOptionsSet(#{
        \ autoComplete: v:true,
        \ autoHighlightDiags: v:true,
        \ autoPopulateDiags: v:false,
        \ completionMatcher: 'fuzzy',
        \ completionMatcherValue: 1,
        \ diagSignErrorText: '✘',
        \ diagSignWarningText: '▲',
        \ diagSignInfoText: '»',
        \ diagSignHintText: '⚑',
        \ echoSignature: v:false,
        \ highlightDiagInline: v:true,
        \ hoverInPreview: v:false,
        \ ignoreMissingServer: v:true,
        \ popupBorder: v:true,
        \ popupBorderHighlight: 'Title',
        \ popupBorderHighlightPeek: 'Special',
        \ semanticHighlight: v:true,
        \ showDiagInBalloon: v:true,
        \ showDiagInPopup: v:true,
        \ showDiagOnStatusLine: v:true,
        \ showDiagWithSign: v:true,
        \ showDiagWithVirtualText: v:false,
        \ showSignature: v:true,
        \ showSignatureDocs: v:true,
        \ usePopupInCodeAction: v:true,
        \ useQuickfixForLocations: v:true,
        \ })

  let l:servers = []
  if executable('clangd')
    call add(l:servers, #{
          \ name: 'clangd',
          \ filetype: ['c', 'cpp'],
          \ path: exepath('clangd'),
          \ args: ['--background-index', '--clang-tidy'],
          \ })
  endif
  if executable('basedpyright-langserver')
    call add(l:servers, #{
          \ name: 'basedpyright',
          \ filetype: ['python'],
          \ path: exepath('basedpyright-langserver'),
          \ args: ['--stdio'],
          \ })
  endif
  if executable('ruff')
    call add(l:servers, #{
          \ name: 'ruff',
          \ filetype: ['python'],
          \ path: exepath('ruff'),
          \ args: ['server'],
          \ })
  endif
  if executable('typescript-language-server')
    call add(l:servers, #{
          \ name: 'typescript-language-server',
          \ filetype: ['javascript', 'javascriptreact', 'typescript', 'typescriptreact'],
          \ path: exepath('typescript-language-server'),
          \ args: ['--stdio'],
          \ })
  endif
  if !empty(l:servers)
    call LspAddServer(l:servers)
  endif
endfunction

function! s:SetupLspKeymaps() abort
  nnoremap <buffer><silent> gd         :LspGotoDefinition<CR>
  nnoremap <buffer><silent> gD         :LspGotoDeclaration<CR>
  nnoremap <buffer><silent> gy         :LspGotoTypeDef<CR>
  nnoremap <buffer><silent> gi         :LspGotoImpl<CR>
  nnoremap <buffer><silent> gr         :LspShowReferences<CR>
  nnoremap <buffer><silent> K          :LspHover<CR>
  nnoremap <buffer><silent> <leader>rn :LspRename<CR>
  nnoremap <buffer><silent> <leader>ca :LspCodeAction<CR>
  nnoremap <buffer><silent> <leader>cf :LspFormat<CR>
  nnoremap <buffer><silent> <leader>ds :LspDocumentSymbol<CR>
  nnoremap <buffer><silent> <leader>d  :LspDiagCurrent<CR>
  nnoremap <buffer><silent> [d         :LspDiagPrev<CR>
  nnoremap <buffer><silent> ]d         :LspDiagNext<CR>
endfunction

augroup vim_lsp
  autocmd!
  autocmd User LspSetup call <SID>SetupLsp()
  autocmd User LspAttached call <SID>SetupLspKeymaps()
augroup END

" --- Zero-Plugin Statusline -------------------------------------------------
function! StatusMode() abort
  let l:m = mode(1)
  if l:m ==# 'n' || l:m ==# 'no' | return 'NORMAL'  | endif
  if l:m =~# '^i'              | return 'INSERT'  | endif
  if l:m ==# 'v'               | return 'VISUAL'  | endif
  if l:m ==# 'V'               | return 'V-LINE'  | endif
  if l:m ==# "\<C-v>"          | return 'V-BLOCK' | endif
  if l:m =~# '^R'              | return 'REPLACE' | endif
  if l:m ==# 'c'               | return 'COMMAND' | endif
  if l:m ==# 't'               | return 'TERM'    | endif
  return toupper(l:m)
endfunction

set statusline=
set statusline+=%1*\ %{StatusMode()}\ %*
set statusline+=%2*\ %<%f\ %*
set statusline+=%3*%m%r%h%w%*
set statusline+=%2*%=
set statusline+=\ %{&filetype!=''?&filetype:'text'}\ \|\ %{&fileencoding!=''?&fileencoding:&encoding}\ \|\ %{&fileformat}\ %*
set statusline+=%4*\ %l:%c\ (%p%%)\ %*

" --- Helpers ----------------------------------------------------------------
function! s:ToggleTheme() abort
  let &background = (&background ==# 'dark') ? 'light' : 'dark'
  try
    colorscheme catppuccin
  catch /^Vim\%((\a\+)\)\=:E185/
    silent! colorscheme retrobox
  endtry
  redraw!
  echom (&background ==# 'dark') ? 'Theme: Catppuccin Mocha (dark)' : 'Theme: Catppuccin Latte (light)'
endfunction

function! s:StripTrailingWhitespace() abort
  if !&modifiable || &readonly
    echohl WarningMsg | echom 'Buffer is read-only' | echohl None
    return
  endif
  let l:view = winsaveview()
  let l:save_search = @/
  try
    keeppatterns %s/\s\+$//e
  finally
    let @/ = l:save_search
    call winrestview(l:view)
  endtry
  echom 'Trimmed trailing whitespace'
endfunction

" --- Key Mappings -----------------------------------------------------------
let mapleader = " "

" Files, Buffers & Workspace
nnoremap <leader>w :w<CR>
nnoremap <leader>q :q<CR>
nnoremap <leader>h :nohlsearch<CR>
nnoremap <silent> <leader>bg :call <SID>ToggleTheme()<CR>
nnoremap <silent> <leader>e  :Lexplore<CR>
nnoremap <silent> <leader>t  :botright terminal ++rows=12<CR>
tnoremap <Esc><Esc> <C-\><C-n>

" Fuzzy Finding (fzf.vim with native fallbacks)
nnoremap <silent> <leader>ff :if exists(':Files') \| Files \| else \| call feedkeys(':find ', 'n') \| endif<CR>
nnoremap <silent> <leader>fg :if exists(':Rg') \| Rg \| else \| call feedkeys(':silent grep! ', 'n') \| endif<CR>
nnoremap <silent> <leader>fb :if exists(':Buffers') \| Buffers \| else \| ls \| call feedkeys(':b ', 'n') \| endif<CR>
nnoremap <silent> <leader>fr :History<CR>
nnoremap <silent> <leader>fc :Commits<CR>
nnoremap <silent> <leader>fl :BLines<CR>

" Git (Fugitive + GitGutter)
nnoremap <silent> <leader>gs :Git<CR>
nnoremap <silent> <leader>gb :Git blame<CR>
nnoremap <silent> <leader>gd :Gvdiffsplit<CR>
nmap     <silent> ]c <Plug>(GitGutterNextHunk)
nmap     <silent> [c <Plug>(GitGutterPrevHunk)
nmap     <silent> <leader>hp <Plug>(GitGutterPreviewHunk)
nmap     <silent> <leader>hs <Plug>(GitGutterStageHunk)
nmap     <silent> <leader>hu <Plug>(GitGutterUndoHunk)

" Buffers, Quickfix & Utilities
nnoremap <silent> [b :bprevious<CR>
nnoremap <silent> ]b :bnext<CR>
nnoremap <silent> [q :cprevious<CR>
nnoremap <silent> ]q :cnext<CR>
nnoremap <silent> <leader>c :let &colorcolumn = empty(&colorcolumn) ? '100' : ''<CR>
nnoremap <silent> <leader>s :call <SID>StripTrailingWhitespace()<CR>
nnoremap <silent> <leader>r :source $MYVIMRC<CR>:echom 'Reloaded ~/.vimrc'<CR>

" Splits & Ergonomic Edits
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

vnoremap J :m '>+1<CR>gv=gv
vnoremap K :m '<-2<CR>gv=gv
vnoremap < <gv
vnoremap > >gv
xnoremap <leader>p "_dP
nnoremap Y y$
nnoremap n nzzzv
nnoremap N Nzzzv

" --- Autocmds (Hybrid Numbers, Active Cursorline & Per-Filetype Rules) ------
augroup dev_ui
  autocmd!
  autocmd WinEnter,FocusGained,InsertLeave * if &number && &buftype ==# '' | setlocal relativenumber | endif
  autocmd WinLeave,FocusLost,InsertEnter   * if &number | setlocal norelativenumber | endif
  autocmd WinEnter * setlocal cursorline
  autocmd WinLeave * setlocal nocursorline
  autocmd FocusGained,BufEnter,CursorHold * if getcmdwintype() ==# '' | silent! checktime | endif
  autocmd BufReadPost * if &filetype !~# '^git\%(commit\|rebase\)$' && line("'\"") > 1 && line("'\"") <= line("$") | exe "normal! g`\"" | endif
augroup END

augroup dev_filetypes
  autocmd!
  autocmd FileType javascript,typescript,json,yaml,html,css,lua,sh,zsh,vim,markdown setlocal tabstop=2 shiftwidth=2 softtabstop=2
  autocmd FileType python setlocal tabstop=4 shiftwidth=4 softtabstop=4 expandtab
  autocmd FileType c,cpp setlocal tabstop=4 shiftwidth=4 softtabstop=4 cindent
  autocmd FileType make setlocal noexpandtab tabstop=4 shiftwidth=4
  autocmd FileType gitcommit setlocal spell textwidth=72 colorcolumn=72
  autocmd FileType markdown,text setlocal wrap linebreak spell
  autocmd QuickFixCmdPost [^l]* cwindow
augroup END
