-- Git at the left: what has changed, what goes into the next commit, its message, and the comparison of a file with what it was.
-- Nothing here reaches another computer, and nothing is thrown away without a question.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit, tabs, side = require 'ary.ui', require 'ary.edit', require 'ary.tabs', require 'ary.side'
local g      -- the open side bar: { list, field, staged, changes }
local message = ''
local LOOK = { M = 'Dirty', A = 'New', U = 'New', R = 'Renamed', D = 'Deleted', ['!'] = 'Merge' }

local function root() return vim.fs.root(fn.getcwd(), '.git') end
local function git(args, done, stdin)
  vim.system(vim.list_extend({ 'git', '-c', 'core.quotepath=off' }, args), { cwd = root() or fn.getcwd(), text = true, stdin = stdin, env = { GIT_TERMINAL_PROMPT = '0', GIT_EDITOR = 'true' } }, vim.schedule_wrap(function(r)
    if r.code ~= 0 then vim.notify('Git says: ' .. vim.trim(r.stderr ~= '' and r.stderr or r.stdout), vim.log.levels.WARN) end
    done(r.code == 0, r.stdout)
  end))
end
function M.read()
  if not g then return end
  local mine = g
  if not root() then g.staged, g.changes, g.none = {}, {}, true; return g.list.paint() end
  git({ 'status', '--porcelain', '-z', '-uall' }, function(ok, out)
    if g ~= mine or not ok then return end
    g.staged, g.changes, g.none = {}, {}, false
    local parts = vim.split(out, '\0', { plain = true })
    local i = 1
    while parts[i] and parts[i] ~= '' do
      local x, y, path, old = parts[i]:sub(1, 1), parts[i]:sub(2, 2), parts[i]:sub(4), nil
      if x == 'R' or x == 'C' then i = i + 1; old = parts[i] end
      if x == 'U' or y == 'U' or x == y and (x == 'A' or x == 'D') then g.changes[#g.changes + 1] = { path = path, how = '!' }      -- a merge that waits for an answer
      else
        if x ~= ' ' and x ~= '?' then g.staged[#g.staged + 1] = { path = path, old = old, how = x == 'T' and 'M' or x == 'C' and 'A' or x, staged = true } end
        if y ~= ' ' then g.changes[#g.changes + 1] = { path = path, how = y == '?' and 'U' or y == 'T' and 'M' or y } end
      end
      i = i + 1
    end
    g.list.paint()
  end)
end

-- ---- the comparison: two windows, the old text at the left

local two      -- { left, right, a, b } windows and their buffers
function M.finish()
  if not two then return end
  local t = two; two = nil
  for _, w in ipairs { t.left, t.right } do if api.nvim_win_is_valid(w) then api.nvim_win_call(w, function() vim.cmd 'diffoff' end); tabs.dress(w) end end
  if api.nvim_win_is_valid(t.left) and api.nvim_win_get_buf(t.left) == t.a then tabs.forget(t.a, t.left) end
end
local function still() if two and not (api.nvim_win_is_valid(two.left) and api.nvim_win_is_valid(two.right) and api.nvim_win_get_buf(two.left) == two.a and api.nvim_win_get_buf(two.right) == two.b) then M.finish() end end
local function page(path, note, text)      -- a text that is only looked at
  local buf = api.nvim_create_buf(false, true)
  vim.b[buf].ary_name = vim.fs.basename(path) .. ' (' .. note .. ')'
  api.nvim_buf_set_lines(buf, 0, -1, false, vim.split((text:gsub('\r\n', '\n'):gsub('\n$', '')), '\n'))
  vim.bo[buf].modifiable, vim.bo[buf].bufhidden = false, 'wipe'
  local lang = vim.treesitter.language.get_lang(vim.filetype.match { filename = path, buf = buf } or '')
  if lang and vim.treesitter.language.add(lang) then pcall(vim.treesitter.start, buf, lang) end
  edit.deaf(buf)
  return buf
end
--- item: { path, how, staged, old }. stay: the cursor stays where it is.
function M.compare(item, stay)
  local path, from = root() .. '/' .. item.path, api.nvim_get_current_win()
  M.finish()
  if item.how == 'U' or item.how == '!' then return tabs.open(path, { look = stay, stay = stay }) end
  local function show(name) local r = vim.system({ 'git', 'show', name }, { cwd = root() }):wait(); return r.code == 0 and r.stdout or '' end
  local old = item.how == 'A' and '' or show((item.staged and 'HEAD:' or ':') .. (item.old or item.path))
  local new = item.staged and item.how ~= 'D' and show(':' .. item.path) or ''
  if (old .. new):find('\0', 1, true) then vim.notify(vim.fs.basename(path) .. ' is not text.'); return end
  local right, b = tabs.group(), nil
  if item.staged or item.how == 'D' then b = page(path, item.how == 'D' and 'deleted' or 'staged', new); api.nvim_win_set_buf(right, b)
  else b = tabs.open(path, { look = true, stay = true }); if not b then return end end
  local a = page(path, item.staged and 'last commit' or 'before', old)
  local left = api.nvim_open_win(a, true, { split = 'left', win = right })
  tabs.only(left, a)
  two = { left = left, right = right, a = a, b = b }
  for _, w in ipairs { left, right } do api.nvim_win_call(w, function() vim.cmd 'diffthis'; vim.wo.foldenable, vim.wo.foldcolumn = false, '0' end); tabs.dress(w) end
  api.nvim_set_current_win(right)
  edit.normal 'gg'; if vim.fn.diff_hlID(1, 1) == 0 then edit.normal ']c' end
  if stay and api.nvim_win_is_valid(from) then api.nvim_set_current_win(from) end
  edit.ready()
end
function M.compare_open()
  local path, top = tabs.path(), root()
  if not path or not top or not vim.startswith(path, top .. '/') then vim.notify 'This file is not under Git.' return end
  M.compare({ path = path:sub(#top + 2), how = 'M' }, false)
end

-- ---- what can be done

local function names(items) return vim.tbl_map(function(i) return i.path end, items) end
local function stage(items) git(vim.list_extend({ 'add', '-A', '--' }, names(items)), M.read) end
local function unstage(items)
  local paths = names(items)
  for _, i in ipairs(items) do if i.old then paths[#paths + 1] = i.old end end
  local first = vim.system({ 'git', 'rev-parse', '-q', '--verify', 'HEAD' }, { cwd = root() }):wait().code ~= 0      -- no commit yet
  git(vim.list_extend(first and { 'rm', '-q', '--cached', '--' } or { 'restore', '--staged', '--' }, paths), M.read)
end
local function discard(item)
  local path = root() .. '/' .. item.path
  if item.how == 'U' then return side.delete { absolute_path = path, name = vim.fs.basename(path) } end
  ui.confirm(('Take back the changes in %s?\nWhat you changed there and did not stage is gone for good.'):format(vim.fs.basename(path)), { 'Take back', 'Cancel' }, function(n)
    if n ~= 1 then return end
    git({ 'restore', '--worktree', '--', item.path }, function(ok) if ok and fn.bufloaded(path) == 1 then api.nvim_buf_call(fn.bufadd(path), function() vim.cmd 'silent! edit!' end) end; M.read() end)
  end)
end
function M.commit()
  if not g then return M.open() end
  local text = vim.trim(message)
  if text == '' then vim.notify 'Write a message first: what has changed, in a few words.'; api.nvim_set_current_win(g.field.win); return edit.ready() end
  local function go() git({ 'commit', '-q', '-F', '-' }, function(ok) if ok then vim.notify('Committed: ' .. text:match '[^\n]*'); message = ''; if g then g.field.set '' end end; M.read() end, text) end
  if #g.staged > 0 then return go() end
  if #g.changes == 0 then vim.notify 'Nothing has changed since the last commit.' return end
  ui.confirm(('Nothing is staged.\nCommit all %d changed files?'):format(#g.changes), { 'Commit all', 'Cancel' }, function(n) if n == 1 then git({ 'add', '-A' }, function(ok) if ok then go() else M.read() end end) end end)
end

-- ---- the side bar

local function rows()
  local blank = { { '' } }
  local out = { blank, blank, blank, blank, blank, { { ' ' }, { '  \u{eab2} Commit  ', 'AryButtonOn' }, { '  Ctrl+Enter', 'ArySideMuted' }, pick = M.commit }, blank }
  if g.none then out[#out + 1] = { { '  This folder is not under Git.', 'ArySideMuted' } }; return out end
  local function part(title, items, all)
    if #items == 0 then return end
    out[#out + 1] = { { '  ' .. title, 'ArySideHead' }, { '  ' .. #items, 'ArySideMuted' }, icons = { { all[1], function() all[2](items) end } } }
    for _, i in ipairs(items) do
      local name, dir = vim.fs.basename(i.path), vim.fs.dirname(i.path)
      local room = api.nvim_win_get_width(g.list.win) - ui.width(name) - (i.staged and 12 or 15)
      local open = function() tabs.open(root() .. '/' .. i.path) end
      local turn = function() all[2] { i } end
      out[#out + 1] = { { '  ' .. name }, { dir ~= '.' and room > 3 and '  ' .. ui.short(dir, room) or '', 'ArySideMuted' }, mark = { i.how, 'NvimTreeGitFile' .. LOOK[i.how] .. 'HL' }, pick = function(stay) M.compare(i, stay) end,
        icons = i.staged and { { all[1], turn } } or { { '\u{eae2}', function() discard(i) end }, { all[1], turn } }, keys = { ['<Space>'] = turn, ['<Del>'] = not i.staged and function() discard(i) end or nil },
        menu = { { 'Compare', 'Enter', function() M.compare(i, false) end }, { 'Open the file', '', open }, '-', { i.staged and 'Unstage' or 'Stage', 'Space', turn }, not i.staged and { 'Take back the changes...', 'Del', function() discard(i) end } or nil } }
    end
  end
  part('STAGED', g.staged, { '\u{eb3b}', unstage })
  part('CHANGES', g.changes, { '\u{ea60}', stage })
  if #g.staged + #g.changes == 0 then out[#out + 1] = { { '  Nothing has changed.', 'ArySideMuted' } } end
  return out
end
function M.open()
  if g then api.nvim_set_current_win(g.field.win); edit.ready(); return M.read() end
  local mine = { staged = {}, changes = {} }
  g = mine
  local function type() if g then api.nvim_set_current_win(g.field.win); edit.ready() end end
  g.list = side.list('git', { title = 'Git', rows = rows, buttons = function() return { { '\u{eb37}', M.read } } end, keys = { ['<Tab>'] = type },
    letter = function(ch) type(); api.nvim_feedkeys(ch, 'nit', false) end,
    close = function() if g == mine then g = nil end; mine.field.close() end })
  g.field = ui.field(g.list.win, 1, 1, api.nvim_win_get_width(g.list.win) - 3, { tall = 3, hint = 'What has changed?', text = message, look = 'NormalFloat:AryField,CursorLine:AryField', change = function(t) message = t end,
    cancel = function() api.nvim_set_current_win(tabs.group()); edit.ready() end,
    keys = { ['<C-CR>'] = M.commit, ['<Tab>'] = function() if g then api.nvim_set_current_win(g.list.win); api.nvim_win_set_cursor(g.list.win, { math.min(9, api.nvim_buf_line_count(g.list.buf)), 0 }); edit.ready() end end } })
  M.read()
end

local group = api.nvim_create_augroup('ary.git', {})
api.nvim_create_autocmd({ 'FocusGained', 'BufWritePost', 'DirChanged' }, { group = group, callback = function() M.read() end })
api.nvim_create_autocmd({ 'BufWinEnter', 'WinClosed' }, { group = group, callback = function() if two then vim.schedule(still) end end })
api.nvim_create_autocmd('WinResized', { group = group, callback = function() if g and api.nvim_win_is_valid(g.list.win) then api.nvim_win_set_config(g.field.win, { width = math.max(8, api.nvim_win_get_width(g.list.win) - 3) }); g.list.paint() end end })
return M
