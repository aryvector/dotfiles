-- The line at the foot. Everything in it can be clicked.
local M = {}
local api, fn = vim.api, vim.fn
local tabs = require 'ary.tabs'
local NAMES = { python = 'Python', lua = 'Lua', sh = 'Shell', bash = 'Shell', fish = 'Fish', javascript = 'JavaScript', typescript = 'TypeScript', javascriptreact = 'JavaScript JSX', typescriptreact = 'TypeScript JSX', json = 'JSON', jsonc = 'JSON with comments', html = 'HTML', css = 'CSS', scss = 'SCSS', cpp = 'C++', c = 'C', cs = 'C#', qml = 'QML', yaml = 'YAML', toml = 'TOML', xml = 'XML', php = 'PHP', sql = 'SQL', [''] = 'Plain text', text = 'Plain text' }
function M.language(buf) local ft = vim.bo[buf].filetype; return NAMES[ft] or ft:gsub('^%l', string.upper) end
local branch
function M.branch() return branch end
local function look()      -- from the file of Git itself, so it stands there at once
  local root = vim.fs.root(fn.getcwd(), '.git')
  local dir = root and root .. '/.git'
  local function first(path) local f = io.open(path); local l = f and f:read 'l'; if f then f:close() end; return l end
  local other = dir and fn.isdirectory(dir) == 0 and (first(dir) or ''):match '^gitdir: (.*)'
  local head = dir and first((other and vim.fs.joinpath(other:sub(1, 1) == '/' and '' or root, other) or dir) .. '/HEAD')
  branch = head and (head:match '^ref: refs/heads/(.*)' or head:sub(1, 7))
end

local function part(name, text) return ('%%@v:lua.%s@%s%%X'):format(name, text) end
function M.line()
  local win = tabs.last
  if not win or not tabs.is_group(win) then return '%#StatusLine# ' end
  local buf = api.nvim_win_get_buf(win)
  local c = require('ary.colours').now
  local out, branch = '', M.branch()
  if branch and branch ~= '' then
    local ends = c.lean and { '\u{e0ba}', '\u{e0bc}' } or c.round and { '\u{e0b6}', '\u{e0b4}' } or { '', '' }
    out = part('AryBranch', ('%%#AryChipEdge#%s%%#AryChip# \u{ea68} %s %%#AryChipEdge#%s%%#StatusLine#'):format(ends[1], branch:gsub('%%', '%%%%'), ends[2]))
  end
  local n = vim.diagnostic.count()
  out = out .. part('AryProblems', ('  \u{ea87} %d  \u{ea6c} %d  '):format(n[1] or 0, n[2] or 0))
  if require('ary.run').project() then out = out .. part('AryBuild', ' \u{eb6d} Build  ') .. part('AryTarget', '\u{eb2c} ' .. (require('ary.folders').memory.target or 'Choose the program'):gsub('%%', '%%%%') .. '  ') end
  if M.busy then out = out .. ' ' .. M.busy end
  if vim.b[buf].ary then return out end
  local p = api.nvim_win_get_cursor(win)
  local text = api.nvim_buf_get_lines(buf, p[1] - 1, p[1], false)[1] or ''
  local mode, more = api.nvim_get_mode().mode, ''
  if mode:find '^[sSvV]' and api.nvim_get_current_win() == win then local a, b = require('ary.edit').selection(); if a then more = (' (%d selected)'):format(fn.strchars(require('ary.edit').text(a, b))) end end
  local step = vim.bo[buf].expandtab and 'Spaces: ' .. vim.api.nvim_buf_call(buf, fn.shiftwidth) or 'Tab size: ' .. vim.bo[buf].tabstop
  local code = (vim.bo[buf].fileencoding ~= '' and vim.bo[buf].fileencoding or 'utf-8'):upper()
  return out .. '%=' .. part('AryLine', (' Ln %d, Col %d%s  '):format(p[1], fn.strchars(text:sub(1, p[2])) + 1, more)) .. part('AryIndent', step .. '  ') .. part('AryNothing', code .. '  ') .. part('AryEnds', (vim.bo[buf].fileformat == 'dos' and 'CRLF' or 'LF') .. '  ') .. part('AryLanguage', M.language(buf) .. '  ')
end
function M.say(text) M.busy = text; vim.cmd.redrawstatus() end

function M.setup()
  vim.o.statusline = "%{%v:lua.require'ary.status'.line()%}"
  api.nvim_create_autocmd({ 'DirChanged', 'FocusGained', 'BufWritePost', 'TermLeave' }, { callback = function() look(); vim.cmd.redrawstatus() end })
  local function choose(title, names, take) return function() vim.schedule(function() vim.ui.select(names, { prompt = title }, function(x) if x then take(x, tabs.buffer()) end end) end) end end
  _G.AryBranch = function() vim.schedule(require('ary.git').open) end
  _G.AryProblems = function() vim.schedule(require('ary.coding').problems) end
  _G.AryBuild = function() vim.schedule(require('ary.run').build) end
  _G.AryTarget = function() vim.schedule(function() require('ary.run').choose() end) end
  _G.AryLine = function() vim.schedule(require('ary.keys').go_to_line) end
  _G.AryNothing = function() end
  _G.AryIndent = choose('Indent with', { '2 spaces', '4 spaces', '8 spaces', 'Tabs' }, function(x, buf) local n = tonumber(x:match '%d'); vim.bo[buf].expandtab = n ~= nil; vim.bo[buf].shiftwidth = n or 0; if n then vim.bo[buf].tabstop = n end; vim.cmd 'redraw!' end)
  _G.AryEnds = choose('End of line', { 'LF', 'CRLF' }, function(x, buf) vim.bo[buf].fileformat = x == 'LF' and 'unix' or 'dos' end)
  _G.AryLanguage = function() vim.schedule(M.languages) end
  api.nvim_create_autocmd({ 'ModeChanged', 'DiagnosticChanged' }, { callback = function() vim.cmd.redrawstatus() end })
end
function M.languages()
  local names = fn.getcompletion('', 'filetype')
  vim.ui.select(names, { prompt = 'Language of this file' }, function(x) if x then vim.bo[tabs.buffer()].filetype = x end end)
end
return M
