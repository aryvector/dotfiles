-- An editor that works like Code, in a terminal. `aryshell edit` starts it as NVIM_APPNAME=aryshell/code with this file, so a
-- Neovim of your own, with its settings and plugins, is not touched. Every key stands in lua/ary/keys.lua.
local here = vim.fs.dirname(vim.fs.normalize(vim.uv.fs_realpath(debug.getinfo(1, 'S').source:sub(2))))
vim.loader.enable()
vim.opt.runtimepath:prepend(here)
for _, name in ipairs { 'gzip', 'netrwPlugin', 'tarPlugin', 'zipPlugin', 'tutor_mode_plugin', 'spellfile_plugin', 'remote_plugins', 'matchit', 'nvim_dir_plugin' } do vim.g['loaded_' .. name] = 1 end
for _, name in ipairs { 'node', 'perl', 'python3', 'ruby' } do vim.g['loaded_' .. name .. '_provider'] = 0 end

local o = vim.o
-- typing: selections as in any other program, and the cursor may stand behind the last letter
o.keymodel, o.selectmode, o.selection, o.virtualedit = 'startsel,stopsel', 'mouse,key,cmd', 'exclusive', 'onemore'
o.whichwrap, o.backspace, o.timeoutlen = 'b,s,<,>,[,]', 'indent,eol,start', 400
o.guicursor = 'a:ver25,t:block-TermCursor'
o.mouse, o.mousemodel, o.mousemoveevent, o.mousescroll = 'a', 'popup_setpos', true, 'ver:3,hor:4'
o.expandtab, o.shiftwidth, o.tabstop, o.softtabstop, o.smartindent, o.shiftround = true, 4, 4, -1, true, true
o.ignorecase, o.smartcase, o.inccommand = true, false, ''
-- Drafts of what is not saved are kept by lua/ary/folders.lua
o.swapfile, o.undofile, o.hidden, o.autoread, o.confirm, o.modeline = false, false, true, true, false, false
o.fixendofline = false
-- the window
o.termguicolors, o.number, o.signcolumn, o.numberwidth = true, true, 'yes:1', 5
o.cursorline, o.cursorlineopt, o.wrap, o.linebreak, o.sidescroll, o.sidescrolloff, o.scrolloff = true, 'both', false, true, 1, 4, 0
o.laststatus, o.showtabline, o.cmdheight, o.showmode, o.ruler, o.showcmd = 3, 0, 0, false, false, false
o.splitright, o.splitbelow, o.equalalways, o.updatetime = true, true, false, 300
o.fillchars, o.listchars = 'eob: ,vert:│,horiz:─,fold: ,diff: ', 'tab:  ,nbsp:·'
o.shortmess, o.shadafile = 'filnxtToOFWIcCsSAqu', 'NONE'
o.messagesopt = 'hit-enter,history:500,timeout:5000'
o.pumheight, o.pumwidth, o.pummaxwidth = 12, 18, 60
o.completeopt = 'menuone,noinsert,fuzzy,popup'
o.title, o.titlestring = true, "%{v:lua.require'ary.tabs'.title()}"
o.clipboard = ''
vim.filetype.add { extension = { qml = 'qml', jsonc = 'jsonc' } }

require('ary.plugins').load()
for _, part in ipairs { 'colours', 'ui', 'tabs', 'status', 'edit', 'side', 'coding', 'notes', 'keys', 'folders' } do require('ary.' .. part).setup() end
-- Messages in a small window instead of a prompt that waits for Enter.
pcall(function() require('vim._core.ui2').enable { msg = { targets = 'msg' } } end)
