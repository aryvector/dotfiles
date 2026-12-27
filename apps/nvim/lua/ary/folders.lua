-- A folder remembers its open files, and what was not saved in them is there again after a crash or a window that was closed.
local M = {}
local api, fn = vim.api, vim.fn
local tabs, edit = require 'ary.tabs', require 'ary.edit'
local state = fn.stdpath 'state' .. '/folders'
M.memory = {}      -- what else a folder remembers: target, launch, and the marks of ary.marks
local function place(root) return state .. '/' .. fn.sha256(root):sub(1, 16) .. '.json' end
local function read(path) local f = io.open(path); if not f then return end; local ok, r = pcall(vim.json.decode, f:read 'a', { luanil = { object = true, array = true } }); f:close(); return ok and type(r) == 'table' and r or nil end
local function write(path, value) fn.mkdir(vim.fs.dirname(path), 'p', tonumber('700', 8)); local f = io.open(path .. '.new', 'w'); if f then f:write(vim.json.encode(value)); f:close(); vim.uv.fs_chmod(path .. '.new', tonumber('600', 8)); vim.uv.fs_rename(path .. '.new', path) end end

--- drafts: with the text of what is not saved. Without them after the question at the end was answered.
function M.keep(drafts)
  if M.off then return end
  -- When its terminal is gone, Neovim lets go of the texts before it says that it leaves: what was kept before is the better one.
  for _, buf in ipairs(api.nvim_list_bufs()) do if vim.bo[buf].modified and not api.nvim_buf_is_loaded(buf) then return end end
  local side = require 'ary.side'
  local out = { root = fn.getcwd(), time = os.time(), server = drafts and vim.v.servername or nil, files = {}, side = side.window() ~= nil or not package.loaded['nvim-tree'], width = side.window() and api.nvim_win_get_width(side.window()) or side.width, memory = M.memory }
  M.memory.marks = require('ary.marks').all()
  local win = tabs.group()
  local seen = {}
  local function add(buf)
    if seen[buf] or not api.nvim_buf_is_valid(buf) or vim.b[buf].ary or vim.bo[buf].buftype ~= '' then return end
    seen[buf] = true
    local path, at = tabs.path(buf), api.nvim_buf_get_mark(buf, '"')
    for _, w in ipairs(tabs.groups()) do if api.nvim_win_get_buf(w) == buf then at = api.nvim_win_get_cursor(w) end end
    local draft = drafts and vim.bo[buf].modified and api.nvim_buf_is_loaded(buf) and { lines = api.nvim_buf_get_lines(buf, 0, -1, false), time = vim.b[buf].ary_time } or nil
    if path or draft then out.files[#out.files + 1] = { path = path, at = at, draft = draft, open = api.nvim_win_get_buf(win) == buf or nil } end
  end
  for _, w in ipairs(tabs.groups()) do for _, buf in ipairs(tabs.list(w)) do add(buf) end end
  write(place(out.root), out)
end
function M.leave() M.keep(false); M.off = true end

local function restore(r)
  local side = require 'ary.side'
  side.width = r.width or side.width
  local open, drafts
  for _, file in ipairs(r.files or {}) do
    local buf
    if file.path and (vim.uv.fs_stat(file.path) or file.draft) then buf = tabs.open(file.path)
    elseif file.draft then tabs.new(); buf = tabs.buffer() end
    if buf then
      if file.draft then
        api.nvim_buf_set_lines(buf, 0, -1, false, file.draft.lines); drafts = true
        if file.path and file.draft.time then vim.b[buf].ary_time = file.draft.time end      -- so that saving asks when the file is another one now
      end
      if file.at then pcall(api.nvim_win_set_cursor, 0, { math.max(1, math.min(file.at[1], api.nvim_buf_line_count(buf))), file.at[2] }) end
      if file.open then open = buf end
    end
  end
  if open and api.nvim_buf_is_valid(open) then api.nvim_win_set_buf(tabs.group(), open) end
  if drafts then vim.notify 'What you had not saved is here again.' end
end
--- Another window has this folder open: its Neovim answers.
local function elsewhere(r)
  if not r or not r.server or r.server == vim.v.servername then return false end
  local ok, channel = pcall(fn.sockconnect, 'pipe', r.server)
  if ok and channel > 0 then fn.chanclose(channel); return true end
  return false
end

function M.open(root)
  local function go()
    M.keep(false)
    for _, w in ipairs(tabs.groups()) do for _, buf in ipairs(vim.deepcopy(tabs.list(w))) do tabs.forget(buf, w) end end
    require('ary.side').search_close(); require('ary.side').close()
    M.start(root)
  end
  if #tabs.unsaved() == 0 then return go() end
  require('ary.ui').confirm(('Do you want to save the changes to %d files first?'):format(#tabs.unsaved()), { 'Save all', "Don't save", 'Cancel' }, function(n) if n == 1 then tabs.save_all(function(ok) if ok then go() end end) elseif n == 2 then go() end end)
end
function M.choose() require('ary.ui').ask({ prompt = 'Open folder', default = fn.fnamemodify(fn.getcwd(), ':~') .. '/' }, function(path) if path and path ~= '' then path = vim.fs.normalize(path); if fn.isdirectory(path) == 1 then M.open(path) else vim.notify(path .. ' is not a folder.', vim.log.levels.WARN) end end end) end
function M.recent()
  local all = {}
  for name in vim.fs.dir(state) do local r = name:find '%.json$' and read(state .. '/' .. name); if r and r.root and fn.isdirectory(r.root) == 1 then all[#all + 1] = r end end
  table.sort(all, function(a, b) return (a.time or 0) > (b.time or 0) end)
  return vim.tbl_map(function(r) return r.root end, all)
end

function M.start(root)
  vim.api.nvim_set_current_dir(root)
  local r = read(place(root))
  -- shortcut: of two windows in one folder only the first remembers its files and what is not saved; give each a memory of its own when that is missed
  M.off, M.alone = elsewhere(r), false
  M.memory = r and r.memory or {}
  require('ary.marks').load(M.memory.marks or {})
  if r and not M.off then restore(r) end
  if not r or r.side ~= false then require('ary.side').files() end
  edit.ready()
  M.keep(true)
end

--- Called by another program, or with orders for Neovim: a message for Git, a comparison, a text through a pipe, a script.
--- Then it is only that, without a folder around it, and it ends when the last file is closed.
local function alone()
  local skip
  for i = 2, #vim.v.argv do
    local arg = vim.v.argv[i]
    if skip then skip = false
    elseif arg == '--' then break
    elseif arg == '-u' or arg == '--listen' or arg == '--cmd' then skip = true
    elseif arg:find '^[-+]' and not arg:find '^%+%d*$' and arg ~= '--embed' and arg ~= '-R' then return true end
  end
  local path = fn.argc() > 0 and vim.fs.normalize(vim.fs.abspath(fn.argv(0))) or ''
  return fn.isdirectory(path) == 0 and (path:find('/.git/', 1, true) ~= nil or (path:find '^/tmp/' or path:find '^/var/tmp/') ~= nil and not vim.startswith(path, vim.env.HOME .. '/'))
end

function M.setup()
  if alone() then
    M.off, M.alone = true, true
    api.nvim_create_autocmd('VimEnter', { once = true, nested = true, callback = function() edit.ready() end })
    return
  end
  api.nvim_win_set_buf(0, tabs.welcome())
  local here = fn.getcwd()
  local first = fn.argc() > 0 and vim.fs.normalize(vim.fs.abspath(fn.argv(0))) or here ~= vim.env.HOME and here ~= '/' and here or M.recent()[1] or vim.env.HOME
  local line
  for _, arg in ipairs(vim.v.argv) do if arg == '--' then break end; line = arg:match '^%+(%d*)$' or line end
  local files = {}
  for i = 0, fn.argc() - 1 do local path = vim.fs.normalize(vim.fs.abspath(fn.argv(i))); if fn.isdirectory(path) == 0 then files[#files + 1] = path end end
  local root = first
  if fn.isdirectory(first) == 0 then root = vim.fs.root(first, '.git') or vim.fs.dirname(first); while fn.isdirectory(root) == 0 do root = vim.fs.dirname(root) end end
  vim.cmd 'silent! argdelete *'
  for _, buf in ipairs(api.nvim_list_bufs()) do if vim.tbl_contains(files, api.nvim_buf_get_name(buf)) or fn.isdirectory(api.nvim_buf_get_name(buf)) == 1 then pcall(api.nvim_buf_delete, buf, { force = true }) end end
  local function begin()
    M.start(root)
    for i, path in ipairs(files) do tabs.open(path, i == 1 and line and { row = line == '' and 1e9 or math.max(0, line - 1) } or nil) end
  end
  if vim.v.vim_did_enter == 1 then begin() else api.nvim_create_autocmd('VimEnter', { once = true, nested = true, callback = begin }) end
  -- A crash, or a window closed from outside, loses at most the last second.
  local wait = vim.uv.new_timer()
  api.nvim_create_autocmd({ 'TextChanged', 'TextChangedI', 'BufWritePost' }, { callback = function(e) if vim.b[e.buf].ary == nil and vim.bo[e.buf].buftype == '' then wait:start(1000, 0, vim.schedule_wrap(function() M.keep(true) end)) end end })
  api.nvim_create_autocmd({ 'UILeave', 'VimLeavePre' }, { callback = function() pcall(M.keep, true) end })
end

return M
