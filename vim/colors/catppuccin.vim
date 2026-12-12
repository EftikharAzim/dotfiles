" ============================================================================
" Catppuccin (Mocha dark / Latte light) — zero-plugin truecolor + 256-color
" Supports: `set background=dark` (Mocha) and `set background=light` (Latte)
" ============================================================================

highlight clear
if exists('syntax_on')
  syntax reset
endif

let g:colors_name = 'catppuccin'

let s:none = ['NONE', 'NONE']

if &background ==# 'light'
  " Catppuccin Latte
  let s:p = {
        \ 'rosewater': ['#dc8a78', '174'],
        \ 'flamingo':  ['#dd7878', '167'],
        \ 'pink':      ['#ea76cb', '170'],
        \ 'mauve':     ['#8839ef', '93'],
        \ 'red':       ['#d20f39', '160'],
        \ 'maroon':    ['#e64553', '167'],
        \ 'peach':     ['#fe640b', '202'],
        \ 'yellow':    ['#df8e1d', '172'],
        \ 'green':     ['#40a02b', '34'],
        \ 'teal':      ['#179299', '30'],
        \ 'sky':       ['#04a5e5', '38'],
        \ 'sapphire':  ['#209fb5', '31'],
        \ 'blue':      ['#1e66f5', '27'],
        \ 'lavender':  ['#7287fd', '69'],
        \ 'text':      ['#4c4f69', '239'],
        \ 'subtext1':  ['#5c5f77', '240'],
        \ 'subtext0':  ['#6c6f85', '242'],
        \ 'overlay2':  ['#7c7f93', '243'],
        \ 'overlay1':  ['#8c8fa1', '245'],
        \ 'overlay0':  ['#9ca0b0', '246'],
        \ 'surface2':  ['#acb0be', '248'],
        \ 'surface1':  ['#bcc0cc', '250'],
        \ 'surface0':  ['#ccd0da', '252'],
        \ 'base':      ['#eff1f5', '255'],
        \ 'mantle':    ['#e6e9ef', '254'],
        \ 'crust':     ['#dce0e8', '253'],
        \ 'diff_add':  ['#d5e8d4', '194'],
        \ 'diff_chg':  ['#d7e2f5', '189'],
        \ 'diff_del':  ['#f3d3da', '224'],
        \ 'diff_txt':  ['#b7ccf0', '153'],
        \ 'search_bg': ['#c4d8e8', '153'],
        \ 'match_bg':  ['#c9cdd8', '250'],
        \ }

  let g:terminal_ansi_colors = [
        \ '#5c5f77', '#d20f39', '#40a02b', '#df8e1d',
        \ '#1e66f5', '#ea76cb', '#179299', '#acb0be',
        \ '#6c6f85', '#de293e', '#49af3d', '#eea02d',
        \ '#456eff', '#fe85d8', '#2d9fa8', '#bcc0cc',
        \ ]
else
  " Catppuccin Mocha
  let s:p = {
        \ 'rosewater': ['#f5e0dc', '224'],
        \ 'flamingo':  ['#f2cdcd', '224'],
        \ 'pink':      ['#f5c2e7', '218'],
        \ 'mauve':     ['#cba6f7', '183'],
        \ 'red':       ['#f38ba8', '211'],
        \ 'maroon':    ['#eba0ac', '211'],
        \ 'peach':     ['#fab387', '216'],
        \ 'yellow':    ['#f9e2af', '223'],
        \ 'green':     ['#a6e3a1', '151'],
        \ 'teal':      ['#94e2d5', '116'],
        \ 'sky':       ['#89dceb', '117'],
        \ 'sapphire':  ['#74c7ec', '111'],
        \ 'blue':      ['#89b4fa', '111'],
        \ 'lavender':  ['#b4befe', '147'],
        \ 'text':      ['#cdd6f4', '189'],
        \ 'subtext1':  ['#bac2de', '146'],
        \ 'subtext0':  ['#a6adc8', '146'],
        \ 'overlay2':  ['#9399b2', '246'],
        \ 'overlay1':  ['#7f849c', '244'],
        \ 'overlay0':  ['#6c7086', '242'],
        \ 'surface2':  ['#585b70', '240'],
        \ 'surface1':  ['#45475a', '238'],
        \ 'surface0':  ['#313244', '236'],
        \ 'base':      ['#1e1e2e', '234'],
        \ 'mantle':    ['#181825', '233'],
        \ 'crust':     ['#11111b', '232'],
        \ 'diff_add':  ['#2a3b36', '22'],
        \ 'diff_chg':  ['#263147', '17'],
        \ 'diff_del':  ['#3c2535', '52'],
        \ 'diff_txt':  ['#364a6e', '24'],
        \ 'search_bg': ['#3e5767', '24'],
        \ 'match_bg':  ['#45475a', '238'],
        \ }

  let g:terminal_ansi_colors = [
        \ '#45475a', '#f38ba8', '#a6e3a1', '#f9e2af',
        \ '#89b4fa', '#f5c2e7', '#94e2d5', '#bac2de',
        \ '#585b70', '#f38ba8', '#a6e3a1', '#f9e2af',
        \ '#89b4fa', '#f5c2e7', '#94e2d5', '#a6adc8',
        \ ]
endif

function! s:hi(group, fg, bg, attr, ...) abort
  let l:cterm_attr = substitute(a:attr, 'undercurl', 'underline', 'g')
  let l:sp = a:0 > 0 ? a:1 : 'NONE'
  execute 'hi ' . a:group
        \ . ' guifg=' . a:fg[0] . ' guibg=' . a:bg[0]
        \ . ' ctermfg=' . a:fg[1] . ' ctermbg=' . a:bg[1]
        \ . ' gui=' . a:attr . ' cterm=' . l:cterm_attr
        \ . ' guisp=' . l:sp
endfunction

" ── Editor UI ────────────────────────────────────────────────────────────────
call s:hi('Normal',       s:p.text,     s:p.base,     'NONE')
call s:hi('NormalNC',     s:p.text,     s:p.base,     'NONE')
call s:hi('EndOfBuffer',  s:p.surface1, s:p.base,     'NONE')
call s:hi('NonText',      s:p.surface2, s:none,       'NONE')
call s:hi('SpecialKey',   s:p.surface2, s:none,       'NONE')
call s:hi('Whitespace',   s:p.surface1, s:none,       'NONE')

call s:hi('LineNr',       s:p.surface2, s:none,       'NONE')
call s:hi('CursorLineNr', s:p.lavender, s:none,       'bold')
call s:hi('CursorLine',   s:none,       s:p.mantle,   'NONE')
call s:hi('CursorColumn', s:none,       s:p.mantle,   'NONE')
call s:hi('ColorColumn',  s:none,       s:p.surface0, 'NONE')
call s:hi('SignColumn',   s:p.surface2, s:p.base,     'NONE')
call s:hi('FoldColumn',   s:p.overlay0, s:p.base,     'NONE')
call s:hi('Folded',       s:p.blue,     s:p.surface0, 'NONE')

call s:hi('VertSplit',    s:p.surface0, s:p.base,     'NONE')
call s:hi('WinSeparator', s:p.surface0, s:p.base,     'NONE')
call s:hi('StatusLine',   s:p.text,     s:p.mantle,   'NONE')
call s:hi('StatusLineNC', s:p.overlay0, s:p.crust,    'NONE')
call s:hi('TabLine',      s:p.subtext0, s:p.mantle,   'NONE')
call s:hi('TabLineFill',  s:none,       s:p.crust,    'NONE')
call s:hi('TabLineSel',   s:p.crust,    s:p.blue,     'bold')
call s:hi('WildMenu',     s:p.crust,    s:p.blue,     'bold')

call s:hi('Pmenu',        s:p.subtext1, s:p.mantle,   'NONE')
call s:hi('PmenuSel',     s:p.crust,    s:p.blue,     'bold')
call s:hi('PmenuSbar',    s:none,       s:p.surface0, 'NONE')
call s:hi('PmenuThumb',   s:none,       s:p.overlay0, 'NONE')

call s:hi('Visual',       s:none,       s:p.surface1, 'NONE')
call s:hi('VisualNOS',    s:none,       s:p.surface1, 'NONE')
call s:hi('Search',       s:p.text,     s:p.search_bg,'NONE')
call s:hi('CurSearch',    s:p.crust,    s:p.peach,    'bold')
call s:hi('IncSearch',    s:p.crust,    s:p.peach,    'bold')
call s:hi('MatchParen',   s:p.peach,    s:p.match_bg, 'bold')
call s:hi('QuickFixLine', s:p.text,     s:p.surface1, 'bold')

call s:hi('Title',        s:p.blue,     s:none,       'bold')
call s:hi('Directory',    s:p.blue,     s:none,       'NONE')
call s:hi('ErrorMsg',     s:p.red,      s:none,       'bold')
call s:hi('WarningMsg',   s:p.yellow,   s:none,       'bold')
call s:hi('MoreMsg',      s:p.green,    s:none,       'NONE')
call s:hi('ModeMsg',      s:p.lavender, s:none,       'bold')
call s:hi('Question',     s:p.blue,     s:none,       'NONE')
call s:hi('Conceal',      s:p.overlay1, s:none,       'NONE')

" ── Statusline Accent Groups (User1..User4) ──────────────────────────────────
call s:hi('User1',        s:p.crust,    s:p.blue,     'bold')
call s:hi('User2',        s:p.text,     s:p.surface0, 'NONE')
call s:hi('User3',        s:p.peach,    s:p.surface0, 'bold')
call s:hi('User4',        s:p.crust,    s:p.lavender, 'bold')

" ── Syntax ───────────────────────────────────────────────────────────────────
call s:hi('Comment',        s:p.overlay2, s:none,     'italic')
call s:hi('Constant',       s:p.peach,    s:none,     'NONE')
call s:hi('String',         s:p.green,    s:none,     'NONE')
call s:hi('Character',      s:p.teal,     s:none,     'NONE')
call s:hi('Number',         s:p.peach,    s:none,     'NONE')
call s:hi('Boolean',        s:p.peach,    s:none,     'NONE')
call s:hi('Float',          s:p.peach,    s:none,     'NONE')

call s:hi('Identifier',     s:p.flamingo, s:none,     'NONE')
call s:hi('Function',       s:p.blue,     s:none,     'NONE')

call s:hi('Statement',      s:p.mauve,    s:none,     'NONE')
call s:hi('Conditional',    s:p.mauve,    s:none,     'NONE')
call s:hi('Repeat',         s:p.mauve,    s:none,     'NONE')
call s:hi('Label',          s:p.sapphire, s:none,     'NONE')
call s:hi('Operator',       s:p.sky,      s:none,     'NONE')
call s:hi('Keyword',        s:p.mauve,    s:none,     'NONE')
call s:hi('Exception',      s:p.mauve,    s:none,     'NONE')

call s:hi('PreProc',        s:p.pink,     s:none,     'NONE')
call s:hi('Include',        s:p.pink,     s:none,     'NONE')
call s:hi('Define',         s:p.pink,     s:none,     'NONE')
call s:hi('Macro',          s:p.pink,     s:none,     'NONE')
call s:hi('PreCondit',      s:p.pink,     s:none,     'NONE')

call s:hi('Type',           s:p.yellow,   s:none,     'NONE')
call s:hi('StorageClass',   s:p.yellow,   s:none,     'NONE')
call s:hi('Structure',      s:p.yellow,   s:none,     'NONE')
call s:hi('Typedef',        s:p.yellow,   s:none,     'NONE')

call s:hi('Special',        s:p.pink,     s:none,     'NONE')
call s:hi('SpecialChar',    s:p.pink,     s:none,     'NONE')
call s:hi('Tag',            s:p.pink,     s:none,     'NONE')
call s:hi('Delimiter',      s:p.overlay2, s:none,     'NONE')
call s:hi('SpecialComment', s:p.overlay2, s:none,     'italic')
call s:hi('Debug',          s:p.red,      s:none,     'NONE')

call s:hi('Underlined',     s:p.sky,      s:none,     'underline')
call s:hi('Ignore',         s:p.overlay0, s:none,     'NONE')
call s:hi('Error',          s:p.red,      s:none,     'bold')
call s:hi('Todo',           s:p.crust,    s:p.yellow, 'bold')

" ── Diff & Git ───────────────────────────────────────────────────────────────
call s:hi('DiffAdd',               s:none,      s:p.diff_add, 'NONE')
call s:hi('DiffChange',            s:none,      s:p.diff_chg, 'NONE')
call s:hi('DiffDelete',            s:p.red,     s:p.diff_del, 'NONE')
call s:hi('DiffText',              s:p.text,    s:p.diff_txt, 'bold')

call s:hi('diffAdded',             s:p.green,   s:none, 'NONE')
call s:hi('diffRemoved',           s:p.red,     s:none, 'NONE')
call s:hi('diffChanged',           s:p.blue,    s:none, 'NONE')
call s:hi('diffFile',              s:p.blue,    s:none, 'bold')
call s:hi('diffLine',              s:p.teal,    s:none, 'NONE')
call s:hi('gitcommitSummary',      s:p.text,    s:none, 'NONE')
call s:hi('gitcommitOverflow',     s:p.red,     s:none, 'NONE')
call s:hi('gitcommitComment',      s:p.overlay2,s:none, 'italic')
call s:hi('gitcommitSelectedFile', s:p.green,   s:none, 'NONE')
call s:hi('gitcommitDiscardedFile',s:p.red,     s:none, 'NONE')

" ── Spell ────────────────────────────────────────────────────────────────────
call s:hi('SpellBad',   s:none, s:none, 'undercurl', s:p.red[0])
call s:hi('SpellCap',   s:none, s:none, 'undercurl', s:p.yellow[0])
call s:hi('SpellLocal', s:none, s:none, 'undercurl', s:p.blue[0])
call s:hi('SpellRare',  s:none, s:none, 'undercurl', s:p.teal[0])

" ── Language Polish (Python, C/C++, JSON, Markdown) ──────────────────────────
call s:hi('pythonBuiltin',           s:p.peach,  s:none, 'NONE')
call s:hi('pythonDecorator',         s:p.pink,   s:none, 'NONE')
call s:hi('pythonDecoratorName',     s:p.pink,   s:none, 'NONE')
call s:hi('cType',                   s:p.yellow, s:none, 'NONE')
call s:hi('cppType',                 s:p.yellow, s:none, 'NONE')
call s:hi('cppStatement',            s:p.mauve,  s:none, 'NONE')
call s:hi('jsonKeyword',             s:p.blue,   s:none, 'NONE')
call s:hi('markdownHeadingDelimiter',s:p.red,    s:none, 'bold')
call s:hi('markdownH1',              s:p.red,    s:none, 'bold')
call s:hi('markdownH2',              s:p.peach,  s:none, 'bold')
call s:hi('markdownH3',              s:p.yellow, s:none, 'bold')
call s:hi('markdownCode',            s:p.green,  s:none, 'NONE')
call s:hi('markdownCodeBlock',       s:p.green,  s:none, 'NONE')
call s:hi('markdownLinkText',        s:p.blue,   s:none, 'NONE')
call s:hi('markdownUrl',             s:p.teal,   s:none, 'underline')

" ── GitGutter & LSP Diagnostics / Hints ──────────────────────────────────────
call s:hi('GitGutterAdd',              s:p.green,    s:none, 'NONE')
call s:hi('GitGutterChange',           s:p.yellow,   s:none, 'NONE')
call s:hi('GitGutterDelete',           s:p.red,      s:none, 'NONE')
call s:hi('GitGutterChangeDelete',     s:p.peach,    s:none, 'NONE')

call s:hi('LspDiagSignErrorText',      s:p.red,      s:none, 'bold')
call s:hi('LspDiagSignWarningText',    s:p.yellow,   s:none, 'bold')
call s:hi('LspDiagSignInfoText',       s:p.sky,      s:none, 'NONE')
call s:hi('LspDiagSignHintText',       s:p.teal,     s:none, 'NONE')

call s:hi('LspDiagVirtualTextError',   s:p.red,      s:none, 'italic')
call s:hi('LspDiagVirtualTextWarning', s:p.yellow,   s:none, 'italic')
call s:hi('LspDiagVirtualTextInfo',    s:p.sky,      s:none, 'italic')
call s:hi('LspDiagVirtualTextHint',    s:p.teal,     s:none, 'italic')

call s:hi('LspDiagInlineError',        s:none,       s:none, 'undercurl', s:p.red[0])
call s:hi('LspDiagInlineWarning',      s:none,       s:none, 'undercurl', s:p.yellow[0])
call s:hi('LspDiagInlineInfo',         s:none,       s:none, 'undercurl', s:p.sky[0])
call s:hi('LspDiagInlineHint',         s:none,       s:none, 'undercurl', s:p.teal[0])

call s:hi('LspInlayHintsParam',        s:p.overlay0, s:none, 'italic')
call s:hi('LspInlayHintsType',         s:p.overlay0, s:none, 'italic')
call s:hi('LspSigActiveParameter',     s:p.peach,    s:none, 'bold')

call s:hi('TextYankPost',              s:p.crust,    s:p.yellow, 'NONE')
call s:hi('HighlightedyankRegion',     s:p.crust,    s:p.yellow, 'NONE')

hi! link CurSearch IncSearch
hi! link StatusLineTerm StatusLine
hi! link StatusLineTermNC StatusLineNC
hi! link CursorLineFold FoldColumn
hi! link CursorLineSign FoldColumn

delfunction s:hi
unlet s:p s:none
