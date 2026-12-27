-- Files as tabs. Each part of a split has tabs of its own, drawn in the line above it, so they begin beside the list of files.
-- Also what belongs to a file as a whole: open, save, close, and the question about what is not saved.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit = require 'ary.ui', require 'ary.edit'
local groups = {}      -- window: { list = buffers from left to right, recent = the same, last used first, look = one only looked at }
local closed = {}      -- paths, for Ctrl+Shift+T

function M.is_group(win) return api.nvim_win_is_valid(win) and api.nvim_win_get_config(win).relative == '' and vim.bo[api.nvim_win_get_buf(win)].buftype ~= 'terminal' and not vim.w[win].ary_side and not vim.w[win].ary_panel and not vim.w[win].ary_beside and vim.bo[api.nvim_win_get_buf(win)].filetype ~= 'NvimTree' end
function M.groups() return vim.tbl_filter(M.is_group, api.nvim_tabpage_list_wins(0)) end
function M.group()      -- the part of the split that was used last
  if M.is_group(M.last or -1) then return M.last end
  local all = M.groups()
  if not all[1] then
    vim.cmd 'botright vsplit'
    local win = api.nvim_get_current_win()
    vim.w[win].ary_side, vim.wo[win].winfixwidth, vim.wo[win].winfixbuf = nil, false, false
    api.nvim_win_set_buf(win, M.welcome())
    all = { win }
  end
  M.last = all[1]
  return M.last
end
local function of(win) groups[win] = groups[win] or { list = {}, recent = {} }; return groups[win] end
local function has(list, buf) for i, b in ipairs(list) do if b == buf then return i end end end
local function drop(list, buf) local i = has(list, buf); if i then table.remove(list, i) end end
function M.buffer() return api.nvim_win_get_buf(M.group()) end
function M.path(buf) local name = api.nvim_buf_get_name(buf or M.buffer()); return name ~= '' and vim.b[buf or M.buffer()].ary == nil and name or nil end
function M.name(buf) local name = api.nvim_buf_get_name(buf); return vim.b[buf].ary_title or name ~= '' and fn.fnamemodify(name, ':t') or vim.b[buf].ary_name or 'Untitled' end
function M.list(win) return of(win).list end
function M.recently(win) return of(win).recent end

-- ---- nothing open

function M.welcome()
  local buf = ui.scratch 'welcome'
  vim.bo[buf].modifiable = false
  return buf
end
local HINTS = { { 'Show all commands', 'Ctrl', 'Shift', 'P' }, { 'Go to a file', 'Ctrl', 'P' }, { 'Find in all files', 'Ctrl', 'Shift', 'F' }, { 'New file', 'Ctrl', 'N' }, { 'Terminal', 'Ctrl', '`' }, { 'File list', 'Ctrl', 'B' } }
local function show_welcome(win)
  local buf = api.nvim_win_get_buf(win)
  if vim.b[buf].ary ~= 'welcome' then return end
  local w, h, rows = api.nvim_win_get_width(win), api.nvim_win_get_height(win), {}
  for _ = 1, math.max(0, math.floor((h - #HINTS * 2) / 2)) do rows[#rows + 1] = { { '' } } end
  for _, hint in ipairs(HINTS) do
    local row = { { (' '):rep(math.max(0, math.floor(w / 2) - 1 - ui.width(hint[1]))) }, { hint[1], 'AryHint' }, { '  ' } }
    for i = 2, #hint do row[#row + 1] = { ' ' .. hint[i] .. ' ', 'AryHintKey' }; if i < #hint then row[#row + 1] = { ' + ', 'AryHint' } end end
    rows[#rows + 1] = row; rows[#rows + 1] = { { '' } }
  end
  ui.draw(buf, vim.list_slice(rows, 1, h))
end

-- ---- open

local LOOK = { number = true, cursorline = true, signcolumn = 'yes:1', list = true }
function M.dress(win)
  local plain = vim.b[api.nvim_win_get_buf(win)].ary == 'welcome'
  for name, value in pairs(LOOK) do api.nvim_set_option_value(name, type(value) == 'boolean' and value and not plain or type(value) ~= 'boolean' and (plain and 'no' or value) or false, { win = win, scope = 'local' }) end
  vim.wo[win][0].statuscolumn = plain and '' or "%@v:lua.require'ary.coding'.margin@%{%v:lua.require'ary.marks'.glyph()%}%=%l %s%X"
  vim.wo[win][0].winbar = "%{%v:lua.require'ary.tabs'.bar()%}"
  vim.wo[win][0].cursorlineopt = vim.wo[win].diff and 'number' or 'both'      -- in a comparison it would be a line under the text
  if plain then show_welcome(win) end
end

--- how: look = only looked at (the next one looked at takes its place), row and column from 0, stay = the cursor stays where it is
function M.open(path, how)
  how = how or {}
  path = vim.fs.normalize(vim.fs.abspath(path))
  local stat = vim.uv.fs_stat(path)
  if stat and stat.type == 'directory' then return require('ary.folders').open(path) end
  if stat and stat.size > 0 and not vim.uv.fs_access(path, 'R') then vim.notify(path .. ' may not be read by you.', vim.log.levels.WARN); return end
  if stat and stat.type == 'file' and fn.bufloaded(path) == 0 then
    local f = io.open(path, 'rb'); local head = f and f:read(8000) or ''; if f then f:close() end
    if head:find('\0', 1, true) and not head:find '^[\254\255][\254\255]' then
      if how.look then vim.notify(vim.fs.basename(path) .. ' is not text. A double click opens it with its own program.') else vim.ui.open(path) end
      return
    end
  end
  local win = how.win or M.group()
  local buf = fn.bufadd(path)
  vim.bo[buf].buflisted = true
  local g, new = of(win), not has(of(win).list, buf)
  local old = g.look
  if how.look and new then g.look = buf elseif not how.look and g.look == buf then g.look = nil end
  api.nvim_win_set_buf(win, buf)
  if how.look and new and old and old ~= buf and not vim.bo[old].modified then M.forget(old, win) end
  if how.row then
    local row = math.min(how.row, api.nvim_buf_line_count(buf) - 1)
    api.nvim_win_set_cursor(win, { row + 1, math.min(how.column or 0, #(api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or '')) })
    api.nvim_win_call(win, function() edit.normal 'zz' end)
  end
  if not how.stay then api.nvim_set_current_win(win); edit.ready() end
  return buf
end
function M.new() local win = M.group(); api.nvim_set_current_win(win); local buf = api.nvim_create_buf(true, false); vim.b[buf].ary_name = 'Untitled-' .. buf; api.nvim_win_set_buf(win, buf); edit.ready() end
function M.keep() local g = of(M.group()); if g.look == M.buffer() then g.look = nil; vim.cmd.redrawstatus { bang = true } end end
function M.only(win, buf) groups[win] = { list = { buf }, recent = { buf } }; M.dress(win) end      -- a new window has the tabs of the one it came from for a moment
function M.split(way)
  local win = M.group()
  api.nvim_set_current_win(win)
  local buf, at = api.nvim_win_get_buf(win), api.nvim_win_get_cursor(win)
  local new = api.nvim_open_win(buf, true, { split = way or 'right', win = win })
  groups[new] = { list = vim.b[buf].ary == nil and { buf } or {}, recent = { buf } }
  M.dress(new); pcall(api.nvim_win_set_cursor, new, at)
  M.last = new
  edit.ready()
end

-- ---- save

local function to_disk(buf, path, force)
  local ok, why = pcall(api.nvim_buf_call, buf, function() vim.cmd((path and 'saveas' or 'write') .. (force and '!' or '') .. ' ++p ' .. (path and fn.fnameescape(path) or '')) end)
  if not ok then vim.notify('Not saved: ' .. tostring(why):gsub('^.-E%d+: ', ''):gsub('^Vim%(%w+%):', ''), vim.log.levels.ERROR) end
  return ok
end
function M.save(buf, done)
  buf = buf or M.buffer()
  done = done or function() end
  if vim.b[buf].ary then return done(false) end
  if api.nvim_buf_get_name(buf) == '' then return M.save_as(buf, done) end
  local path = api.nvim_buf_get_name(buf)
  local stat, known = vim.uv.fs_stat(path), vim.b[buf].ary_time
  if stat and known and (stat.mtime.sec .. '.' .. stat.mtime.nsec) ~= known then
    return ui.confirm(M.name(buf) .. ' was changed by another program since you opened it.\nSaving writes over what is there now.', { 'Overwrite', 'Take the other one', 'Cancel' }, function(n)
      if n == 1 then done(to_disk(buf, nil, true)) elseif n == 2 then api.nvim_buf_call(buf, function() vim.cmd 'edit!' end); done(false) else done(false) end
    end)
  end
  local ok = to_disk(buf, nil, true)
  if ok then for _, g in pairs(groups) do if g.look == buf then g.look = nil end end end
  done(ok)
end
function M.save_as(buf, done)
  buf = buf or M.buffer()
  local now = api.nvim_buf_get_name(buf)
  local start = now ~= '' and now or fn.getcwd() .. '/'
  ui.ask({ prompt = 'Save as', default = fn.fnamemodify(start, ':~') .. (now == '' and '' or ''), chosen = { #fn.fnamemodify(start, ':~:h') + 1, #fn.fnamemodify(start, ':~') } }, function(path)
    if not path or path == '' or path:sub(-1) == '/' then return done and done(false) end
    path = vim.fs.normalize(path); path = path:sub(1, 1) == '/' and path or fn.getcwd() .. '/' .. path
    local function go() local ok = to_disk(buf, path, true); if ok then api.nvim_buf_call(buf, function() vim.cmd 'filetype detect' end) end; if done then done(ok) end end
    if path ~= now and vim.uv.fs_stat(path) then ui.confirm(vim.fs.basename(path) .. ' is there already.\nIts content would be replaced.', { 'Replace', 'Cancel' }, function(n) if n == 1 then go() elseif done then done(false) end end) else go() end
  end)
end
function M.unsaved() return vim.tbl_filter(function(b) return api.nvim_buf_is_loaded(b) and vim.bo[b].modified and vim.bo[b].buftype == '' and vim.b[b].ary == nil end, api.nvim_list_bufs()) end
function M.save_all(done)
  local left = M.unsaved()
  local function next() local buf = table.remove(left, 1); if not buf then return done and done(true) end; M.save(buf, function(ok) if ok then next() elseif done then done(false) end end) end
  next()
end

-- ---- close

--- Out of the tabs of one part. The next one is the one used before it.
function M.forget(buf, win)
  local g = of(win)
  drop(g.list, buf); drop(g.recent, buf)
  if g.look == buf then g.look = nil end
  if api.nvim_win_is_valid(win) and api.nvim_win_get_buf(win) == buf then
    local next = g.recent[1] or g.list[#g.list]
    if next then api.nvim_win_set_buf(win, next)
    elseif #M.groups() > 1 then groups[win] = nil; api.nvim_win_close(win, true)
    else api.nvim_win_set_buf(win, M.welcome()) end
  end
  for w, other in pairs(groups) do if w ~= win and api.nvim_win_is_valid(w) and has(other.list, buf) then return end end
  if api.nvim_buf_is_valid(buf) then
    if M.path(buf) then drop(closed, M.path(buf)); closed[#closed + 1] = M.path(buf) end
    api.nvim_buf_delete(buf, { force = true })
  end
  vim.cmd.redrawstatus { bang = true }
end
function M.close(buf, win, done)
  win = win or M.group(); buf = buf or api.nvim_win_get_buf(win)
  done = done or function() end
  if vim.b[buf].ary == 'welcome' then if #M.groups() > 1 then groups[win] = nil; api.nvim_win_close(win, true) end; edit.ready(); return done(true) end
  local elsewhere = false
  for w, g in pairs(groups) do elsewhere = elsewhere or w ~= win and api.nvim_win_is_valid(w) and has(g.list, buf) ~= nil end
  local function go() M.forget(buf, win); if M.is_group(win) and ui.surfaces[api.nvim_get_current_win()] == nil and api.nvim_win_get_config(0).relative ~= '' then api.nvim_set_current_win(win) end; edit.ready(); done(true); if require('ary.folders').alone and vim.b[M.buffer()].ary == 'welcome' then M.quit() end end
  if not vim.bo[buf].modified or elsewhere then return go() end
  ui.confirm(('Do you want to save the changes to %s?'):format(M.name(buf)) .. '\nThey are lost if you do not save them.', { 'Save', "Don't save", 'Cancel' }, function(n)
    if n == 1 then M.save(buf, function(ok) if ok then go() else done(false) end end) elseif n == 2 then go() else done(false) end
  end)
end
function M.close_many(list, win) local buf = table.remove(list, 1); if buf then M.close(buf, win, function(ok) if ok then M.close_many(list, win) end end) end end
function M.reopen() local path = table.remove(closed); if path then M.open(path) end end
function M.quit()
  local function go() require('ary.folders').leave(); vim.cmd 'qall!' end
  local n = #M.unsaved()
  if n == 0 then return go() end
  local names = vim.tbl_map(M.name, vim.list_slice(M.unsaved(), 1, 6))
  ui.confirm(n == 1 and ('Do you want to save the changes to %s?'):format(names[1]) .. '\nThey are lost if you do not save them.' or ('Do you want to save the changes to %d files?\n%s'):format(n, table.concat(names, '\n')), { n == 1 and 'Save' or 'Save all', "Don't save", 'Cancel' }, function(k)
    if k == 1 then M.save_all(function(ok) if ok then go() end end) elseif k == 2 then go() end
  end)
end

-- ---- go from one to the other

function M.beside(by) local win = M.group(); local l = M.list(win); local i = has(l, api.nvim_win_get_buf(win)); if i then api.nvim_win_set_buf(win, l[(i - 1 + by) % #l + 1]); api.nvim_set_current_win(win); edit.ready() end end
function M.number(n) local win = M.group(); local buf = M.list(win)[n]; if buf then api.nvim_win_set_buf(win, buf); api.nvim_set_current_win(win); edit.ready() end end
function M.shift(by) local l = M.list(M.group()); local i = has(l, M.buffer()); if i and l[i + by] then l[i], l[i + by] = l[i + by], l[i]; vim.cmd.redrawstatus { bang = true } end end
--- Ctrl+Tab: the one used before. Again within a second: the one before that. A terminal does not say when Ctrl is let go.
local round
function M.recent(by)
  local win = M.group()
  local now = vim.uv.now()
  if not round or round.win ~= win or now - round.time > 1000 then round = { win = win, list = vim.deepcopy(of(win).recent), at = 1 } end
  round.time = now
  if #round.list < 2 then return end
  round.at = (round.at - 1 + by) % #round.list + 1
  api.nvim_win_set_buf(win, round.list[round.at]); api.nvim_set_current_win(win); edit.ready()
end
function M.other() local all = M.groups(); for i, w in ipairs(all) do if w == M.group() then api.nvim_set_current_win(all[i % #all + 1]); edit.ready(); return end end end

-- ---- drawn

local function clean(text) return (text:gsub('%%', '%%%%')) end
local function click(name, id, text) return ('%%%d@v:lua.%s@%s%%X'):format(id, name, text) end
function M.folder_of(path)
  local root, dir = fn.getcwd(), vim.fs.dirname(path)
  if dir == root then return '' end
  return vim.startswith(dir, root .. '/') and dir:sub(#root + 2) or fn.fnamemodify(dir, ':~')
end
function M.bar()
  local win = api.nvim_get_current_win()
  local room, g, open = api.nvim_win_get_width(win), of(win), api.nvim_win_get_buf(win)
  local c = require('ary.colours').now
  local parts, at = {}, 1
  for i, buf in ipairs(g.list) do
    if api.nvim_buf_is_valid(buf) then
      local on, name = buf == open, M.name(buf)
      for _, other in ipairs(g.list) do if other ~= buf and api.nvim_buf_is_valid(other) and M.name(other) == name and M.path(buf) then name = name .. '  ' .. vim.fs.basename(vim.fs.dirname(M.path(buf))) break end end
      if on then at = #parts + 1 end
      local look = on and 'AryTabOpen' or 'AryTab'
      local mark = vim.bo[buf].modified and '●' or '×'
      local lead = on and c.tabLine == 'top' and '%#AryTabMark#▎' or ('%%#%s# '):format(look)
      local tail = on and (c.lean and '%#AryTabEdge#\u{e0bc}' or c.round and '%#AryTabEdge#\u{e0b4}') or '%#AryTabLine#│'
      parts[#parts + 1] = { text = click('AryTab', buf, lead .. ('%%#%s# '):format(look) .. (g.look == buf and '%#' .. look .. 'Look#' or '') .. clean(name) .. ('%%#%s#  '):format(look)) .. click('AryTabClose', buf, mark .. ' ') .. tail, wide = ui.width(name) + 8 }
    end
  end
  local buttons = vim.b[open].claudecode_diff_tab_name and click('AryAnswer', 1, '%#AryChip# \u{eab2} Take ') .. click('AryAnswer', 0, '%#AryBar# × Leave ') or (require('ary.run').can(open) and click('AryRun', 0, ' \u{eb2c} ') or '') .. click('ArySplit', 0, ' \u{eb56} ') .. click('AryMore', 0, ' ⋯ ')
  room = room - ui.width((buttons:gsub('%%#.-#', ''):gsub('%%%d*@.-@', ''):gsub('%%X', ''))) - 1
  -- As many as there is room for, the open one among them.
  local from, used = at, parts[at] and parts[at].wide or 0
  while from > 1 and used + parts[from - 1].wide <= room - 4 do from = from - 1; used = used + parts[from].wide end
  local to = at
  while to < #parts and used + parts[to + 1].wide <= room - 4 do to = to + 1; used = used + parts[to].wide end
  local out = from > 1 and click('AryTabMore', -1, '%#AryBarOn#‹ ') or ''
  for i = from, math.min(to, #parts) do out = out .. parts[i].text end
  if to < #parts then out = out .. click('AryTabMore', 1, '%#AryBarOn# ›') end
  local path = M.path(open)
  local way = path and M.folder_of(path):gsub('/', ' › ') or ''
  if way ~= '' and ui.width(way) + 4 < room - used - 6 then way = '%#AryBar#' .. clean(way) .. '  ' else way = '' end
  return out .. '%#AryBar#%=' .. way .. '%#AryBar#' .. buttons
end
function M.title() local buf = M.is_group(M.last or -1) and api.nvim_win_get_buf(M.last); local root = fn.fnamemodify(fn.getcwd(), ':t'); return (buf and vim.b[buf].ary == nil and (vim.bo[buf].modified and '● ' or '') .. M.name(buf) .. ' - ' or '') .. root end

function M.setup()
  local function here() return fn.getmousepos().winid end
  function _G.AryTab(buf, clicks, button)
    local win = here(); if not groups[win] then return end
    if button == 'm' then vim.schedule(function() M.close(buf, win) end)
    elseif button == 'l' then api.nvim_win_set_buf(win, buf); api.nvim_set_current_win(win); if clicks == 2 then of(win).look = nil end; edit.ready()
    elseif button == 'r' then
      local others = function(test) local i = has(M.list(win), buf); local l = {}; for k, b in ipairs(M.list(win)) do if test(k, i, b) then l[#l + 1] = b end end; M.close_many(l, win) end
      local path = M.path(buf)
      vim.schedule(function() ui.menu(vim.list_extend({ { 'Close', 'Ctrl+W', function() M.close(buf, win) end }, { 'Close others', '', function() others(function(k, i) return k ~= i end) end }, { 'Close to the right', '', function() others(function(k, i) return k > i end) end }, { 'Close saved', '', function() others(function(_, _, b) return not vim.bo[b].modified end) end } },
        path and { '-', { 'Copy path', '', function() fn.setreg('+', path) end }, { 'Show in file list', '', function() require('ary.side').reveal(path) end }, { 'Open in file manager', '', function() require('ary.side').show_outside(path) end }, '-', { 'Split right', 'Ctrl+\\', function() api.nvim_win_set_buf(win, buf); M.last = win; M.split() end } } or {})) end)
    end
  end
  function _G.AryTabClose(buf, _, button) local win = here(); if button == 'r' then return _G.AryTab(buf, 1, button) end; vim.schedule(function() M.close(buf, win) end) end
  function _G.AryTabMore(way) M.last = here(); M.beside(way) end
  function _G.AryRun(_, _, button) M.last = here(); vim.schedule(function() if button == 'r' then ui.menu(require('ary.run').menu()) else require('ary.run').run() end end) end
  function _G.AryAnswer(yes) M.last = here(); vim.schedule(function() require('ary.claude').answer(yes == 1) end) end
  function _G.ArySplit() M.last = here(); vim.schedule(function() M.split() end) end
  function _G.AryMore() local win = here(); vim.schedule(function() M.last = win; ui.menu { { 'Close all', '', function() M.close_many(vim.deepcopy(M.list(win)), win) end }, { 'Close saved', '', function() M.close_many(vim.tbl_filter(function(b) return not vim.bo[b].modified end, M.list(win)), win) end }, '-', { 'Split right', 'Ctrl+\\', function() M.split() end }, { 'Split down', '', function() M.split 'below' end }, '-', { 'Send to Claude Code', 'Alt+K', function() require('ary.claude').send() end }, '-', unpack(require('ary.run').menu()) } end) end

  local group = api.nvim_create_augroup('ary.tabs', {})
  local function on(events, call) api.nvim_create_autocmd(events, { group = group, callback = call }) end
  local function seen()
    local win = api.nvim_get_current_win()
    if not M.is_group(win) then return end
    M.last = win
    local buf = api.nvim_win_get_buf(win)
    if vim.b[buf].ary == nil then
      local g = of(win)
      if not has(g.list, buf) then local before = has(g.list, g.recent[1]); table.insert(g.list, before and before + 1 or #g.list + 1, buf) end
      drop(g.recent, buf); table.insert(g.recent, 1, buf)
    end
    M.dress(win)
  end
  on({ 'BufWinEnter', 'WinEnter', 'BufEnter' }, function() seen(); for _, w in ipairs(M.groups()) do if vim.wo[w].winbar == '' then M.dress(w) end end end)
  on({ 'WinClosed' }, function(e) groups[tonumber(e.match)] = nil end)
  on({ 'WinResized', 'VimResized' }, function() for _, w in ipairs(M.groups()) do show_welcome(w) end end)
  on({ 'BufReadPost', 'BufWritePost', 'FileChangedShellPost' }, function(e) local s = vim.uv.fs_stat(api.nvim_buf_get_name(e.buf)); vim.b[e.buf].ary_time = s and s.mtime.sec .. '.' .. s.mtime.nsec or nil; vim.bo[e.buf].readonly = false end)
  -- Changed by another program: taken over when nothing here is lost by it, asked at the next save otherwise.
  on('FileChangedShell', function(e) vim.v.fcs_choice = not vim.bo[e.buf].modified and vim.v.fcs_reason ~= 'deleted' and 'reload' or '' end)
  -- A file that is changed is no longer only looked at. One that a rename has changed out of sight gets a tab.
  api.nvim_create_autocmd('OptionSet', { group = group, pattern = 'modified', callback = function(e)
    local buf = e.buf ~= 0 and e.buf or api.nvim_get_current_buf()
    if not vim.bo[buf].modified or vim.b[buf].ary or vim.bo[buf].buftype ~= '' then return end
    local seen = false
    for w, g in pairs(groups) do if g.look == buf then g.look = nil end; seen = seen or api.nvim_win_is_valid(w) and has(g.list, buf) ~= nil end
    if not seen and M.path(buf) then vim.bo[buf].buflisted = true; table.insert(of(M.group()).list, buf); vim.cmd.redrawstatus { bang = true } end
  end })
  local function looks() for _, name in ipairs { 'AryTab', 'AryTabOpen' } do api.nvim_set_hl(0, name .. 'Look', vim.tbl_extend('force', api.nvim_get_hl(0, { name = name }), { italic = true })) end end
  api.nvim_create_autocmd('User', { group = group, pattern = 'AryColours', callback = looks })
  looks()
end

return M
