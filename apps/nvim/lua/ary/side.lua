-- What stands round the files: the list of files or the search in all files at the left, the terminal below.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit, tabs = require 'ary.ui', require 'ary.edit', require 'ary.tabs'
M.width = 34

function M.window(what) for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do if vim.w[w].ary_side and (not what or vim.w[w].ary_side == what) then return w end end end
local function dress(win, what)
  vim.w[win].ary_side = what
  local o = vim.wo[win][0]
  o.winhighlight = 'Normal:ArySide,NormalNC:ArySide,EndOfBuffer:ArySide,CursorLine:AryRow,WinSeparator:ArySideLine,SignColumn:ArySide,StatusLine:StatusLine'
  o.winfixwidth, o.number, o.signcolumn, o.statuscolumn, o.wrap, o.list = true, false, 'no', '', false, false
  o.winbar = "%{%v:lua.require'ary.side'.head()%}"
  if what ~= 'files' then vim.bo[api.nvim_win_get_buf(win)].filetype = 'aerial' end      -- a side bar by this name is one claudecode.nvim opens nothing in
end
local lists = {}      -- what: the open list, see M.list
function M.head()
  local win = api.nvim_get_current_win()
  local button = function(name, sign) return ('%%@v:lua.%s@ %s %%X'):format(name, sign) end
  if vim.w[win].ary_side == 'search' then
    if M.todo then return '%#ArySideHead#  TODO AND FIXME%#AryBar#%=' .. button('ArySideFiles', '×') end
    local s = M.search_how
    local flag = function(name, sign, on) return (on and '%#AryChip#' or '%#AryBar#') .. button(name, sign) end
    return '%#ArySideHead#  SEARCH%#AryBar#%=' .. flag('ArySearchReplace', '\u{eb3d}', M.replacing) .. flag('ArySearchCase', 'Aa', s.case) .. flag('ArySearchWord', 'ab', s.word) .. flag('ArySearchForm', '.*', s.form) .. '%#AryBar#' .. button('ArySideFiles', '×')
  end
  local list = lists[vim.w[win].ary_side]
  if list then
    local out = '%#ArySideHead#  ' .. list.title:upper() .. '%#AryBar#%='
    for i, b in ipairs(list.buttons and list.buttons() or {}) do out = out .. ("%%%d@v:lua.require'ary.side'.press@ %s %%X"):format(i, b[1]) end
    return out .. button('ArySideFiles', '×')
  end
  return '%#ArySideHead#  ' .. fn.fnamemodify(fn.getcwd(), ':t'):upper():gsub('%%', '%%%%') .. '%#AryBar#%=' .. button('AryNewFile', '\u{ea7f}') .. button('AryNewFolder', '\u{ea80}') .. button('ArySideSearch', '\u{ea6d}') .. button('ArySideGit', '\u{ea68}') .. button('ArySideMore', '⋯')
end
function M.close() local win = M.window(); if win then M.width = api.nvim_win_get_width(win); if api.nvim_get_current_win() == win then api.nvim_set_current_win(tabs.group()) end; api.nvim_win_close(win, true) end end
local function column()      -- a new window at the left. For a moment it looks like one for files.
  local last = tabs.last
  local win = api.nvim_open_win(ui.scratch 'side', true, { split = 'left', win = -1, width = math.min(M.width, math.floor(vim.o.columns / 2)) })
  vim.w[win].ary_side, tabs.last = 'new', last
  return win
end

--- A list of our own lines at the left: Git, the debugger. how: title, buttons() for its head as { sign, function }, letter(ch) for what is
--- typed in it, and rows(), each with { pieces.., mark = { letter, group }, icons = { { sign, function }.. }, pick = function(stay), menu =
--- entries, keys = { [key] = function } }. Returns it with win, buf and paint().
function M.list(what, how)
  tabs.group(); M.search_close(); M.close()
  local buf = ui.scratch(what)
  local win, rows = column(), {}
  api.nvim_win_set_buf(win, buf); dress(win, what); vim.wo[win][0].cursorline = false
  how.win, how.buf = win, buf
  local function choose() if api.nvim_win_is_valid(win) then ui.choose(buf, api.nvim_get_current_win() == win and api.nvim_win_get_cursor(win)[1] - 1 or nil, 'Side') end end
  function how.paint()
    if not api.nvim_win_is_valid(win) then return end
    local at = api.nvim_win_get_cursor(win)
    rows = how.rows()
    for _, r in ipairs(rows) do
      r.right = {}
      for _, i in ipairs(r.icons or {}) do r.right[#r.right + 1] = { ' ' .. i[1] .. ' ', 'ArySideMuted' } end
      if r.mark then r.right[#r.right + 1] = { ' ' .. r.mark[1], r.mark[2] } end
    end
    ui.draw(buf, rows)
    api.nvim_win_set_cursor(win, { math.min(at[1], #rows), 0 }); choose()
    vim.cmd.redrawstatus { bang = true }
  end
  local function row() return rows[api.nvim_win_get_cursor(win)[1]] or {} end
  local function key(lhs, call) vim.keymap.set({ 'n', 'i' }, lhs, call, { buffer = buf, nowait = true }) end
  edit.deaf(buf, how.letter)
  key('<CR>', function() if row().pick then row().pick(false) end end)
  key('<Esc>', function() api.nvim_set_current_win(tabs.group()); edit.ready() end)
  for _, lhs in ipairs { '<Space>', '<Del>', '<Left>', '<Right>', '<Tab>' } do key(lhs, function() local call = (row().keys or {})[lhs] or (how.keys or {})[lhs]; if call then call() end end) end
  ui.surfaces[win] = {
    click = function(m, double)
      local r, x = rows[m.line], api.nvim_win_get_width(win) - 2 - m.wincol
      if not r then return end
      if api.nvim_get_current_win() == win then api.nvim_win_set_cursor(win, { m.line, 0 }) end
      if r.mark then x = x - 1 - ui.width(r.mark[1]) end
      local icon = x >= 0 and r.icons and r.icons[#r.icons - math.floor(x / 3)]
      if icon then icon[2]() elseif r.pick then r.pick(not double) end
    end,
    menu = function(m) local r = rows[m.line]; if r and r.menu then ui.menu(r.menu) end end,
    wheel = function(by) api.nvim_win_call(win, function() vim.cmd('normal! ' .. math.abs(by) .. (by > 0 and '\5' or '\25')) end) end,
  }
  api.nvim_create_autocmd({ 'CursorMoved', 'WinEnter', 'WinLeave' }, { buffer = buf, callback = function() vim.schedule(choose) end })
  api.nvim_create_autocmd('BufWipeout', { buffer = buf, once = true, callback = function() ui.surfaces[win] = nil; if lists[what] == how then lists[what] = nil end; if how.close then vim.schedule(how.close) end end })
  lists[what] = how
  how.paint()
  for i, r in ipairs(rows) do if r.pick then api.nvim_win_set_cursor(win, { i, 0 }) break end end
  return how
end
function M.press(id) local list = lists[vim.w[fn.getmousepos().winid].ary_side]; if list then vim.schedule(function() list.buttons()[id][2]() end) end end
function M.listed(what) return lists[what] end

-- ---- the list of files

local tree
local function api_tree() return require 'nvim-tree.api' end
local function node() local n = tree and api_tree().tree.get_node_under_cursor(); return n and n.absolute_path and n.name ~= '..' and n or nil end
local function folder(n) if not n then return fn.getcwd() end; return n.type == 'directory' and n.absolute_path or n.absolute_path and vim.fs.dirname(n.absolute_path) or fn.getcwd() end
local function again() if tree then api_tree().tree.reload() end end

function M.files(focus)
  if not tree then vim.notify 'There is no list of files: its plugin could not be fetched yet.'; return end
  tabs.group()
  local win = M.window 'files'
  if not win then
    M.search_close(); M.close()
    win = column()
    vim.w[win].ary_side = 'files'
    api_tree().tree.open { winid = win, path = fn.getcwd() }
    win = api.nvim_get_current_win()
    dress(win, 'files')
    M.follow()
  end
  api.nvim_set_current_win(focus and win or tabs.group())
  edit.ready()
end
function M.toggle() if M.window() then M.search_close(); M.close(); edit.ready() else M.files() end end
local function mark()      -- the ends of the chosen line, which the plugin does not know
  local win = M.window 'files'
  if win then ui.choose(api.nvim_win_get_buf(win), api.nvim_win_get_cursor(win)[1] - 1, 'Side') end
end
function M.follow()      -- the list shows where the open file is
  if not tree or not M.window 'files' or not tabs.is_group(api.nvim_get_current_win()) then return end
  local path = tabs.path()
  if path and vim.startswith(path, fn.getcwd() .. '/') then api_tree().tree.find_file { buf = path, open = false, focus = false } end
  mark()
end
function M.reveal(path) M.files(true); api_tree().tree.find_file { buf = path, open = true, focus = true } end

local function open(how)
  local n = node()
  if not n then return end
  if n.type == 'directory' or n.nodes then api_tree().node.open.edit() else tabs.open(n.absolute_path, how) end
end
function M.create(what, at)
  local dir = at or M.window 'files' == api.nvim_get_current_win() and folder(node()) or tabs.path() and vim.startswith(tabs.path(), fn.getcwd()) and vim.fs.dirname(tabs.path()) or fn.getcwd()
  ui.ask({ prompt = ('New %s in %s'):format(what, dir == fn.getcwd() and fn.fnamemodify(dir, ':t') or tabs.folder_of(dir .. '/x')), hint = 'name' }, function(name)
    if not name or vim.trim(name) == '' then return end
    local path = dir .. '/' .. name
    if vim.uv.fs_stat(path) then vim.notify(name .. ' is there already.', vim.log.levels.WARN); return end
    if what == 'folder' then fn.mkdir(path, 'p')
    else
      fn.mkdir(vim.fs.dirname(path), 'p')
      local f, why = io.open(path, 'w'); if not f then vim.notify(why, vim.log.levels.ERROR); return end; f:close()
      tabs.open(path)
    end
    again()
    if tree and M.window 'files' then api_tree().tree.find_file { buf = path, focus = false } end
  end)
end
function M.rename(n)
  n = n or node(); if not n then return end
  local old, stem = n.absolute_path, #n.name:gsub('^(.)(.*)%.[^.]*$', '%1%2')
  ui.ask({ prompt = 'Rename ' .. n.name, default = n.name, chosen = { 0, n.nodes and #n.name or stem } }, function(name)
    if not name or name == '' or name == n.name then return end
    local new = vim.fs.dirname(old) .. '/' .. name
    if vim.uv.fs_stat(new) then vim.notify(name .. ' is there already.', vim.log.levels.WARN); return end
    fn.mkdir(vim.fs.dirname(new), 'p')
    local ok, why = vim.uv.fs_rename(old, new)
    if not ok then vim.notify('Not renamed: ' .. why, vim.log.levels.ERROR); return end
    for _, buf in ipairs(api.nvim_list_bufs()) do      -- open files go along, with what is not saved in them
      local at = api.nvim_buf_get_name(buf)
      if at == old or vim.startswith(at, old .. '/') then
        local lines, changed = api.nvim_buf_is_loaded(buf), vim.bo[buf].modified
        api.nvim_buf_set_name(buf, new .. at:sub(#old + 1))
        if lines and not changed then api.nvim_buf_call(buf, function() vim.cmd 'silent! edit!' end) elseif lines then api.nvim_buf_call(buf, function() vim.cmd 'filetype detect' end); local s = vim.uv.fs_stat(api.nvim_buf_get_name(buf)); vim.b[buf].ary_time = s and s.mtime.sec .. '.' .. s.mtime.nsec end
        for _, b in ipairs(api.nvim_list_bufs()) do if api.nvim_buf_get_name(b) == at and b ~= buf then api.nvim_buf_delete(b, { force = true }) end end
      end
    end
    again()
  end)
end
function M.delete(n)      -- the menu says which: the cursor of the list may have moved since
  n = n or node(); if not n then return end
  local path, bin = n.absolute_path, fn.executable 'gio' == 1
  ui.confirm(('Delete %s%s?\n%s'):format(n.name, n.nodes and ' and everything in it' or '', bin and 'It goes to the trash.' or 'There is no trash here (gio is missing), so it is gone for good.'), { bin and 'Move to trash' or 'Delete for good', 'Cancel' }, function(k)
    if k ~= 1 then return end
    local ok, why = true, nil
    if bin then local r = vim.system({ 'gio', 'trash', '--', path }):wait(); ok, why = r.code == 0, r.stderr else ok = fn.delete(path, 'rf') == 0 end
    if not ok then vim.notify('Not deleted: ' .. (why or ''), vim.log.levels.ERROR); return end
    for _, buf in ipairs(api.nvim_list_bufs()) do      -- a file with changes that are not saved stays open
      local at = api.nvim_buf_get_name(buf)
      if (at == path or vim.startswith(at, path .. '/')) and not vim.bo[buf].modified then for _, w in ipairs(tabs.groups()) do if vim.list_contains(tabs.list(w), buf) then tabs.forget(buf, w) end end end
    end
    again()
  end)
end
function M.show_outside(path)      -- the file manager with the file chosen in it, or its folder
  local file = vim.uri_from_fname(path)
  vim.system({ 'gdbus', 'call', '--session', '--dest', 'org.freedesktop.FileManager1', '--object-path', '/org/freedesktop/FileManager1', '--method', 'org.freedesktop.FileManager1.ShowItems', "['" .. file:gsub("'", '%%27') .. "']", '' }, {}, function(r) if r.code ~= 0 then vim.schedule(function() vim.ui.open(vim.fs.dirname(path)) end) end end)
end
function M.terminal_outside(dir) vim.system({ 'kitty', '--detach', '-d', dir }, { detach = true }) end
local function files_menu()
  local n = node()
  local path = n and n.absolute_path or fn.getcwd()
  local dir = folder(n)
  local fs = api_tree().fs
  local list = { { 'New file...', '', function() M.create('file', dir) end }, { 'New folder...', '', function() M.create('folder', dir) end }, '-',
    { 'Open in file manager', '', function() M.show_outside(path) end }, { 'Open in terminal', '', function() M.terminal(dir) end }, { 'Open in terminal window', '', function() M.terminal_outside(dir) end } }
  if n then
    if not n.nodes then table.insert(list, 1, { 'Open to the side', '', function() tabs.split(); tabs.open(path) end }); table.insert(list, 2, { 'Open with its program', '', function() vim.ui.open(path) end }); table.insert(list, 3, '-') end
    vim.list_extend(list, { '-', { 'Cut', 'Ctrl+X', function() fs.cut(n) end }, { 'Copy', 'Ctrl+C', function() fs.copy.node(n) end }, { 'Paste', 'Ctrl+V', function() fs.paste(n) end }, '-',
      { 'Copy path', '', function() fn.setreg('+', path) end }, { 'Copy relative path', '', function() fn.setreg('+', (path:gsub('^' .. vim.pesc(fn.getcwd()) .. '/', ''))) end }, '-', { 'Rename...', 'F2', function() M.rename(n) end }, { 'Delete', 'Del', function() M.delete(n) end } })
  end
  ui.menu(list)
end
function M.files_click(m)
  api.nvim_set_current_win(m.winid)
  if m.line > 0 then pcall(api.nvim_win_set_cursor, m.winid, { m.line, 0 }) end
  vim.schedule(files_menu)
end
local function tree_keys(buf)
  vim.b[buf].ary = 'files'
  local function key(lhs, call) vim.keymap.set({ 'n', 'i' }, lhs, call, { buffer = buf, nowait = true, silent = true }) end
  key('<LeftRelease>', function() local m = fn.getmousepos(); if m.winid == api.nvim_get_current_win() and m.line == api.nvim_win_get_cursor(0)[1] and m.winrow > 1 and m.line <= api.nvim_buf_line_count(0) then open { look = true, stay = true } end end)
  key('<2-LeftMouse>', function() local n = node(); if n and not n.nodes then open() end end)
  key('<LeftDrag>', function() end)
  key('<RightRelease>', function() end)
  key('<CR>', function() open() end); key('<Space>', function() open { look = true, stay = true } end)
  key('<Right>', function() local n = node(); if n and n.nodes and not n.open then open() else vim.cmd 'normal! j' end end)
  key('<Left>', function() local n = node(); if n and n.nodes and n.open then open() else api_tree().node.navigate.parent() end end)
  key('<F2>', M.rename); key('<Del>', M.delete); key('<Esc>', function() api.nvim_set_current_win(tabs.group()); edit.ready() end)
  key('<C-c>', function() api_tree().fs.copy.node() end); key('<C-x>', function() api_tree().fs.cut() end); key('<C-v>', function() api_tree().fs.paste() end)
  -- Letters go to the next name that begins with them.
  local typed, time = '', 0
  for code = 33, 126 do
    local ch = string.char(code)
    key(ch == '<' and '<lt>' or ch, function()
      typed = vim.uv.now() - time < 800 and typed .. ch or ch; time = vim.uv.now()
      local at, n = api.nvim_win_get_cursor(0)[1], api.nvim_buf_line_count(buf)
      for i = #typed > 1 and 0 or 1, n do
        local line = (at - 1 + i) % n + 1
        local text = (api.nvim_buf_get_lines(buf, line - 1, line, false)[1] or ''):gsub('^[^%w%.%_%-]+', '')
        if vim.startswith(text:lower(), typed:lower()) then api.nvim_win_set_cursor(0, { line, 0 }); return end
      end
    end)
  end
end

-- ---- search in all files, and replace

M.search_how = { case = false, word = false, form = false }
local s      -- the open search: { win, buf, field, with (the field below it), rows, at, top }
local last, with = '', ''
local function head_lines() return M.replacing and 5 or 4 end      -- above the first hit
function M.search_close() if s then local mine = s; s = nil; if mine.job then mine.job:kill(9) end; ui.surfaces[mine.win] = nil; for _, f in ipairs { mine.field, mine.with } do if api.nvim_win_is_valid(f.win) then api.nvim_win_close(f.win, true) end end end end
local function paint()
  if not s then return end
  local h, w = api.nvim_win_get_height(s.win) - head_lines() - 1, api.nvim_win_get_width(s.win)
  s.at = math.max(1, math.min(s.at, #s.rows))
  s.top = math.max(1, math.min(s.top, math.max(1, #s.rows - h + 1)))
  local rows = { { { '' } }, { { '' } }, { { '  ' .. s.note, 'ArySideMuted' } }, { { '' } } }
  if M.replacing then table.insert(rows, 3, { { '' }, right = { { ' \u{eb3c}', 'ArySideHead' } } }) end
  for i = s.top, math.min(#s.rows, s.top + h) do
    local r = s.rows[i]
    if r.text then rows[#rows + 1] = vim.list_extend({ { '     ' } }, r.pieces)
    else
      rows[#rows + 1] = { { r.shut and '  \u{eab6} ' or '  \u{eab4} ', 'ArySideMuted' }, { vim.fs.basename(r.path) }, { '  ' .. ui.short(tabs.folder_of(r.path), math.max(1, w - ui.width(vim.fs.basename(r.path)) - 12)), 'ArySideMuted' }, right = { { tostring(r.count), 'ArySideMuted' } } }
    end
  end
  ui.draw(s.buf, rows)
  ui.choose(s.buf, s.chosen and s.at >= s.top and s.at <= s.top + h and s.at - s.top + head_lines() or nil, 'Side')
end
local function command(query)      -- the replacement comes along, in the words of ripgrep a $ is written as $$
  local how = M.search_how
  local cmd = { 'rg', '--json', '--max-columns', '1000', how.case and '-s' or '-i' }
  if how.word then cmd[#cmd + 1] = '-w' end
  if not how.form then cmd[#cmd + 1] = '-F' end
  if M.replacing then vim.list_extend(cmd, { '-r', how.form and with or (with:gsub('%$', '$$')) }) end
  return vim.list_extend(cmd, { '-e', query })
end
local function new_text(m) return m.replacement and m.replacement.text or not M.search_how.form and with or nil end      -- nil: a ripgrep before 15 does not say it
local function look(query, at)      -- at: the line that is chosen again afterwards
  s.query = query; if not M.todo then last = query end
  if s.job then s.job:kill(9); s.job = nil end
  s.rows, s.at, s.top, s.chosen, s.note = {}, 1, 1, false, ''
  if query == '' and not M.todo then return paint() end
  if fn.executable 'rg' == 0 then s.note = 'needs ripgrep'; return paint() end
  local mine, how, files, hits, tail, by = s, M.search_how, 0, 0, '', nil
  local cmd = vim.list_extend(M.todo and { 'rg', '--json', '--max-columns', '1000', '-e', [[\b(TODO|FIXME|BUG|HACK|XXX)\b]] } or command(query), { '--hidden', '--glob', '!.git', '--sort', 'path', './' })
  local rows, over = {}, false
  local function take(line)
    local ok, r = pcall(vim.json.decode, line)
    if not ok or over then return end
    if r.type == 'begin' and r.data.path.text then by = { path = vim.fs.normalize(mine.root .. '/' .. r.data.path.text:gsub('^%./', '')), count = 0 }; rows[#rows + 1] = by; files = files + 1
    elseif r.type == 'match' and by and r.data.lines.text and r.data.submatches[1] then
      local text = r.data.lines.text:gsub('[\r\n]+$', '')
      local a, b = r.data.submatches[1].start, r.data.submatches[1]['end']
      if M.todo then      -- only behind the sign of a comment, or in a text; and what is typed is looked for in it
        local prose = by.path:find '%.md$' or by.path:find '%.txt$' or not vim.fs.basename(by.path):find '%.'
        if not prose and not text:sub(1, a):find '[/#*;%%"\']' and not text:sub(1, a):find '%-%-' or not text:lower():find(query:lower(), 1, true) then return end
      end
      local new = M.replacing and new_text(r.data.submatches[1]) or ''
      local from = math.max(a - (M.replacing and math.max(4, math.min(18, M.width - 8 - (b - a) - #new)) or 18), 0); while from > 0 and text:byte(from + 1) and text:byte(from + 1) >= 128 and text:byte(from + 1) < 192 do from = from - 1 end
      local head = (from > 0 and '…' or '') .. text:sub(from + 1, a):gsub(from == 0 and '^%s+' or '^$', '')
      rows[#rows + 1] = { path = by.path, text = text, row = r.data.line_number - 1, a = a, b = b, under = by, pieces = { { head }, { text:sub(a + 1, b), M.replacing and 'AryOld' or 'AryMatch' }, { new, 'AryNew' }, { text:sub(b + 1, b + 200) } } }
      by.count = by.count + #r.data.submatches; hits = hits + #r.data.submatches
      if hits >= 5000 then over = true end
    end
  end
  local function show(done)
    if s ~= mine or s.query ~= query then return end
    if M.todo then rows = vim.tbl_filter(function(r) return r.under or r.count > 0 end, rows); files = #vim.tbl_filter(function(r) return r.count end, rows) end
    mine.all = rows
    mine.rows = vim.tbl_filter(function(r) return not r.under or not r.under.shut end, rows)
    mine.note = hits == 0 and (done and 'No results' or '') or ('%d%s result%s in %d file%s'):format(hits, over and '+' or '', hits == 1 and '' or 's', files, files == 1 and '' or 's')
    if done and at and rows[1] then mine.at = math.min(at, #mine.rows); if mine.rows[mine.at].count then mine.at = mine.at + (mine.at < #mine.rows and 1 or -1) end; mine.chosen = true end
    paint()
  end
  mine.job = vim.system(cmd, { cwd = mine.root, stdout = function(_, data)
    if not data then return end
    local lines = vim.split(tail .. data, '\n', { plain = true }); tail = table.remove(lines)
    for _, l in ipairs(lines) do take(l) end
    vim.schedule(function() show(false) end)
  end }, function(r) vim.schedule(function() show(true); if s == mine and s.query == query and r.code == 2 and how.form and hits == 0 then mine.note = 'This is not a valid expression'; paint() end end) end)
end
local function go(keep)
  local r = s and s.rows[s.at]
  if not r then return end
  if r.count then r.shut = not r.shut; s.rows = vim.tbl_filter(function(x) return not x.under or not x.under.shut end, s.all); return paint() end
  paint()
  local buf = tabs.open(r.path, { look = true, row = r.row, column = r.a, stay = keep })
  if not buf then return end
  if not keep then return edit.select({ r.row, r.a }, { r.row, r.b }) end
  local ns = api.nvim_create_namespace 'ary.hit'      -- until something is typed there
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  pcall(api.nvim_buf_set_extmark, buf, ns, r.row, r.a, { end_col = r.b, hl_group = 'CurSearch' })
  api.nvim_create_autocmd({ 'TextChangedI', 'BufLeave', 'CursorMovedI' }, { buffer = buf, once = true, callback = function() api.nvim_buf_clear_namespace(buf, ns, 0, -1) end })
  api.nvim_set_current_win(s.field.win); edit.ready()
end
local replaced = {}      -- by the last replace: { path, before, after }
--- Replace in these files, or in one line of one. What is there now counts, not what the search has seen: an open file as it stands
--- in its window, any other as it is on the disk.
local function replace_in(paths, row)
  local at = row and s.at
  local count, files, left, form = 0, 0, {}, last
  replaced = {}
  for _, path in ipairs(paths) do
    local buf = fn.bufloaded(path) == 1 and fn.bufadd(path)
    local f = not buf and io.open(path, 'rb')
    local before = buf and table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), '\n') or f and f:read 'a' or ''
    if f then f:close() end
    local r = vim.system(vim.list_extend(command(form), { '--encoding', 'none', '-' }), { stdin = before, text = false }):wait()
    local hits, ok = {}, r.code == 0
    for line in (r.stdout or ''):gmatch '[^\n]+' do
      local m = vim.json.decode(line)
      if m.type == 'match' and (not row or m.data.line_number == row + 1) then for _, x in ipairs(m.data.submatches) do
        local from = m.data.absolute_offset + x.start
        hits[#hits + 1] = { row = m.data.line_number - 1, a = x.start, b = x['end'], from = from, to = from + x['end'] - x.start, new = new_text(x) }
        ok = ok and hits[#hits].new ~= nil and before:sub(from + 1, hits[#hits].to) == x.match.text
      end end
    end
    if ok and #hits > 0 then
      local out, at = {}, 1
      for _, h in ipairs(hits) do vim.list_extend(out, { before:sub(at, h.from), h.new }); at = h.to + 1 end
      local after = table.concat(out) .. before:sub(at)
      if buf then
        local was = vim.bo[buf].modified
        api.nvim_buf_call(buf, edit.new_step)
        for i = #hits, 1, -1 do local h = hits[i]; api.nvim_buf_set_text(buf, h.row, h.a, h.row, h.b, vim.split(h.new, '\n')) end
        if not was then tabs.save(buf) end
      else
        local out_file = io.open(path, 'wb')
        ok = out_file and out_file:write(after) and out_file:close()
      end
      if ok then count, files = count + #hits, files + 1; replaced[#replaced + 1] = { path = path, before = before, after = after } end
    end
    if not ok or #hits == 0 then left[#left + 1] = fn.fnamemodify(path, ':.') end
  end
  vim.cmd 'silent! checktime'
  vim.notify(('%d replaced in %d file%s.'):format(count, files, files == 1 and '' or 's') .. (#left > 0 and '\nLeft as it was: ' .. table.concat(left, ', ') or ''), #left > 0 and vim.log.levels.WARN or nil)
  if s then look(last, at) end
end
function M.replace_back()
  local n = 0
  local function plain(text) return (text:gsub('\r\n', '\n'):gsub('\n$', '')) end      -- as the lines of an open file are
  for _, r in ipairs(replaced) do
    local buf = fn.bufloaded(r.path) == 1 and fn.bufadd(r.path)
    if buf and table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), '\n') == plain(r.after) then
      local was = vim.bo[buf].modified
      api.nvim_buf_call(buf, edit.new_step); api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(plain(r.before), '\n')); n = n + 1
      if not was then tabs.save(buf) end
    elseif not buf then
      local f = io.open(r.path, 'rb'); local now = f and f:read 'a'; if f then f:close() end
      local tail = now == r.after .. '\n' and '\n' or ''      -- it was open then and is closed now
      if now == r.after .. tail then f = io.open(r.path, 'wb'); if f then f:write(r.before .. tail); f:close(); n = n + 1 end end
    end
  end
  vim.notify(#replaced == 0 and 'Nothing was replaced in all files before.' or ('Taken back in %d of %d files.'):format(n, #replaced) .. (n < #replaced and ' The others were changed since then.' or ''))
  replaced = {}
  if s then look(last) end
end
local function ask_replace(only)      -- in one file or in all
  local paths, hits = {}, 0
  for _, r in ipairs(s and s.all or {}) do if r.count and (not only or r.path == only) then paths[#paths + 1] = r.path; hits = hits + r.count end end
  if hits == 0 then return end
  ui.confirm(('Replace %d hit%s in %s with "%s"?\n"Take back the last replace" in the list of commands undoes it.'):format(hits, hits == 1 and '' or 's', #paths == 1 and vim.fs.basename(paths[1]) or #paths .. ' files', with), { 'Replace', 'Cancel' }, function(n) if n == 1 then replace_in(paths) end end)
end
local function replace_one()      -- the chosen line or file
  local r = s and s.rows[s.at]
  if not r then return end
  if not s.chosen then s.at, s.chosen = 2, true; return paint() end
  if r.count then ask_replace(r.path) else replace_in({ r.path }, r.row) end
end
M.todo = false      -- the search shows every TODO and FIXME, and what is typed only filters them
function M.todos() M.search('', false, true) end
function M.search(text, replacing, todo)
  if M.todo ~= (todo or false) then M.search_close(); M.close(); M.todo = todo or false end
  if replacing ~= nil and replacing ~= M.replacing then
    M.replacing = replacing
    if s then local was = s.field.text(); M.search_close(); M.close(); return M.search(text or was) end
  end
  local a, b = edit.selection()
  text = text or a and a[1] == b[1] and edit.text(a, b) or last
  if s then api.nvim_set_current_win(s.field.win); s.field.set(text, { 0, #text }); edit.ready(); if text ~= s.query then look(text) end; return end
  tabs.group(); M.close()
  local buf = ui.scratch 'search'
  local win = column(); api.nvim_win_set_buf(win, buf); dress(win, 'search')
  vim.wo[win][0].cursorline = false
  s = { win = win, buf = buf, rows = {}, at = 1, top = 1, note = '', root = fn.getcwd() }
  local wait = vim.uv.new_timer()
  local function move(by) return function() if s and #s.rows > 0 then s.at = s.chosen and math.max(1, math.min(#s.rows, s.at + by)) or 1; s.chosen = true; local h = api.nvim_win_get_height(s.win) - head_lines() - 1; if s.at < s.top then s.top = s.at elseif s.at > s.top + h then s.top = s.at - h end; paint() end end end
  local function flip(name) return function() M.search_how[name] = not M.search_how[name]; vim.cmd.redrawstatus { bang = true }; if s then look(s.field.text()) end end end
  local keys = { ['<Down>'] = move(1), ['<Up>'] = move(-1), ['<PageDown>'] = move(20), ['<PageUp>'] = move(-20), ['<M-c>'] = flip 'case', ['<M-w>'] = flip 'word', ['<M-r>'] = flip 'form' }
  if M.replacing then
    keys['<Tab>'] = function() if s then api.nvim_set_current_win(api.nvim_get_current_win() == s.field.win and s.with.win or s.field.win); edit.ready() end end
    keys['<S-Tab>'], keys['<C-M-CR>'] = keys['<Tab>'], function() ask_replace() end
    s.with = ui.field(win, 2, 1, api.nvim_win_get_width(win) - 6, { hint = 'Replace with', text = with, look = 'NormalFloat:AryField,CursorLine:AryField', enter = replace_one, cancel = function() api.nvim_set_current_win(tabs.group()); edit.ready() end, keys = keys,
      change = function(t) if t ~= with then with = t; wait:start(120, 0, vim.schedule_wrap(function() if s then look(s.field.text()) end end)) end end })
  end
  s.field = ui.field(win, 1, 1, api.nvim_win_get_width(win) - 3, { hint = M.todo and 'Only those with...' or 'Search in all files', text = text, chosen = { 0, #text }, look = 'NormalFloat:AryField,CursorLine:AryField', change = function(q) wait:start(120, 0, vim.schedule_wrap(function() if s then look(q) end end)) end,
    enter = function() if s.chosen then go(false) elseif s.rows[1] then s.at = 2; s.chosen = true; go(false) end end, cancel = function() api.nvim_set_current_win(tabs.group()); edit.ready() end,
    keys = keys })
  ui.surfaces[win] = { menu = function(m)
    local r = m.line > head_lines() and s.rows[s.top + m.line - head_lines() - 1]
    if not r then return end
    s.at, s.chosen = s.top + m.line - head_lines() - 1, true; paint()
    local list = { { 'Open', 'Enter', function() if r.count then tabs.open(r.path) else go(false) end end } }
    if M.replacing then vim.list_extend(list, { '-', { 'Replace in this line', 'Enter', r.count and function() end or replace_one }, { 'Replace in this file...', '', function() ask_replace(r.path) end }, { 'Replace in all files...', 'Ctrl+Alt+Enter', function() ask_replace() end } }); if r.count then table.remove(list, 3) end end
    ui.menu(list)
  end, click = function(m, double) local n = s.top + m.line - head_lines() - 1; if M.replacing and m.line == 3 and m.wincol > api.nvim_win_get_width(win) - 5 then ask_replace() elseif m.line > head_lines() and s.rows[n] then s.at, s.chosen = n, true; go(not double) else api.nvim_set_current_win(s.field.win); edit.ready() end end, wheel = function(by) s.top = s.top + by; paint() end }
  function _G.ArySearchCase() vim.schedule(flip 'case') end
  function _G.ArySearchWord() vim.schedule(flip 'word') end
  function _G.ArySearchForm() vim.schedule(flip 'form') end
  function _G.ArySearchReplace() vim.schedule(function() M.search(nil, not M.replacing) end) end
  if text ~= '' or M.todo then look(text) else paint() end
end

-- ---- the panel below: the terminal, a build, a program that runs, the console of the debugger

local panels, shown, height = {}, 'terminal', nil      -- name: its buffer
local NAMES = { 'terminal', 'build', 'run', 'console' }
local function there(name) return panels[name] and api.nvim_buf_is_valid(panels[name]) end
local function panel() for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do if vim.w[w].ary_panel then return w end end end
function M.panel_head()
  local out = ''
  for i, name in ipairs(NAMES) do if there(name) then out = out .. ("%%%d@v:lua.require'ary.side'.panel_press@%%#%s#  %s%%X"):format(i, name == shown and 'AryPanel' or 'AryPanelOff', name:upper()) end end
  return out .. '  %#AryPanelOff#%{fnamemodify(getcwd(), ":~")}%=%#AryPanelOff#%@v:lua.AryTermNew@ \u{ea60} %X%@v:lua.AryTermEnd@ \u{ea81} %X%@v:lua.AryTermHide@ × %X '
end
function M.panel_press(i) vim.schedule(function() M.panel(NAMES[i], nil, true) end) end
function M.terminal_hide() local w = panel(); if w then height = api.nvim_win_get_height(w); local here = api.nvim_get_current_win() == w; api.nvim_win_close(w, true); if here then api.nvim_set_current_win(tabs.group()) end; edit.ready() end end
--- Show one of them, or a new buffer under that name. focus: the cursor goes there.
function M.panel(name, buf, focus)
  local w, from, old = panel(), api.nvim_get_current_win(), buf and buf ~= panels[name] and there(name) and panels[name]
  if buf then panels[name] = buf end
  shown = name
  if w then api.nvim_win_set_buf(w, panels[name])
  else
    local file = tabs.group()
    -- Under all files, beside what stands at the left and right of them, as in Code.
    local side, beside = M.window(), nil
    for _, x in ipairs(api.nvim_tabpage_list_wins(0)) do if vim.w[x].ary_beside then beside = x end end
    local wide = {}; for _, x in pairs { side, beside } do wide[x] = api.nvim_win_get_width(x) end
    w = api.nvim_open_win(panels[name], false, { split = 'below', win = -1, height = height or math.floor(vim.o.lines * .3) })
    vim.w[w].ary_panel = true
    tabs.last = file
    if side then api.nvim_win_call(side, function() vim.cmd 'wincmd H' end) end
    if beside then api.nvim_win_call(beside, function() vim.cmd 'wincmd L' end) end
    for x, n in pairs(wide) do api.nvim_win_set_width(x, n) end
    if s then for i, f in ipairs { s.field, s.with } do api.nvim_win_set_config(f.win, { relative = 'win', win = side, row = i, col = 1 }) end end
    api.nvim_win_set_height(w, height or math.floor(vim.o.lines * .3))
  end
  if old then api.nvim_buf_delete(old, { force = true }) end      -- after the new one stands in the window, or that would close
  local o = vim.wo[w][0]
  o.number, o.signcolumn, o.statuscolumn, o.cursorline, o.winfixheight, o.list, o.winbar, o.scrolloff, o.sidescrolloff = false, 'no', '', false, true, false, "%{%v:lua.require'ary.side'.panel_head()%}", 0, 0
  if focus then api.nvim_set_current_win(w) elseif api.nvim_win_is_valid(from) then api.nvim_set_current_win(from) end
  edit.ready()
  return w
end
--- What a program in here is told. What the window of kitty says about itself is not true for it.
function M.env(more)
  local env = vim.tbl_extend('force', fn.environ(), { TERM = 'xterm-256color' }, more or {})
  for key in pairs(env) do if key:find '^KITTY' or key:find '^NVIM' or key == 'VIMRUNTIME' or key == 'VIM' or key == 'MYVIMRC' then env[key] = nil end end
  return env
end
--- A program in the panel. how: cwd, focus, ended(code). When it is over the cursor goes back to the file, and what it wrote stays.
function M.start(name, cmd, how)
  local buf = ui.scratch 'terminal'
  vim.bo[buf].bufhidden = 'hide'
  M.panel(name, buf, true)
  fn.jobstart(cmd, { term = true, cwd = how.cwd or fn.getcwd(), env = M.env(how.env), clear_env = true, on_exit = function(_, code) vim.schedule(function()
    if api.nvim_get_current_buf() == buf then api.nvim_set_current_win(tabs.group()); edit.ready() end
    if how.ended then how.ended(code, buf) end
  end) end })
  vim.keymap.set('n', '<LeftRelease>', function() vim.schedule(edit.ready) end, { buffer = buf })      -- a click, and not a selection
  if not how.focus then edit.normal 'G'; api.nvim_set_current_win(tabs.group()) end      -- at the end, or the panel would not go along with what comes
  edit.ready()
  return buf
end
local function drop(name)      -- away with one of them, the terminal takes its place or the panel closes
  local buf = panels[name]; panels[name] = nil
  if shown == name and panel() then if there 'terminal' then M.panel('terminal', nil, false) else shown = 'terminal'; M.terminal_hide() end end
  if buf and api.nvim_buf_is_valid(buf) then api.nvim_buf_delete(buf, { force = true }) end
end
function M.terminal(dir)
  if there 'terminal' then
    M.panel('terminal', nil, true)
    if dir then fn.chansend(vim.bo[panels.terminal].channel, 'cd ' .. fn.shellescape(dir) .. '\r') end
  else M.start('terminal', { vim.o.shell }, { cwd = dir, focus = true, ended = function(_, buf) if panels.terminal == buf then drop 'terminal' elseif api.nvim_buf_is_valid(buf) then api.nvim_buf_delete(buf, { force = true }) end end }) end
end
function M.terminal_focus() if panel() and panel() == api.nvim_get_current_win() then M.terminal_hide() elseif there(shown) then M.panel(shown, nil, true) else M.terminal() end end

function M.setup()
  local ok, plugin = pcall(require, 'nvim-tree')
  if ok then
    plugin.setup {
      on_attach = tree_keys, hijack_netrw = false, disable_netrw = false, hijack_directories = { enable = false }, hijack_cursor = true, select_prompts = true,
      view = { width = M.width, signcolumn = 'no', preserve_window_proportions = true },
      renderer = { root_folder_label = false, highlight_git = 'name', highlight_clipboard = 'name', special_files = {}, symlink_destination = false, indent_width = 2,
        icons = { padding = { folder_arrow = ' ' }, show = { file = false, folder = false, git = false, modified = false, diagnostics = false, bookmarks = false }, glyphs = { folder = { arrow_closed = '\u{eab6}', arrow_open = '\u{eab4}' } } } },
      filters = { git_ignored = false, dotfiles = false, custom = { '^\\.git$' } }, git = { timeout = 1500 }, notify = { threshold = vim.log.levels.WARN },
      actions = { open_file = { resize_window = false, window_picker = { enable = false } }, change_dir = { enable = false } },
    }
    tree = true
  end
  local later = function(call) return function() vim.schedule(call) end end
  function _G.AryNewFile() vim.schedule(function() M.create 'file' end) end
  function _G.AryNewFolder() vim.schedule(function() M.create 'folder' end) end
  _G.ArySideSearch, _G.ArySideFiles, _G.ArySideGit = later(function() M.search '' end), later(function() M.files() end), later(function() require('ary.git').open() end)
  function _G.ArySideMore() vim.schedule(function() ui.menu { { 'New file...', '', function() M.create('file', fn.getcwd()) end }, { 'New folder...', '', function() M.create('folder', fn.getcwd()) end }, '-', { 'Run and debug', 'Ctrl+Shift+D', function() require('ary.debug').open() end }, { 'TODO and FIXME', 'Ctrl+Alt+T', M.todos }, { 'Bookmarks...', '', function() require('ary.marks').books() end }, { 'Claude Code', 'Ctrl+Esc', function() require('ary.claude').toggle() end }, '-', { 'Open another folder...', '', function() require('ary.folders').choose() end }, { 'Fold all folders', '', function() api_tree().tree.collapse_all() end }, { 'Read again', '', again }, '-', { 'Hide the list', 'Ctrl+B', M.toggle } } end) end
  _G.AryTermHide = later(M.terminal_hide)
  _G.AryTermEnd = later(function() local job = there(shown) and vim.bo[panels[shown]].channel or 0; if job > 0 and fn.jobwait({ job }, 0)[1] == -1 then fn.jobstop(job) elseif shown == 'console' then M.terminal_hide() else drop(shown) end end)
  _G.AryTermNew = later(function() panels.terminal = nil; M.terminal() end)
  local group = api.nvim_create_augroup('ary.side', {})
  api.nvim_create_autocmd('BufEnter', { group = group, callback = function() vim.schedule(M.follow) end })
  api.nvim_create_autocmd({ 'CursorMoved', 'BufEnter', 'TextChanged' }, { group = group, callback = function(e) if vim.b[e.buf].ary == 'files' then mark() end end })
  api.nvim_create_autocmd('User', { group = group, pattern = 'AryColours', callback = mark })
  api.nvim_create_autocmd('WinResized', { group = group, callback = function() if s and api.nvim_win_is_valid(s.win) then for i, f in ipairs { s.field, s.with } do api.nvim_win_set_config(f.win, { width = math.max(8, api.nvim_win_get_width(s.win) - 3 * i) }) end; paint() end end })
  api.nvim_create_autocmd('WinClosed', { group = group, callback = function(e) if s and tonumber(e.match) == s.win then vim.schedule(M.search_close) end end })
end

return M
