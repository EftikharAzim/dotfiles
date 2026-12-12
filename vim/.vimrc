" ============================================================
" ~/.vimrc — fast, zero-plugin Vim configuration
" ============================================================

set nocompatible
syntax on
filetype plugin indent on

set number relativenumber
set cursorline
set hidden
set mouse=a
set clipboard=unnamed
set encoding=utf-8
set scrolloff=8
set nowrap
set splitright splitbelow
set updatetime=250
set ttimeoutlen=10
set belloff=all
set termguicolors
set background=light
silent! colorscheme morning

" Indentation
set expandtab
set tabstop=4 shiftwidth=4 softtabstop=4
set autoindent smartindent

" Search
set ignorecase smartcase
set incsearch hlsearch

" Persistent undo & viminfo in XDG_STATE_HOME (keeps $HOME clean)
set noswapfile nobackup nowritebackup
set undofile
let s:vim_state = empty($XDG_STATE_HOME) ? expand('~/.local/state/vim') : $XDG_STATE_HOME . '/vim'
if !isdirectory(s:vim_state . '/undo')
  call mkdir(s:vim_state . '/undo', 'p')
endif
let &undodir = s:vim_state . '/undo'
let &viminfofile = s:vim_state . '/viminfo'

" Completion
set wildmenu
set wildmode=longest:full,full
set wildignore+=*/.git/*,*/node_modules/*,*/dist/*,*.o,*.pyc,*/.DS_Store

" Key mappings
let mapleader = " "
nnoremap <leader>w :w<CR>
nnoremap <leader>q :q<CR>
nnoremap <leader>h :nohlsearch<CR>
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
vnoremap J :m '>+1<CR>gv=gv
vnoremap K :m '<-2<CR>gv=gv
vnoremap < <gv
vnoremap > >gv
nnoremap n nzzzv
nnoremap N Nzzzv

" Return to last edit position on file open
autocmd BufReadPost * if line("'\"") > 1 && line("'\"") <= line("$") | exe "normal! g`\"" | endif
