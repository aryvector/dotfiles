-- Marks beside the lines, which go along with the text and are there again the next time: breakpoints and bookmarks.
local M = {}
local api, fn = vim.api, vim.fn
local ns = api.nvim_create_namespace 'ary.marks'
local kept = {}      -- path: { { row, kind } .. }, brought up to date when a file is saved, closed or read again
local kinds = {}     -- extmark: its kind, for each buffer
M.arrow = nil        -- { buf, row } where the debugger stands

local function place(buf, row, kind) kinds[buf] = kinds[buf] or {}; kinds[buf][api.nvim_buf_set_extmark(buf, ns, row, 0, {})] = kind end
local function path_of(buf) local name = api.nvim_buf_get_name(buf); return name ~= '' and vim.b[buf].ary == nil and vim.bo[buf].buftype == '' and name or nil end
local function look(buf)
  local path = path_of(buf)
  if not path or not kinds[buf] or not api.nvim_buf_is_loaded(buf) then return end
  local out, seen = {}, {}
  for _, m in ipairs(api.nvim_buf_get_extmarks(buf, ns, 0, -1, {})) do
    local kind = kinds[buf][m[1]]
    if kind and not seen[kind .. m[2]] then seen[kind .. m[2]] = true; out[#out + 1] = { m[2], kind } end
  end
  kept[path] = #out > 0 and out or nil
end
local function put(buf)      -- the marks of a file that was just read
  local path = path_of(buf)
  if not path or not (kept[path] or kinds[buf]) then return end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1); kinds[buf] = nil
  kept[path] = vim.tbl_filter(function(m) return m[1] < api.nvim_buf_line_count(buf) end, kept[path] or {})      -- it may be shorter now
  for _, m in ipairs(kept[path]) do place(buf, m[1], m[2]) end
end
function M.all() for buf in pairs(kinds) do if api.nvim_buf_is_valid(buf) then look(buf) else kinds[buf] = nil end end; return kept end
function M.load(all)
  for buf in pairs(kinds) do if api.nvim_buf_is_valid(buf) then api.nvim_buf_clear_namespace(buf, ns, 0, -1) end end
  kinds, kept = {}, all
  for _, buf in ipairs(api.nvim_list_bufs()) do if api.nvim_buf_is_loaded(buf) then put(buf) end end
end
--- All of one kind in the folder, as { path, row }, in order.
function M.list(kind)
  local out = {}
  for path, marks in pairs(M.all()) do for _, m in ipairs(marks) do if m[2] == kind then out[#out + 1] = { path = path, row = m[1] } end end end
  table.sort(out, function(a, b) return a.path < b.path or a.path == b.path and a.row < b.row end)
  return out
end
local function changed() require('ary.folders').keep(true); vim.cmd 'redraw!' end
function M.toggle(kind, buf, row)
  if not path_of(buf) then vim.notify 'Save the file first, then a mark can stay in it.' return end
  local found
  for _, m in ipairs(api.nvim_buf_get_extmarks(buf, ns, { row, 0 }, { row, -1 }, {})) do if (kinds[buf] or {})[m[1]] == kind then api.nvim_buf_del_extmark(buf, ns, m[1]); kinds[buf][m[1]] = nil; found = true end end
  if not found then place(buf, row, kind) end
  changed()
end
function M.remove(kind, path)      -- all of a kind, or those in one file
  M.all()
  for p, marks in pairs(kept) do if not path or p == path then marks = vim.tbl_filter(function(m) return m[2] ~= kind end, marks); kept[p] = #marks > 0 and marks or nil end end
  M.load(kept); changed()
end
--- The next or the last bookmark before, through all files of the folder.
function M.go(way)
  local all, path, row = M.list 'book', require('ary.tabs').path(), api.nvim_win_get_cursor(require('ary.tabs').group())[1] - 1
  if #all == 0 then vim.notify 'There are no bookmarks here. Ctrl+Alt+K sets one.' return end
  local to = way > 0 and all[1] or all[#all]
  for i = way > 0 and #all or 1, way > 0 and 1 or #all, -way do
    local m = all[i]
    local after = not path or m.path > path or m.path == path and m.row > row
    local before = not path or m.path < path or m.path == path and m.row < row
    if way > 0 and after or way < 0 and before then to = m end
  end
  require('ary.tabs').open(to.path, { row = to.row })
end
function M.books()
  local all, ui, tabs = M.list 'book', require 'ary.ui', require 'ary.tabs'
  if #all == 0 then vim.notify 'There are no bookmarks here. Ctrl+Alt+K sets one.' return end
  for _, m in ipairs(all) do
    local buf = fn.bufloaded(m.path) == 1 and fn.bufadd(m.path)
    m.text = vim.trim((buf and api.nvim_buf_get_lines(buf, m.row, m.row + 1, false)[1] or not buf and vim.uv.fs_stat(m.path) and fn.readfile(m.path, '', m.row + 1)[m.row + 1]) or '')
  end
  ui.pick { title = 'Bookmarks', pick = function(m) tabs.open(m.path, { row = m.row }) end,
    items = function(q) return ui.fuzzy(all, q, function(m) return m.text .. ' ' .. m.path end, function(m) return { { '  ' .. m.text:sub(1, 70) }, right = { { vim.fs.basename(m.path) .. ':' .. m.row + 1, 'AryMuted' } } } end) end }
end
--- For the margin: the breakpoint or the place of the debugger, and the bookmark.
function M.glyph()
  local buf, row = api.nvim_get_current_buf(), vim.v.lnum - 1
  if vim.v.virtnum ~= 0 then return '  ' end
  local here, left, right = M.arrow and M.arrow[1] == buf and M.arrow[2] == row, ' ', ' '
  if kinds[buf] then for _, m in ipairs(api.nvim_buf_get_extmarks(buf, ns, { row, 0 }, { row, -1 }, {})) do
    if kinds[buf][m[1]] == 'stop' then left = '%$AryBad$●%*' elseif kinds[buf][m[1]] == 'book' then right = '%$AryName$\u{ea9d}%*' end
  end end
  if here then left = '%$WarningMsg$\u{eb8b}%*' end
  return left .. right
end
function M.menu(buf, row)
  require('ary.ui').menu { { 'Breakpoint on or off', 'F9', function() require('ary.debug').toggle(buf, row) end }, { 'Bookmark on or off', 'Ctrl+Alt+K', function() M.toggle('book', buf, row) end } }
end

local group = api.nvim_create_augroup('ary.marks', {})
api.nvim_create_autocmd('BufReadPost', { group = group, callback = function(e) put(e.buf) end })
api.nvim_create_autocmd({ 'BufWritePost', 'BufUnload', 'FileChangedShell' }, { group = group, callback = function(e) look(e.buf); if e.event == 'BufUnload' then kinds[e.buf] = nil end end })
return M
