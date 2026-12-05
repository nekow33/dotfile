-- ~/.config/nvim/init.lua
-- 目标：功能与 ~/.vimrc 等价，不逐行移植。
-- 阶段 1：基础选项 + rime 输入法（已验：daemon/分派器/全角括号展开）
-- 阶段 2：配色 + 状态栏 + LSP + 补全 + 诊断

local opt = vim.opt
local fn  = vim.fn
local api = vim.api

------------------------------------------------------------------ 基础选项
opt.number = true
opt.hidden = true
opt.writebackup = false
opt.swapfile = false
-- undo：Neovim 的 undo 文件格式与 Vim **不兼容**，共用 ~/.vim/undo 会报
-- E824: Incompatible undo file。这里改用 Neovim 自己的 state 目录，
-- Vim 那边继续用 ~/.vim/undo，两边互不干扰。
local undodir = fn.stdpath('state') .. '/undo'
fn.mkdir(undodir, 'p')
opt.undofile = true
opt.undodir = undodir
opt.undolevels = 10000
opt.history = 2000
opt.joinspaces = false
opt.backspace = 'indent,eol,start'
opt.whichwrap:append('<,>,h,l,[,]')
opt.virtualedit = 'block'
opt.startofline = false
opt.switchbuf = 'uselast'
opt.nrformats = 'hex'
opt.confirm = true
opt.updatetime = 300
opt.scrolloff = 5
opt.modelines = 0
opt.signcolumn = 'yes'
opt.termguicolors = true
opt.laststatus = 2

------------------------------------------------------------------ 中文 / 补全
opt.pumheight = 10
-- fuzzy = 允许跳过字符的模糊匹配（打 adof 也能命中 addr_of）
-- nosort = 关键：只开 fuzzy 会让 Neovim 用模糊打分**覆盖**服务器的 sortText 排序
--          （completion.lua:471），「文件里已有的 add」就被挤走；
--          加上 nosort 后保留模糊匹配、但顺序仍按 sortText 升序。
--          nosort 还顺带保证 rime 候选窗的顺序不被重排（它的高亮同步依赖原始顺序）。
opt.completeopt = 'menuone,noinsert,noselect,fuzzy,nosort,popup'
opt.formatoptions:append('mM')
opt.ambiwidth = 'single'
opt.fillchars = 'eob:~,fold:·,vert:│'
opt.synmaxcol = 500
opt.showbreak = '↪'
vim.g.mapleader = ' '

-- 富文本类：折行显示 + markdown/org 的标记隐藏（gitcommit 不隐藏）
api.nvim_create_autocmd('FileType', {
  pattern = { 'markdown', 'markdown.gfm', 'org', 'gitcommit' },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.list = false
    if vim.bo.filetype ~= 'gitcommit' then
      vim.opt_local.conceallevel = 2
      vim.opt_local.concealcursor = 'nc'
    end
  end,
})

------------------------------------------------------------------ 配色（doom-tomorrow-night）
-- 调色板：从 ~/.vimrc 的 s:p 转录（终端 256 色近似值只用于 Vim，这里只用真彩色）
local P = {
  base4         = '#3f4040',
  base5         = '#5c5e5e',
  bg            = '#1d1f21',
  bg_alt        = '#161719',
  bg_hi         = '#2b2e30',
  blue          = '#81a2be',
  cyan          = '#8abeb7',
  doc           = '#6f7170',
  faint         = '#5c6370',
  fg            = '#c5c8c6',
  fg_alt        = '#767876',
  green         = '#b5bd68',
  grey          = '#5a5b5a',
  magenta       = '#c9b4cf',
  md_bold       = '#dfdfdf',
  md_code_bg    = '#21242b',
  md_code_fg    = '#a9a1e1',
  md_h1         = '#51afef',
  md_h2         = '#c678dd',
  md_h3         = '#98be65',
  md_h4         = '#d19a66',
  md_h5         = '#56b6c2',
  md_h6         = '#e5c07b',
  md_italic     = '#c8c8c8',
  md_link       = '#51afef',
  md_url        = '#56b6c2',
  modeline      = '#0f1011',
  orange        = '#de935f',
  red           = '#cc6666',
  sel           = '#373b41',
  violet        = '#b294bb',
  yellow        = '#f0c674',
}

-- 高亮：{ 组名列表, 前景, 背景, 属性, 特殊色 }，空串 = 不设，颜色名取自上面调色板。
-- 同一套配色的多个组建合并成一行（202 组 → 92 行），来源是 ~/.vimrc 的 s:hi()。
local HL = {
  { { 'Normal', 'NormalNC', 'MsgArea', 'Terminal' }, 'fg', 'bg' },
  { { 'NonText', 'EndOfBuffer', 'SpecialKey', 'Whitespace', 'SignColumn', 'VertSplit', 'WinSeparator', 'MsgSeparator' }, 'base4', 'bg' },
  { { 'Cursor', 'lCursor', 'TermCursor' }, 'bg', 'fg' },
  { { 'CursorLine', 'CursorLineSign', 'CursorLineFold', 'CursorColumn', 'debugPC' }, '', 'bg_hi' },
  { { 'LineNr', 'FoldColumn' }, 'grey', 'bg' },
  { { 'LineNrAbove', 'LineNrBelow' }, 'base5', 'bg' },
  { { 'CursorLineNr' }, 'yellow', '', 'bold' },
  { { 'Folded' }, 'grey', 'bg_alt', 'italic' },
  { { 'Visual', 'VisualNOS' }, 'fg', 'sel' },
  { { 'MatchParen', 'CurSearch', 'EcJumpLabel' }, 'bg', 'orange', 'bold' },
  { { 'Search' }, 'bg', 'yellow' },
  { { 'IncSearch' }, 'bg', 'orange' },
  { { 'QuickFixLine' }, '', 'bg_hi', 'bold' },
  { { 'Directory', 'diffFile', 'Function', 'markdownIdDeclaration' }, 'blue', '' },
  { { 'Title' }, 'blue', '', 'bold' },
  { { 'Removed', 'Error', 'ErrorMsg', 'LspDiagSignErrorText' }, 'red', 'bg' },
  { { 'Added', 'Question', 'MoreMsg' }, 'green', 'bg' },
  { { 'Changed', 'WarningMsg', 'LspDiagSignWarningText' }, 'yellow', 'bg' },
  { { 'PmenuShadow' }, 'bg', 'bg' },
  { { 'Underlined' }, 'blue', '', 'underline' },
  { { 'Conceal' }, 'faint', 'bg' },
  { { 'Ignore' }, '', '' },
  { { 'Todo', 'EcModeCommand' }, 'bg', 'yellow', 'bold' },
  { { 'SpellBad', 'LspDiagInlineError' }, '', '', 'undercurl', '#cc6666' },
  { { 'SpellCap' }, '', '', 'undercurl', '#de935f' },
  { { 'StatusLine', 'StatusLineTerm' }, 'fg', 'modeline' },
  { { 'StatusLineNC', 'StatusLineTermNC' }, 'base5', 'modeline' },
  { { 'TabLine', 'EcPercent', 'PmenuExtra' }, 'grey', 'bg_alt' },
  { { 'TabLineFill', 'ToolbarLine', 'ColorColumn' }, '', 'bg_alt' },
  { { 'TabLineSel' }, 'fg', 'bg_hi', 'bold' },
  { { 'EcModeNormal', 'PmenuSel' }, 'bg', 'blue', 'bold' },
  { { 'EcModeInsert' }, 'bg', 'green', 'bold' },
  { { 'EcModeVisual' }, 'bg', 'violet', 'bold' },
  { { 'EcModeReplace' }, 'bg', 'red', 'bold' },
  { { 'EcModeTerminal' }, 'bg', 'cyan', 'bold' },
  { { 'EcModified', 'LspSigActiveParameter' }, 'orange', '', 'bold' },
  { { 'EcReadOnly', 'diffRemoved', 'diffOldFile', 'Identifier', 'Tag' }, 'red', '' },
  { { 'EcFileName', 'NormalFloat', 'ToolbarButton', 'Pmenu' }, 'fg', 'bg_alt' },
  { { 'EcFileType', 'PmenuMatch', 'EcDiagInfo', 'PmenuKind', 'LspDiagVirtualTextInfo' }, 'cyan', 'bg_alt' },
  { { 'EcPosition', 'EcDiagWarn', 'DiffChange', 'LspDiagVirtualTextWarning' }, 'yellow', 'bg_alt' },
  { { 'EcEncoding', 'WinBarNC' }, 'base5', 'bg_alt' },
  { { 'EcImState' }, 'violet', 'bg_alt', 'bold' },
  { { 'FloatBorder', 'PmenuBorder' }, 'base4', 'bg_alt' },
  { { 'FloatTitle' }, 'blue', 'bg_alt', 'bold' },
  { { 'FloatFooter', 'ComplMatchIns', 'LspInlayHintsType', 'LspInlayHintsParam' }, 'faint', 'bg_alt' },
  { { 'PmenuKindSel', 'PmenuExtraSel', 'WildMenu' }, 'bg', 'blue' },
  { { 'PmenuMatchSel' }, 'cyan', 'blue' },
  { { 'ModeMsg' }, 'fg', 'bg', 'bold' },
  { { 'WinBar' }, 'fg', 'bg_alt', 'bold' },
  { { 'Substitute' }, 'bg', 'red' },
  { { 'EcLspProgress' }, 'yellow', 'bg_alt', 'bold' },
  { { 'EcDiagError', 'DiffDelete', 'LspDiagVirtualTextError', 'debugBreakpoint' }, 'red', 'bg_alt' },
  { { 'PmenuSbar' }, '', 'base4' },
  { { 'PmenuThumb' }, '', 'grey' },
  { { 'DiffAdd' }, 'green', 'bg_alt' },
  { { 'DiffText' }, 'orange', 'bg_hi', 'bold' },
  { { 'diffAdded', 'diffNewFile', 'String', 'Character' }, 'green', '' },
  { { 'diffChanged', 'Type', 'StorageClass', 'Structure', 'Typedef' }, 'yellow', '' },
  { { 'diffLine', 'Special', 'SpecialChar', 'markdownEscape', 'markdownId' }, 'cyan', '' },
  { { 'diffIndexLine', 'Statement', 'Conditional', 'Repeat', 'Keyword', 'Exception', 'PreProc', 'Include', 'Define', 'Macro', 'PreCondit' }, 'violet', '' },
  { { 'diffSubname' }, 'grey', '' },
  { { 'fugitiveHeading' }, 'violet', '', 'bold' },
  { { 'LspDiagSignInfoText' }, 'cyan', 'bg' },
  { { 'LspDiagSignHintText' }, 'blue', 'bg' },
  { { 'LspDiagInlineWarning' }, '', '', 'undercurl', '#f0c674' },
  { { 'LspDiagInlineInfo' }, '', '', 'undercurl', '#8abeb7' },
  { { 'LspDiagInlineHint' }, '', '', 'undercurl', '#81a2be' },
  { { 'LspDiagVirtualTextHint' }, 'blue', 'bg_alt' },
  { { 'LspTextRef', 'LspReadRef' }, '', 'sel' },
  { { 'LspWriteRef' }, '', 'sel', 'underline' },
  { { 'Comment' }, 'grey', '', 'italic' },
  { { 'Constant', 'Number', 'Boolean', 'Float', 'Label', 'Debug' }, 'orange', '' },
  { { 'Operator', 'Delimiter' }, 'fg', '' },
  { { 'SpecialComment' }, 'doc', '' },
  { { 'rustDocComment' }, 'doc', '', 'italic' },
  { { 'markdownCode' }, 'md_code_fg', 'md_code_bg' },
  { { 'markdownCodeBlock' }, '', 'md_code_bg' },
  { { 'markdownCodeDelimiter' }, 'faint', 'md_code_bg' },
  { { 'markdownH1', 'htmlH1' }, 'md_h1', '', 'bold' },
  { { 'markdownH2', 'htmlH2' }, 'md_h2', '', 'bold' },
  { { 'markdownH3', 'htmlH3' }, 'md_h3', '', 'bold' },
  { { 'markdownH4', 'htmlH4' }, 'md_h4', '', 'bold' },
  { { 'markdownH5', 'htmlH5' }, 'md_h5', '', 'bold' },
  { { 'markdownH6', 'htmlH6' }, 'md_h6', '', 'bold' },
  { { 'markdownHeadingDelimiter', 'markdownHeadingRule', 'markdownLinkTextDelimiter', 'markdownLinkDelimiter', 'markdownRule', 'markdownBoldDelimiter', 'markdownItalicDelimiter', 'markdownH1Delimiter', 'markdownH2Delimiter', 'markdownH3Delimiter' }, 'faint', '' },
  { { 'markdownBold' }, 'md_bold', '', 'bold' },
  { { 'markdownItalic' }, 'md_italic', '', 'italic' },
  { { 'markdownBoldItalic' }, 'md_bold', '', 'bold,italic' },
  { { 'markdownLinkText' }, 'md_link', '' },
  { { 'markdownUrl', 'markdownAutolink' }, 'md_url', '', 'underline' },
  { { 'markdownListMarker', 'markdownOrderedListMarker' }, 'md_h3', '' },
  { { 'markdownBlockquote' }, 'faint', '', 'italic' },
}

for _, d in ipairs(HL) do
  local spec = {}
  if d[2] ~= '' then spec.fg = P[d[2]] end
  if d[3] ~= '' then spec.bg = P[d[3]] end
  if d[4] and d[4] ~= '' then
    for a in d[4]:gmatch('%a+') do
      if a ~= 'NONE' then spec[a:lower()] = true end
    end
  end
  if d[5] then spec.sp = d[5] end
  for _, name in ipairs(d[1]) do
    pcall(vim.api.nvim_set_hl, 0, name, spec)
  end
end

------------------------------------------------------------------ 输入法（rime.vim）
vim.g.im_user_data_dir   = fn.expand('~/.local/share/rime-ice')
vim.g.im_shared_data_dir = '/usr/share/rime-data'
vim.g.im_rime_bin        = fn.expand('~/.vim/plugged/rime.vim/cpp/build/rime-query')
vim.g.im_pumheight       = 10
vim.g.im_idle_exit_ms    = 0
vim.g.im_status_lmap_text = '接'
vim.g.im_status_imap_text = '直'
-- 输入法默认关闭（见下方 VimEnter 段的说明），只有按 <A-o> 启动 rime 才会接管按键。
-- 启动后默认中文：ascii_mode 在 daemon 连上时（im#state#init）设一次，
-- 这里显式设 0，避免共享 daemon 残留上一次会话的英文状态。
vim.g.im_option_ascii_mode = 0
opt.runtimepath:append(fn.expand('~/.vim/plugged/rime.vim'))

function _G.EcBracketCr()
  local line = fn.getline('.')
  local b = fn.col('.') - 1
  if b <= 0 or b >= #line then return '\r' end
  local c = fn.charidx(line, b)
  if c <= 0 or c >= fn.strchars(line) then return '\r' end
  local pairs = { ['('] = ')', ['['] = ']', ['{'] = '}', ['（'] = '）', ['［'] = '］', ['｛'] = '｝' }
  local prev = fn.strcharpart(line, c - 1, 1)
  local nxt  = fn.strcharpart(line, c, 1)
  if pairs[prev] ~= nxt then return '\r' end
  return '\r\15O'
end

-- ⚠ 不要用 exists('*im#state#composing') 判断：autoload 函数在首次调用前
-- exists() 返回 0，会导致这里永远认为"不在拼字"。
local function composing()
  if vim.g.loaded_im_nvim ~= 1 then return false end
  return fn['im#state#composing']() == 1
end
local function key(s) return api.nvim_replace_termcodes(s, true, true, true) end

function _G.EcImCr()
  if composing() then return fn['im#keymap#cr']() end
  if fn.pumvisible() == 1 then return key('<C-y>') end
  return _G.EcBracketCr()
end

function _G.EcImCtrlL()
  if composing() then return fn['im#keymap#special']('c-l') end
  return key('<Right>')
end

api.nvim_create_autocmd('User', {
  pattern = 'RimeKeymapSetup',
  callback = function()
    vim.cmd([[lnoremap <buffer><expr> <CR> v:lua.EcImCr()]])
    vim.cmd([[lnoremap <buffer><expr> <C-l> v:lua.EcImCtrlL()]])
  end,
})

------------------------------------------------------------------ 插入态映射
vim.keymap.set('i', '<C-h>', '<Left>',  { desc = '左移' })
vim.keymap.set('i', '<C-l>', '<Right>', { desc = '右移' })
for _, k in ipairs({ 'j', 'k', 'n', 'p' }) do
  local fwd = (k == 'j' or k == 'n')
  vim.keymap.set('i', '<C-' .. k .. '>', function()
    if fn.pumvisible() == 1 then return key(fwd and '<C-n>' or '<C-p>') end
    return key(fwd and '<Down>' or '<Up>')
  end, { expr = true, desc = fwd and '下移/下一个候选' or '上移/上一个候选' })
end
vim.keymap.set('i', '<C-Space>', '<C-x><C-o>', { desc = '手动补全' })

------------------------------------------------------------------ LSP
local nice = fn.executable('/usr/sbin/nice') == 1 and '/usr/sbin/nice' or nil
local function cmd(bin, args)
  if nice then
    local c = { nice, '-n', '10', bin }
    for _, a in ipairs(args or {}) do c[#c + 1] = a end
    return c
  end
  local c = { bin }
  for _, a in ipairs(args or {}) do c[#c + 1] = a end
  return c
end

vim.lsp.config('rust_analyzer', {
  cmd = cmd('rust-analyzer'),
  filetypes = { 'rust' },
  root_markers = { 'Cargo.toml', 'rust-project.json', '.git' },
})
vim.lsp.config('clangd', {
  cmd = cmd('/usr/bin/clangd', { '--background-index' }),
  filetypes = { 'c', 'cpp' },
  root_markers = { 'compile_commands.json', 'CMakeLists.txt', 'Makefile', '.git' },
})
vim.lsp.enable({ 'rust_analyzer', 'clangd' })

-- 诊断**不在代码里画任何东西**（不虚拟文字、不虚拟行、不符号列、不 undercurl），
-- 只在光标移到有问题的行时，把内容回显到底部的消息区（对齐原 Vim 的 showDiagOnStatusLine）。
-- 状态栏的 E/W 计数由 lualine 的 diagnostics 组件提供。
vim.diagnostic.config({
  virtual_text = false,
  virtual_lines = false,
  signs = false,
  underline = false,
  severity_sort = true,
  update_in_insert = false,
})

local EC_SEV  = { 'E', 'W', 'I', 'H' }
local EC_HL   = { 'DiagnosticError', 'DiagnosticWarn', 'DiagnosticInfo', 'DiagnosticHint' }
local ec_last_echo = nil

local function ec_echo_diag()
  local noread = vim.bo.buftype ~= '' and vim.bo.buftype ~= 'acwrite'
  if noread then return end
  local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
  local ds = vim.diagnostic.get(0, { lnum = lnum })
  if #ds == 0 then
    if ec_last_echo ~= nil then
      ec_last_echo = nil
      pcall(vim.api.nvim_echo, { { '' } }, false, {})
    end
    return
  end
  table.sort(ds, function(a, b) return (a.severity or 4) < (b.severity or 4) end)
  local d = ds[1]
  local msg = string.format('[%s] %s', EC_SEV[d.severity] or '?',
    (tostring(d.message or ''):gsub('%s+', ' ')))
  if #ds > 1 then msg = msg .. string.format('   (+%d)', #ds - 1) end
  if #msg > 240 then msg = msg:sub(1, 240) .. '…' end
  local key = lnum .. '|' .. msg
  if key == ec_last_echo then return end
  ec_last_echo = key
  pcall(vim.api.nvim_echo, { { msg, EC_HL[d.severity] or 'DiagnosticInfo' } }, false, {})
end

api.nvim_create_autocmd({ 'CursorMoved', 'CursorHold', 'InsertLeave', 'BufEnter', 'DiagnosticChanged' }, {
  callback = ec_echo_diag,
  desc = '把当前行诊断回显到消息区',
})

api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local buf = ev.buf
    local function m(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { buffer = buf, desc = desc }) end
    vim.bo[buf].omnifunc = 'v:lua.vim.lsp.omnifunc'          -- 让 <C-x><C-o> 走 LSP
    -- autotrigger 关掉：rime 接管输入时 InsertCharPre 不触发，自动补全统一由
    -- 文末 TextChangedI 的 ec_lsp_autotrigger 负责，避免两条路径重复触发。
    vim.lsp.completion.enable(true, ev.data.client_id, buf, { autotrigger = false })
    pcall(function() vim.bo[buf].tagfunc = 'v:lua.vim.lsp.tagfunc' end)   -- <C-]> 跳定义
    pcall(function() vim.bo[buf].formatexpr = 'v:lua.vim.lsp.formatexpr(#{timeout_ms=2000})' end)
    pcall(function() vim.lsp.inlay_hint.enable(true, { bufnr = buf }) end)
    m('K',          vim.lsp.buf.hover,           'hover')
    m('<leader>ld', vim.lsp.buf.definition,      '定义')
    m('<leader>lD', vim.lsp.buf.declaration,     '声明')
    m('<leader>li', vim.lsp.buf.implementation,  '实现')
    m('<leader>lt', vim.lsp.buf.type_definition, '类型定义')
    m('<leader>lr', vim.lsp.buf.references,      '引用')
    m('<leader>lh', vim.lsp.buf.hover,           '悬停')
    m('<leader>lR', vim.lsp.buf.rename,          '重命名')
    m('<leader>la', vim.lsp.buf.code_action,     '代码动作')
    m('<leader>lf', function() vim.lsp.buf.format({ async = true }) end, '格式化')
    m('<leader>lo', function()
      vim.lsp.buf.code_action({ context = { only = { 'source.organizeImports' } } })
    end, '整理 import')
    m('<leader>le', function() vim.diagnostic.open_float() end,         '诊断详情')
    m('<leader>ln', function() vim.diagnostic.jump({ count = 1 }) end,  '下一条诊断')
    m('<leader>lN', function() vim.diagnostic.jump({ count = -1 }) end, '上一条诊断')
  end,
})------------------------------------------------------------------ 插件（复用 ~/.vim/plugged，无需联网）
local plugged = fn.expand('~/.vim/plugged')
local reuse = {
  -- 仍复用的 Vimscript 插件（无更优 Neovim 替代）
  'vim-repeat', 'undotree', 'vim-visual-multi', 'vim-expand-region',
  'NrrwRgn', 'vim-fugitive',
}
for _, d in ipairs(reuse) do
  if fn.isdirectory(plugged .. '/' .. d) == 1 then
    opt.runtimepath:append(plugged .. '/' .. d)
  end
end
vim.cmd('packadd! matchit')
vim.cmd('packadd nohlsearch')

-- 大文件降级：>8MB 关掉 treesitter / 语法 / undo
api.nvim_create_autocmd('BufReadPost', {
  callback = function(ev)
    local size = fn.getfsize(ev.file)
    if size <= 0 then size = fn.line2byte(fn.line('$') + 1) end
    if size <= 8 * 1024 * 1024 then return end
    vim.b.ec_bigfile = true
    vim.opt_local.undofile = false
    vim.opt_local.list = false
    vim.opt_local.cursorline = false
    vim.opt_local.foldmethod = 'manual'
    vim.opt_local.syntax = ''
    pcall(vim.treesitter.stop, ev.buf)
    vim.opt_local.synmaxcol = 200
  end,
})
------------------------------------------------------------------ 保住 completeopt（同 Vim 侧修复）
-- rime.vim 的 im#opt#use_im() 在 daemon 就绪时会把它压成 menuone,noinsert。
-- 移除 noselect 是**故意的**：候选窗是 complete() 画的，靠 <Down> 次数同步高亮，
-- 带 noselect 会让「高亮第 N 个、上屏第 N+1 个」。
local EC_COMPLETEOPT = vim.o.completeopt:gsub('noselect', ''):gsub('%,,', ','):gsub('^,', ''):gsub(',$', '')
-- rime 默认关闭后，插件的 use_im() 不会再改写 completeopt，这里直接设成去 noselect 的版本，
-- 保证「rime 开 / 关」两种情况下 LSP 补全的首项都是选中的。
vim.opt.completeopt = EC_COMPLETEOPT
-- 注意：init.lua 在插件之前执行，我们的自动命令注册得比插件早，
-- 直接设会被插件的 use_im() 再盖一次；所以用 vim.schedule 推迟到事件链末尾。
vim.g.ec_completeopt = EC_COMPLETEOPT
-- 事件里设会被插件的异步路径再盖掉（实测 OptionSet 都抓不到），
-- 所以改成进插入模式时校正一次：那时所有异步初始化都已结束。
api.nvim_create_autocmd('InsertEnter', {
  callback = function()
    if vim.g.loaded_im_nvim == 1 and vim.fn['im#state#get']().started == 1 then
      if vim.o.completeopt ~= EC_COMPLETEOPT then
        vim.opt.completeopt = EC_COMPLETEOPT
      end
    end
  end,
})
------------------------------------------------------------------ 输入法：默认关闭，按需启动
-- 这里**刻意不做** VimEnter 自动启动。关了之后：
--   · im_daemon_autostart = 0 → 连 rime daemon 都不拉起，纯原生英文输入
--   · state.started = 0 → iminsert 保持 0，rime 的 lmap 不生效
--   · im#status() 返回空串，状态栏那一格自动消失
-- 按 <A-o>（im#toggle）启动 → daemon 连上 → im#on_ready() → 默认中文；
-- 再按一次 im#stop() → 回到原生英文。中英切换完全由 rime 开关控制。
vim.g.im_daemon_autostart = 0
------------------------------------------------------------------ which-key
-- 插件：folke/which-key.nvim，装在 ~/.config/nvim/pack/plugins/start（原生 pack，无插件管理器）
vim.o.timeoutlen = 400            -- 对齐 Vim 里的 timeoutlen

local wk_ok, wk = pcall(require, 'which-key')
if wk_ok then
  wk.setup({
    delay = 0,                    -- 对齐原配置的 g:which_key_timeout = 0
    icons = { breadcrumb = '', separator = ' > ' },
    win = { border = 'rounded', padding = { 0, 1 } },
    layout = { spacing = 2, align = 'left' },
    show_help = true,
    show_keys = true,
  })

  -- 分组名：叶子键的描述直接写在各自 vim.keymap.set 的 desc 里，
  -- 这里只登记「前缀键」的名字（原 g:which_key_map 的 name 字段）。
  local wk_groups = {
    f = '+file',      b = '+buffer',  w = '+window', s = '+search',
    y = '+clipboard', g = '+git',     l = '+lsp',    d = '+dirvish',
    e = '+terminal',  n = '+narrow',  h = '+help',   j = '+jump',
    m = '+motion',    x = '+region',  r = '+reload', q = '+quit',
  }
  for k, name in pairs(wk_groups) do
    wk.add({ { '<Space>' .. k, group = name, mode = 'n' } })
  end
end
------------------------------------------------------------------ 插件层（第一批：替代旧 Vimscript 实现）
-- 已替代：vim-commentary → Comment.nvim；lexima → nvim-autopairs；
--         neoformat → conform.nvim；手写状态栏 → lualine.nvim；
--         无 → tree-sitter 高亮；无 → gitsigns
local function has_mod(m) return pcall(require, m) end

-- 1) tree-sitter：语法高亮 + 缩进
local ts_ok, ts = has_mod('nvim-treesitter')
if ts_ok then
  local want = { 'rust', 'cpp', 'go', 'bash', 'json', 'toml', 'yaml', 'python' }
  local missing = {}
  for _, lang in ipairs(want) do
    if not pcall(vim.treesitter.language.add, lang) then missing[#missing + 1] = lang end
  end
  if #missing > 0 and fn.executable('tree-sitter') == 1 then
    vim.schedule(function()
      pcall(ts.install, missing)
      vim.notify('tree-sitter parser 正在安装: ' .. table.concat(missing, ', '), vim.log.levels.INFO)
    end)
  end
  api.nvim_create_autocmd('FileType', {
    callback = function(ev)
      local lang = vim.treesitter.language.get_lang(vim.bo[ev.buf].filetype) or vim.bo[ev.buf].filetype
      if not pcall(vim.treesitter.language.add, lang) then return end
      pcall(vim.treesitter.start, ev.buf, lang)
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end,
  })
end

-- 2) lualine：状态栏（替代手写 EcStl）
if has_mod('lualine') then
  local function im()
    if vim.g.loaded_im_nvim ~= 1 then return '' end
    local ok, s = pcall(function() return vim.fn['IM_Status']() end)
    return ok and s or ''
  end
  local theme = {
    normal   = { a = { bg = P.blue,   fg = P.bg, gui = 'bold' }, b = { bg = P.bg_alt, fg = P.fg }, c = { bg = P.bg_alt, fg = P.fg_alt } },
    insert   = { a = { bg = P.green,  fg = P.bg, gui = 'bold' }, b = { bg = P.bg_alt, fg = P.fg }, c = { bg = P.bg_alt, fg = P.fg_alt } },
    visual   = { a = { bg = P.violet, fg = P.bg, gui = 'bold' }, b = { bg = P.bg_alt, fg = P.fg }, c = { bg = P.bg_alt, fg = P.fg_alt } },
    replace  = { a = { bg = P.red,    fg = P.bg, gui = 'bold' }, b = { bg = P.bg_alt, fg = P.fg }, c = { bg = P.bg_alt, fg = P.fg_alt } },
    command  = { a = { bg = P.yellow, fg = P.bg, gui = 'bold' }, b = { bg = P.bg_alt, fg = P.fg }, c = { bg = P.bg_alt, fg = P.fg_alt } },
    inactive = { a = { bg = P.modeline, fg = P.base5 }, b = { bg = P.modeline, fg = P.base5 }, c = { bg = P.modeline, fg = P.base5 } },
  }
  require('lualine').setup({
    options = {
      theme = theme, globalstatus = false,
      section_separators = '', component_separators = '│',
      refresh = { statusline = 200 },
    },
    sections = {
      lualine_a = { 'mode' },
      lualine_b = { { im, color = { fg = P.violet, gui = 'bold' } },
                    { 'filename', path = 0, symbols = { modified = ' ●', readonly = ' RO ' } } },
      lualine_c = { 'diagnostics', { function() return vim.lsp.status() end } },
      lualine_x = { 'filetype', { 'encoding', fmt = string.upper } },
      lualine_y = { 'location' },
      lualine_z = { 'progress' },
    },
    inactive_sections = { lualine_a = {}, lualine_b = { 'filename' }, lualine_c = {}, lualine_x = {}, lualine_y = {}, lualine_z = {} },
  })
end

-- 3) gitsigns：git 改动标记
if has_mod('gitsigns') then
  require('gitsigns').setup({
    signs = {
      add = { text = '│' }, change = { text = '│' }, delete = { text = '‾' },
      topdelete = { text = '‾' }, changedelete = { text = '~' }, untracked = { text = '┆' },
    },
    current_line_blame = false,
  })
end

-- 4) Comment.nvim：替代 vim-commentary（gcc / gc{motion} / 可视 gc 照旧）
if has_mod('Comment') then
  require('Comment').setup({})
  vim.keymap.set('n', '<Space>c', function()
    require('Comment.api').toggle.linewise.current()
  end, { desc = 'comment', silent = true })
  vim.keymap.set('x', '<Space>c', function()
    local esc = vim.api.nvim_replace_termcodes('<Esc>', true, false, true)
    vim.api.nvim_feedkeys(esc, 'x', false)
    require('Comment.api').toggle.linewise(vim.fn.visualmode())
  end, { desc = 'comment', silent = true })
end

-- 5) nvim-autopairs：替代 lexima（只保留 ( [ { " ' 这 6 对，与原配置一致）
local np_ok, npairs = has_mod('nvim-autopairs')
if np_ok then
  npairs.setup({
    check_ts = false,             -- 原配置不依赖语法
    enable_check_bracket_line = false,   -- 原配置去掉了 space 规则
    fast_wrap = {},
    disable_filetype = { 'TelescopePrompt', 'vim', 'fzf' },
  })
  pcall(npairs.remove_rule, '`')  -- 原配置明确去掉反引号
end

-- 6) conform.nvim：替代 neoformat（保存时格式化）
-- 总开关：:let g:ec_autoformat = 0 可临时关掉保存格式化
vim.g.ec_autoformat = vim.g.ec_autoformat ~= nil and vim.g.ec_autoformat or 1
if has_mod('conform') then
  require('conform').setup({
    formatters_by_ft = {
      rust = { 'rustfmt' }, c = { 'clang-format' }, cpp = { 'clang-format' },
      go = { 'gofmt' }, lua = { 'stylua' }, python = { 'black' }, json = { 'jq' },
      sh = { 'shfmt' }, markdown = {},
    },
    format_on_save = function()
      if vim.g.ec_autoformat == 0 then return nil end
      return { timeout_ms = 2000, lsp_format = 'never' }
    end,
  })
end
------------------------------------------------------------------ 插件层（第二批）
-- fzf.vim → fzf-lua；dirvish → oil.nvim；floaterm → toggleterm；
-- easymotion → flash.nvim；oscyank + 自定义 EcClip* → Neovim 原生 clipboard

-- 1) 剪贴板：接 WSL 的 Windows 剪贴板（替代 vim-oscyank 与整层 EcClip*）
if vim.env.WSL_DISTRO_NAME then
  local ps = { 'powershell.exe', '-NoLogo', '-NoProfile', '-Command',
               '[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-Clipboard -Raw' }
  vim.g.clipboard = {
    name = 'WSL-Clipboard',
    copy  = { ['+'] = { 'clip.exe' }, ['*'] = { 'clip.exe' } },
    paste = { ['+'] = ps, ['*'] = ps },
    cache_enabled = 1,
  }
  vim.opt.clipboard = 'unnamed,unnamedplus'
end

-- 2) fzf-lua
if has_mod('fzf-lua') then
  require('fzf-lua').setup({ 'default', keymap = { fzf = { ['ctrl-n'] = 'down', ['ctrl-p'] = 'up' } } })
end

-- 3) oil.nvim
if has_mod('oil') then
  require('oil').setup({
    default_file_explorer = false,
    view_options = { show_hidden = true },
    float = { padding = 2, max_width = 100, max_height = 30, border = 'rounded' },
    keymaps = { ['g?'] = { 'actions.show_help', mode = 'n', desc = '帮助' } },
  })
end

-- 4) toggleterm.nvim
if has_mod('toggleterm') then
  require('toggleterm').setup({
    size = 20, open_mapping = nil, shading_factor = 2,
    direction = 'horizontal', start_in_insert = true, close_on_exit = false,
    persist_size = true, persist_mode = false,
    winbar = { enabled = false }, shade_terminals = false,
  })
end

-- 5) flash.nvim
if has_mod('flash') then
  require('flash').setup({ modes = { search = { enabled = true }, char = { enabled = true } } })
end

-- 6) 插件键位：各 picker / 文件管理 / 终端 / 跳转的入口
local function ec_plugin_overrides()
  local m = vim.keymap.set
  local function fz(name) return function() pcall(function() require('fzf-lua')[name]() end) end end

  -- picker
  m('n', '<Space>ff', fz('files'),            { desc = 'find file' })
  m('n', '<Space>fr', fz('oldfiles'),         { desc = 'recent' })
  m('n', '<Space>bl', fz('buffers'),          { desc = 'buffer switch' })
  m('n', '<Space>ss', fz('blines'),           { desc = 'search buffer' })
  m('n', '<Space>sr', fz('live_grep'),        { desc = 'ripgrep project' })
  m('n', '<Space>sf', fz('lines'),            { desc = 'focus lines' })
  m('n', '<Space>sS', fz('lsp_document_symbols'), { desc = 'document symbols' })
  m('n', '<Space>ls', fz('lsp_live_workspace_symbols'), { desc = 'workspace symbols' })
  m('n', '<Space>jJ', fz('jumps'),            { desc = 'jump list' })
  m('n', '<Space>gs', fz('git_status'),       { desc = 'git status' })
  m('n', '<Space>gl', fz('git_commits'),      { desc = 'git log' })
  m('n', '<Space>gb', fz('git_bcommits'),     { desc = 'git blame' })

  -- 文件管理（oil）
  if pcall(require, 'oil') then
    m('n', '<Space>dd', function() require('oil').open(vim.fn.expand('%:p:h')) end, { desc = 'dirvish 当前文件目录' })
    m('n', '<Space>do', function() require('oil').open(vim.fn.getcwd()) end, { desc = 'dirvish 工作目录' })
  end

  -- 终端（toggleterm）
  if pcall(require, 'toggleterm') then
    m('n', '<Space>et', function() require('toggleterm').toggle() end, { silent = true, desc = 'toggle terminal' })
    m('n', '<Space>ee', function() vim.cmd('TermNew') end, { silent = true, desc = 'new terminal' })
    m('n', '<Space>ec', function()
      vim.ui.input({ prompt = '命令: ' }, function(input)
        if not input or input == '' then return end
        pcall(function() require('toggleterm').exec(input, nil, nil, {}) end)
      end)
    end, { silent = true, desc = 'run command' })
    m('n', '<Space>ek', function()
      for _, t in pairs(require('toggleterm.terminal').get_all(true) or {}) do pcall(function() t:close() end) end
    end, { silent = true, desc = 'close terminal' })
    m('n', '<Space>eK', function()
      for _, t in pairs(require('toggleterm.terminal').get_all(true) or {}) do pcall(function() t:close() end) end
    end, { silent = true, desc = 'close ALL terminals' })
  end

  -- 跳转（flash）
  if pcall(require, 'flash') then
    m({ 'n', 'x', 'o' }, '<Space>jj', function() require('flash').jump() end,       { desc = 'jump to char' })
    m({ 'n', 'x', 'o' }, '<Space>jw', function() require('flash').treesitter() end, { desc = 'jump to word' })
    m({ 'n', 'x', 'o' }, '<Space>jl', function() require('fzf-lua').lines() end,    { desc = 'jump to line' })
    -- easymotion 的 m* 组 → flash 的等价能力（跳词/节点/字符/匹配）
    local function fs(fn, opts)
      return function() pcall(function() require('flash')[fn](opts) end) end
    end
    m('n', '<Space>mw', fs('treesitter'),                   { desc = 'motion word（按语法节点）' })
    m('n', '<Space>me', fs('treesitter'),                   { desc = 'motion word end' })
    m('n', '<Space>mf', fs('jump', { search = { forward = true } }),  { desc = 'motion char' })
    m('n', '<Space>mF', fs('jump', { search = { forward = false } }), { desc = 'motion char back' })
    m('n', '<Space>mt', fs('jump', { search = { forward = true } }),  { desc = 'motion till' })
    m('n', '<Space>mT', fs('jump', { search = { forward = false } }), { desc = 'motion till back' })
    m('n', '<Space>ms', fs('jump'),                                   { desc = 'motion 2 chars' })
    m('n', '<Space>mn', fs('treesitter_search'),                       { desc = 'motion next match' })
    m('n', '<Space>mN', fs('treesitter_search', { search_up = true }),  { desc = 'motion prev match' })
    m('n', '<Space>mj', fs('jump', { search = { forward = true } }),   { desc = 'motion lines down' })
    m('n', '<Space>mk', fs('jump', { search = { forward = false } }),  { desc = 'motion lines up' })
  end

  -- 默认诊断只在消息区。这个键临时打开「代码内虚拟行」，方便定位时看全部
  local inline_diag = false
  m('n', '<Space>lv', function()
    inline_diag = not inline_diag
    vim.diagnostic.config({ virtual_lines = inline_diag })
    vim.notify('代码内诊断提示: ' .. (inline_diag and 'on' or 'off（改用消息区）'))
  end, { desc = '切换代码内诊断提示' })

  -- 剪贴板（原生 unnamedplus 已接管，映射保留手感）
  m('n', '<Space>yy', 'yy', { desc = 'copy line' })
  m('x', '<Space>yy', 'y',  { desc = 'copy selection' })
  m('n', '<Space>yp', 'p',  { desc = 'paste' })
  m('x', '<Space>yr', 'p',  { desc = 'replace selection' })

  -- M-x 命令面板（原来靠 VimEnter 里补一刀，现在直接在覆盖层定义）
  m('n', '<Space><Space>', fz('commands'), { desc = 'M-x 命令面板', silent = true })

  -- LSP 服务器列表（原本只有 legacy 的 EcLsp 命令里有）
  m('n', '<Space>lS', function()
    local names = {}
    for _, c in ipairs(vim.lsp.get_clients()) do names[#names + 1] = c.name end
    vim.notify(#names > 0 and table.concat(names, ', ') or '没有运行中的 LSP')
  end, { desc = 'show all servers' })

  -- 配置文件：改用 Neovim 的 init.lua
  local cfg = vim.fn.stdpath('config') .. '/init.lua'
  m('n', '<Space>ho', function() vim.cmd('edit ' .. cfg) end, { desc = 'open config' })
  m('n', '<Space>ro', function() vim.cmd('edit ' .. cfg) end, { desc = 'open config' })
  m('n', '<Space>hr', function() vim.cmd('source ' .. cfg) end, { desc = 'reload config' })
  m('n', '<Space>re', function() vim.cmd('source ' .. cfg) end, { desc = 'reload config' })
end
ec_plugin_overrides()
------------------------------------------------------------------ 终端的关闭方式（替代 floaterm 的双 Esc）
-- toggleterm 默认没有快捷键，且 open_mapping 我设成了 nil。
-- 这里还原你在 Vim 里的手感：
--   终端输入模式按 <Esc>  → 进入终端普通模式（不再往 shell 打字）
--   普通模式再按 <Esc> / q → 关闭浮窗（进程保留，下次 <Space>et 还是这个）
--   普通模式按 <Space>et   → 同样可切换关闭（全局映射在终端 buffer 里也生效）
if has_mod('toggleterm') then
  local function close_this(buf)
    local ok, tt = pcall(require, 'toggleterm.terminal')
    if ok then
      for _, t in pairs(tt.get_all(true) or {}) do
        if t.bufnr == buf then pcall(function() t:close() end); return end
      end
    end
    pcall(vim.cmd, 'close')
  end

  api.nvim_create_autocmd('FileType', {
    pattern = 'toggleterm',
    callback = function(ev)
      -- <Esc> 的终端模式映射由下面 TermEnter 统一处理（覆盖所有终端），这里只管关闭
      vim.keymap.set('n', '<Esc>', function() close_this(ev.buf) end, { buffer = ev.buf, desc = '关闭终端' })
      vim.keymap.set('n', 'q', function() close_this(ev.buf) end, { buffer = ev.buf, desc = '关闭终端' })
    end,
  })

  -- 其它终端（:terminal / :TermNew 等）也统一：<Esc> 离开输入模式
  api.nvim_create_autocmd('TermEnter', {
    callback = function(ev)
      vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]], { buffer = ev.buf, desc = '进入终端普通模式' })
    end,
  })
end
------------------------------------------------------------------ 补全剩余缺口

-- ② 文件类型设置（对齐 vimrc 的 FileType autocmd）
local ftg = api.nvim_create_augroup('ec_filetype', { clear = true })
local function ft(pats, cb)
  api.nvim_create_autocmd('FileType', { pattern = pats, group = ftg, callback = cb })
end
ft({ 'yaml', 'json', 'javascript', 'typescript', 'html', 'css', 'xml' }, function()
  vim.opt_local.tabstop = 2
  vim.opt_local.shiftwidth = 2
  vim.opt_local.softtabstop = 2
end)
ft({ 'rust', 'css', 'scss', 'less', 'sass', 'xml', 'html', 'vue', 'svelte' }, function()
  vim.opt_local.iskeyword:append('-')
end)
ft({ 'text', 'conf', 'dosini', 'gitconfig' }, function()
  vim.opt_local.commentstring = '# %s'
end)
ft('qf', function() vim.opt_local.wrap = false end)
ft({ 'c', 'cpp', 'cs', 'java', 'html', 'xml', 'xhtml', 'php', 'cshtml' }, function()
  pcall(vim.cmd, 'setlocal matchpairs+=<:>')
end)


-- ③ 补齐缺失的键位
local function k(s) return api.nvim_replace_termcodes(s, true, true, true) end
vim.keymap.set('i', '<C-a>', function()
  return fn.pumvisible() == 1 and k('<C-a>') or k('<Home>')
end, { expr = true, desc = '行首 / 菜单内 C-a' })
vim.keymap.set('i', '<C-e>', function()
  return fn.pumvisible() == 1 and k('<C-e>') or k('<End>')
end, { expr = true, desc = '行尾 / 菜单内 C-e' })
vim.keymap.set('i', '<C-y>', function()
  return fn.pumvisible() == 1 and k('<C-y>') or k('<C-r>"')
end, { expr = true, desc = '粘贴寄存器 / 接受候选' })
vim.keymap.set('n', '<A-j>', 'mz:m .+1<CR>`z==', { desc = '下移当前行' })
vim.keymap.set('n', '<A-k>', 'mz:m .-2<CR>`z==', { desc = '上移当前行' })
vim.keymap.set('i', '<A-j>', '<Esc>mz:m .+1<CR>`z==gi', { desc = '下移当前行' })
vim.keymap.set('i', '<A-k>', '<Esc>mz:m .-2<CR>`z==gi', { desc = '上移当前行' })
vim.keymap.set('v', '<A-j>', ":m '>+1<CR>gv=gv", { desc = '下移选区' })
vim.keymap.set('v', '<A-k>', ":m '<-2<CR>gv=gv", { desc = '上移选区' })
vim.keymap.set('n', '<C-s>', '/', { desc = '前向搜索' })

-- ④ M-x 命令面板：定义在下面 ec_plugin_overrides() 里（<Space><Space>）

-- ⑤ 剪贴板便利：命令行 <C-v> 粘贴、搜索里 <C-p> 粘贴
vim.keymap.set('c', '<C-v>', '<C-r>+', { desc = '粘贴系统剪贴板' })
vim.keymap.set('c', '<C-p>', function()
  local t = fn.getcmdtype()
  if t == '/' or t == '?' then return k('<C-r>+') end
  return k('<C-p>')
end, { expr = true, desc = '搜索时粘贴剪贴板' })


------------------------------------------------------------------ Rime 中英文切换（可靠入口）
-- 插入模式下 `;` 被 rime 的 lmap 拦截（lmap ; = im#keymap#char(';')），
-- 所以插件默认的 `;,` 在插入模式里不会触发。这里提供不被 lmap 覆盖的 Alt 组合键。
local function im_call(name)
  return function()
    if vim.g.loaded_im_nvim ~= 1 then return end
    pcall(function() vim.fn[name]() end)
    vim.cmd('redrawstatus')
  end
end
vim.keymap.set({ 'n', 'i' }, '<A-i>', im_call('im#engine#toggle_ascii_mode'),
  { desc = 'Rime 中/英切换' })
vim.keymap.set({ 'n', 'i' }, '<A-p>', im_call('im#engine#toggle_ascii_punct'),
  { desc = 'Rime 标点 全/半角' })
vim.keymap.set('n', '<A-o>', im_call('im#toggle'), { desc = 'Rime 输入法开关' })
------------------------------------------------------------------ LSP 自动补全触发（绕开 rime 拦键）
-- Neovim 内置的 vim.lsp.completion 靠 InsertCharPre 自动触发
-- （见 runtime/lua/vim/lsp/completion.lua:1176）。
-- 而 rime 接管输入时，字符走 lmap → <Cmd> → 插件 setline 写进 buffer，
-- **不会触发 InsertCharPre**，所以自动补全永远弹不出来。
-- 这里改用 TextChangedI（文本变了就会触发）自己调 vim.lsp.completion.get()。
local cmp_timer = nil
local function ec_lsp_autotrigger()
  -- 输入法正在拼字：候选窗是 rime 在用 pum，别抢
  if vim.g.loaded_im_nvim == 1 then
    local ok, composing = pcall(function() return vim.fn['im#state#composing']() end)
    if ok and composing == 1 then return end
  end
  if vim.fn.pumvisible() == 1 then return end
  if not (vim.lsp and vim.lsp.completion and vim.lsp.completion.get) then return end
  if #vim.lsp.get_clients({ bufnr = 0 }) == 0 then return end

  -- 只在前一个字符是「标识符字符 / . / : / > / (」时才触发，减少噪音
  local line = vim.fn.getline('.')
  local col = vim.fn.col('.') - 1
  if col <= 0 then return end
  local prev = vim.fn.strcharpart(line, vim.fn.charidx(line, col) - 1, 1)
  if prev == '' or prev:match('[%s\n]') then return end

  if cmp_timer then pcall(function() cmp_timer:stop(); cmp_timer:close() end) end
  cmp_timer = vim.uv.new_timer()
  cmp_timer:start(40, 0, vim.schedule_wrap(function()
    pcall(function() vim.lsp.completion.get() end)
  end))
end

api.nvim_create_autocmd('TextChangedI', {
  callback = ec_lsp_autotrigger,
  desc = 'LSP 自动补全（兼容 rime 拦键）',
})

------------------------------------------------------------------ 补全排序：前缀命中优先
-- 开了 fuzzy 之后，非前缀项也会进来（如 `thread_local` 能模糊匹配 `ad`），
-- 而它们的 sortText 可能比本地函数 `add` 更小 → 按 sortText 排时被顶到前面。
-- 这里给 nvim 的转换函数加一层后处理：**前缀命中的排前面**，同组内再按 sortText。
-- 这样打 `ad` 时 `add` 第一，同时模糊匹配能力保留（打 `aof` 仍能找到 addr_of）。
do
  local ok, comp = pcall(require, 'vim.lsp.completion')
  if ok and type(comp._lsp_to_complete_items) == 'function' then
    local orig = comp._lsp_to_complete_items
    comp._lsp_to_complete_items = function(result, prefix, ...)
      local items = orig(result, prefix, ...)
      if type(items) ~= 'table' or not prefix or prefix == '' then return items end
      local p = prefix:lower()
      local plen = #p
      local function key(it)
        local ci = it.user_data and it.user_data.nvim and it.user_data.nvim.lsp
          and it.user_data.nvim.lsp.completion_item or {}
        return (ci.sortText or ci.label or it.word or ''), (it.word or ''):lower()
      end
      table.sort(items, function(a, b)
        local ka, wa = key(a)
        local kb, wb = key(b)
        local ap = wa:sub(1, plen) == p
        local bp = wb:sub(1, plen) == p
        if ap ~= bp then return ap end           -- ① 前缀命中的永远优先
        if not ap then
          -- ② 都没有前缀命中（纯模糊匹配）→ 按模糊得分降序，最像的排前
          local sa, sb = a._fuzzy_score or 0, b._fuzzy_score or 0
          if sa ~= sb then return sa > sb end
        end
        -- ③ 同组内按服务器 sortText（rust-analyzer 的本地项会靠前）
        if ka ~= kb then return ka < kb end
        return wa < wb
      end)
      return items
    end
  end
end

------------------------------------------------------------------ 从 legacy.vim 合并进来的工具与映射
-- 这些是 ~/.vimrc 时代没有插件等价物的部分：buffer/window 关闭、undo-tree、
-- fugitive 入口，以及一批不需要改写的 <leader> 映射。
-- 描述直接写在 desc 里，which-key 会自己显示，不再需要 g:which_key_map 回填。

local function has_cmd(c) return fn.exists(':' .. c) > 0 end

-- 关掉「除当前 buffer 外」的所有 buffer。
-- ⚠ 'confirm' 开着时对未保存 buffer 直接 :bdelete 会逐个弹窗并等回答，
--   在映射里表现就是整个 Neovim 卡住 —— 所以遇到 modified 的一律跳过并报数。
local function ec_close_others()
  local cur, skip = api.nvim_get_current_buf(), 0
  for b = 1, fn.bufnr('$') do
    if b ~= cur and fn.buflisted(b) == 1 then
      local modified = false
      pcall(function() modified = vim.bo[b].modified end)
      if modified then
        skip = skip + 1
      else
        pcall(vim.cmd, 'silent! bdelete ' .. b)
      end
    end
  end
  if skip > 0 then
    vim.notify(string.format('%d 个 buffer 有未保存改动，已跳过（要强制关就自己 :bd!）', skip))
  end
end

local function ec_close_window()
  if #api.nvim_tabpage_list_wins(0) > 1 then
    vim.cmd('close')
  else
    vim.notify('只有一个窗口，忽略')
  end
end

local function ec_undo_tree()
  if has_cmd('UndotreeToggle') then
    vim.cmd('UndotreeToggle')
  elseif has_cmd('Undotree') then
    vim.cmd('Undotree')
  else
    vim.cmd('normal! g-')            -- 内置：撤销树导航
    pcall(vim.cmd, 'silent! undolist')
  end
end

-- 有 fugitive 用 :Git，没有就退回 shell 里的 git
local function ec_git(preferred, fallback) vim.cmd(has_cmd('Git') and preferred or fallback) end

local function km(lhs, rhs, desc)
  vim.keymap.set('n', lhs, rhs, { silent = true, desc = desc })
end

km('<Space>u',  ec_undo_tree, 'undo-tree')
km('<Space>U',  'g+',         'redo (later)')
km('<Space>A',  'ggVG',       'select-all')
km('<Space>fs', ':write<CR>', 'save')
km('<Space>fS', ':write!<CR>','save (force)')

km('<Space>bd', ':bdelete<CR>',   'close')
km('<Space>bn', ':bnext<CR>',     'next')
km('<Space>bp', ':bprevious<CR>', 'prev')
km('<Space>bc', ec_close_others,  'close others')

km('<Space>wh', '<C-w>h',         'left')
km('<Space>wj', '<C-w>j',         'down')
km('<Space>wk', '<C-w>k',         'up')
km('<Space>wl', '<C-w>l',         'right')
km('<Space>wd', ec_close_window,  'close')
km('<Space>w/', ':vsplit<CR>',             'vsplit')
km('<Space>w-', ':split<CR>',              'hsplit')
km('<Space>wo', ':only<CR>',               'only')
km('<Space>w=', '<C-w>=',                  'equalize')
km('<Space>w>', ':vertical resize +5<CR>', 'wider')
km('<Space>w<', ':vertical resize -5<CR>', 'narrower')

km('<Space>gd', function() ec_git('Git diff', 'terminal git diff') end,                   'diff')
km('<Space>gD', function() ec_git('Git diff --staged', 'terminal git diff --staged') end, 'diff staged')
km('<Space>gc', function() ec_git('Git commit', 'terminal git commit') end,               'commit')
km('<Space>gP', function() ec_git('Git push', 'terminal git push') end,                   'push')
km('<Space>gF', function() ec_git('Git pull', 'terminal git pull') end,                   'pull')

km('<Space>hk', ':map <Space><CR>', 'leader 绑定')
km('<Space>hb', ':map<CR>',         '全部绑定')
km('<Space>hf', ':command<CR>',     'commands')
km('<Space>hv', ':let<CR>',         'variables')
km('<Space>ht', ':help<CR>',        'help')
km('<Space>hm',
  ":echo 'filetype=' . &filetype . '  buftype=' . &buftype . '  syntax=' . (&syntax ==# '' ? 'off' : &syntax)<CR>",
  'mode info')
km('<Space>rl', ':edit!<CR>', 'reload file')

km('<Space>qq', ':quit<CR>',     'quit')
km('<Space>qQ', ':quit!<CR>',    'quit!')
km('<Space>qa', ':quitall<CR>',  'quit all')
km('<Space>qA', ':quitall!<CR>', 'quit all!')

-- 文本对象扩展（复用 vim-expand-region；<Plug> 在非递归映射里也会展开）
vim.keymap.set('n', '<Space>xx', 'viw<Plug>(expand_region_expand)', { silent = true, desc = 'expand region' })
vim.keymap.set('x', '<Space>xx', '<Plug>(expand_region_expand)',    { silent = true, desc = 'expand region' })
vim.keymap.set('x', '<Space>xX', '<Plug>(expand_region_shrink)',    { silent = true, desc = 'shrink region' })

-- NrrwRgn：窄窗编辑（可视模式摘选区、普通模式摘当前段落）
-- 插件默认会自己映射 <Leader>nr 到 <Plug>NrrwrgnDo，但普通模式下它只是挂好
-- opfunc 再等一个 motion（nrrw_rgn: "nmap <Leader>nr <Plug>NrrwrgnDo"）；
-- 原来的手感是"直接窄化当前段落"，所以关掉它的默认映射自己定义。
vim.g.nrrw_rgn_nomap_nr = 1
-- ⚠ 不能用 maparg('<Plug>NrrwrgnDo') 判断：init.lua 在插件之前执行，
-- 那时 <Plug> 还没注册（exists/maparg 都拿不到），判断会永远为假。
if fn.isdirectory(plugged .. '/NrrwRgn') == 1 then
  vim.keymap.set('x', '<Space>nr', ':NRV<CR>', { silent = true, desc = 'narrow 选区' })
  vim.keymap.set('n', '<Space>nr', ':normal! vip<CR>:NR<CR>', { silent = true, desc = 'narrow 当前段落' })
end

-- 补全导航：插件/输入法会抢 Tab，这里按 pum 状态分派
vim.keymap.set('i', '<Tab>', function()
  return fn.pumvisible() == 1 and key('<C-n>') or key('<Tab>')
end, { expr = true, desc = '补全下一项 / Tab' })
vim.keymap.set('i', '<S-Tab>', function()
  return fn.pumvisible() == 1 and key('<C-p>') or key('<S-Tab>')
end, { expr = true, desc = '补全上一项 / Shift-Tab' })

-- rime 就绪后恢复 completeopt（插件的 im#opt#use_im() 会压成 menuone,noinsert）
api.nvim_create_autocmd('User', {
  pattern = 'RimeIMReady',
  callback = function()
    if vim.g.ec_completeopt then vim.o.completeopt = vim.g.ec_completeopt end
  end,
  desc = 'rime 就绪后恢复 completeopt',
})