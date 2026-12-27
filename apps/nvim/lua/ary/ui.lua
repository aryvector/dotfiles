-- The boxes: a line to type in, a list to choose from, a question with buttons, a menu, a short message.
-- One surface holds the drawing and one field, a window of one line, lies on it and has the cursor. So all typing keys work in it.
local M = {}
local api, fn = vim.api, vim.fn
local ns, rowns = api.nvim_create_namespace 'ary.ui', api.nvim_create_namespace 'ary.row'
M.surfaces = {}      -- window: { click(mouse), wheel(rows) }. keys.lua asks here first where the mouse was pressed

local function c() return require('ary.colours').now end
function M.width(text) return api.nvim_strwidth(text) end
function M.short(text, room)      -- without its beginning when it is too long
  if M.width(text) <= room then return text end
  local n = fn.strchars(text)
  return '…' .. fn.strcharpart(text, n - math.max(room - 1, 0))
end

function M.scratch(name)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden, vim.b[buf].ary = 'wipe', name
  return buf
end

function M.float(buf, spec, look)
  local enter = spec.enter or false
  spec.enter = nil
  local win = api.nvim_open_win(buf, enter, vim.tbl_extend('force', { relative = 'editor', style = 'minimal', border = spec.zindex == 60 and 'none' or c().round and 'rounded' or 'single', zindex = 50 }, spec))
  vim.wo[win].winhighlight, vim.wo[win].wrap, vim.wo[win].winfixbuf = look or 'NormalFloat:NormalFloat,CursorLine:NormalFloat', false, true
  return win
end

--- The marks round a chosen line: leaning ends, round ends, or a bar before it, as the theme has them.
local ENDS = { lean = { '\u{e0ba}', '\u{e0bc}' }, pill = { '\u{e0b6}', '\u{e0b4}' }, bar = { '\u{258e}' } }
function M.choose(buf, line, ground)
  api.nvim_buf_clear_namespace(buf, rowns, 0, -1)
  if not line then return end
  api.nvim_buf_set_extmark(buf, rowns, line, 0, { line_hl_group = 'AryRow', priority = 20 })
  local ends = ENDS[c().chosen] or {}
  local look = c().chosen == 'bar' and 'AryRowBar' or 'AryRow' .. ground
  if ends[1] then api.nvim_buf_set_extmark(buf, rowns, line, 0, { virt_text = { { ends[1], look } }, virt_text_pos = 'overlay', priority = 300 }) end
  if ends[2] then api.nvim_buf_set_extmark(buf, rowns, line, 0, { virt_text = { { ends[2], look } }, virt_text_pos = 'right_align', priority = 300 }) end
end

--- Lines made of { text, group } pieces. row.right stands at the right end.
function M.draw(buf, rows, from)
  local lines = {}
  for i, row in ipairs(rows) do local all = {}; for k, piece in ipairs(row) do all[k] = piece[1] end; lines[i] = table.concat(all):gsub('\n', ' ') end
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, from or 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  api.nvim_buf_clear_namespace(buf, ns, from or 0, -1)
  for i, row in ipairs(rows) do
    local at, line = 0, (from or 0) + i - 1
    for _, piece in ipairs(row) do
      if piece[2] and #piece[1] > 0 then api.nvim_buf_set_extmark(buf, ns, line, at, { end_col = at + #piece[1], hl_group = piece[2], priority = 200 }) end
      at = at + #piece[1]
    end
    if row.right then api.nvim_buf_set_extmark(buf, ns, line, 0, { virt_text = vim.list_extend(vim.deepcopy(row.right), { { '  ' } }), virt_text_pos = 'right_align', hl_mode = 'combine', priority = 200 }) end
  end
end

--- A line to type in, over another window, or how.tall lines, where Enter is only a new line. Returns { win, buf, text(), set(text), close() }.
function M.field(over, row, col, width, how)
  local buf = M.scratch 'field'
  local win = M.float(buf, { relative = 'win', win = over, row = row, col = col, width = width, height = how.tall or 1, zindex = 60, enter = true }, how.look or 'NormalFloat:AryField,CursorLine:AryField')
  local f = { win = win, buf = buf }
  if how.tall then vim.b[buf].ary_tall, vim.wo[win][0].wrap = true, true end
  function f.text() return api.nvim_buf_is_valid(buf) and table.concat(api.nvim_buf_get_lines(buf, 0, how.tall and -1 or 1, false), '\n') or '' end
  local function hint()
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    if how.hint and f.text() == '' then api.nvim_buf_set_extmark(buf, ns, 0, 0, { virt_text = { { how.hint, 'AryMuted' } }, virt_text_pos = 'overlay' }) end
  end
  function f.set(text, chosen)
    local lines = vim.split(text, '\n')
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    api.nvim_win_set_cursor(win, { #lines, #lines[#lines] })
    hint()
    if chosen and text ~= '' then vim.schedule(function() if api.nvim_get_current_win() == win then require('ary.edit').select({ 0, chosen[1] }, { 0, chosen[2] }) end end) end
  end
  function f.close()
    M.surfaces[win] = nil
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    require('ary.edit').ready()
  end
  f.set(how.text or '', how.chosen)
  vim.bo[buf].undolevels = 100
  for _, mode in ipairs { 'i', 's' } do
    local function key(lhs, fn) vim.keymap.set(mode, lhs, function() vim.schedule(fn) end, { buffer = buf }) end
    if not how.tall then key('<CR>', how.enter) end
    key('<Esc>', how.cancel)
    for lhs, fn in pairs(how.keys or {}) do key(lhs, fn) end
  end
  api.nvim_create_autocmd({ 'TextChangedI', 'TextChangedP', 'TextChanged' }, { buffer = buf, callback = function()
    if not how.tall and api.nvim_buf_line_count(buf) > 1 then f.set(table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), ' ')) end      -- pasted
    hint()
    if how.change then how.change(f.text()) end
  end })
  if how.leave then api.nvim_create_autocmd('WinLeave', { buffer = buf, once = true, callback = function() vim.schedule(how.leave) end }) end
  require('ary.edit').ready()
  return f
end

--- A list to choose from, at the top as in Code. how: hint, text, items(query) gives the rows as { pieces.., right =, item = } and a note for an
--- empty list, pick(item), move(item) while going through it.
function M.pick(how)
  local width = math.min(92, vim.o.columns - 6)
  local most = math.max(4, math.min(14, vim.o.lines - 10))
  local buf = M.scratch 'list'
  local win = M.float(buf, { row = 1, col = math.floor((vim.o.columns - width) / 2), width = width, height = 3, mouse = true, focusable = false, title = how.title and { { ' ' .. how.title .. ' ', 'FloatTitle' } } or nil })
  local rows, at, top, field, over, asked = {}, 1, 1, nil, false, 0
  local before = api.nvim_get_current_win()
  local function close()
    if over then return end
    over = true
    M.surfaces[win] = nil
    if api.nvim_win_is_valid(before) and api.nvim_get_current_win() == field.win then api.nvim_set_current_win(before) end
    field.close()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
  end
  local function show()
    if over then return end
    at = math.max(1, math.min(at, #rows))
    top = math.max(1, math.min(top, at, #rows - most + 1)); if at > top + most - 1 then top = at - most + 1 end
    local part = vim.list_slice(rows, top, top + most - 1)
    M.draw(buf, vim.list_extend({ { { '' } }, { { '' } } }, #part > 0 and part or { { { '  ' .. (rows.note or 'Nothing found'), 'AryMuted' } } }))
    api.nvim_win_set_config(win, { height = 2 + math.max(#part, 1) })
    M.choose(buf, #part > 0 and at - top + 2 or nil, 'Card')
    if how.move and rows[at] then how.move(rows[at].item) end
  end
  local function fresh(query)
    asked = asked + 1
    local mine = asked
    local function take(new) if mine == asked and not over then rows, at, top = new, 1, 1; show() end end
    local new = how.items(query, take)
    if new then take(new) end
  end
  local function take() local row = rows[at]; if row then close(); how.pick(row.item) end end
  local function go(by, round) return function() at = round and (at - 1 + by) % math.max(#rows, 1) + 1 or at + by; show() end end
  local function cancel() if not over then close(); if how.cancel then how.cancel() end end end
  field = M.field(win, 0, 1, width - 2, { hint = how.hint, text = how.text, change = fresh, enter = take, cancel = cancel, leave = cancel,
    keys = { ['<Down>'] = go(1, true), ['<Up>'] = go(-1, true), ['<PageDown>'] = go(most), ['<PageUp>'] = go(-most), ['<Tab>'] = go(1, true), ['<S-Tab>'] = go(-1, true) } })
  M.surfaces[win] = { click = function(mouse) local n = top + mouse.line - 3; if mouse.line > 2 and rows[n] then at = n; take() end end, wheel = function(by) go(by)() end }
  M.surfaces[field.win] = nil
  fresh(how.text or '')
end

--- Fuzzy choice from things with a name. text(item) is what the words are looked for in.
function M.fuzzy(list, query, text, draw, limit)
  local found, places
  if query == '' then found = vim.list_slice(list, 1, limit or 300)
  else
    local hay = {}
    for i, item in ipairs(list) do hay[i] = { t = text(item), i = i } end
    local r = fn.matchfuzzypos(hay, query, { key = 't', limit = limit or 300 })
    found, places = vim.tbl_map(function(h) return list[h.i] end, r[1]), r[2]
  end
  local rows = {}
  for i, item in ipairs(found) do rows[i] = draw(item, places and places[i] or {}); rows[i].item = item end
  return rows
end
--- The text in pieces, the letters at those places in the colour of a hit.
function M.lit(text, places, look, from)
  local out, hit = {}, {}
  for _, p in ipairs(places) do hit[p - (from or 0)] = true end
  local run, on = '', nil
  for i, ch in ipairs(fn.split(text, '\\zs')) do
    local now = hit[i - 1] or false
    if now ~= on and run ~= '' then out[#out + 1] = { run, on and 'AryMatch' or look }; run = '' end
    run, on = run .. ch, now
  end
  out[#out + 1] = { run, on and 'AryMatch' or look }
  return out
end

--- One line to fill in.
function M.ask(how, done)
  local width = math.min(64, vim.o.columns - 6)
  local buf = M.scratch 'ask'
  local win = M.float(buf, { row = 1, col = math.floor((vim.o.columns - width) / 2), width = width, height = 1, focusable = false, title = { { ' ' .. vim.trim((how.prompt or ''):gsub(':%s*$', '')) .. ' ', 'FloatTitle' } } })
  local field, over
  local function finish(value)
    if over then return end
    over = true
    field.close()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    done(value)
  end
  field = M.field(win, 0, 1, width - 2, { text = how.default, chosen = how.chosen or { 0, #(how.default or '') }, hint = how.hint, enter = function() finish(field.text()) end, cancel = function() finish() end, leave = function() finish() end })
end

--- A question with buttons. done(number of the button), nil after Escape.
function M.confirm(text, buttons, done)
  local lines = {}
  for _, l in ipairs(vim.split(text, '\n')) do lines[#lines + 1] = { { '  ' .. l, #lines == 0 and 'Normal' or 'AryMuted' } } end
  lines[1][1][2] = 'AryMatch'
  local at, buf, over = 1, M.scratch 'question', false
  local wide = 0
  for _, b in ipairs(buttons) do wide = wide + M.width(b) + 6 end
  for _, l in ipairs(lines) do wide = math.max(wide, M.width(l[1][1]) + 2) end
  wide = math.min(wide, vim.o.columns - 4)
  local high = #lines + 4
  local win = M.float(buf, { row = math.max(0, math.floor((vim.o.lines - high) / 3)), col = math.floor((vim.o.columns - wide) / 2), width = wide, height = high, enter = true, zindex = 70 }, 'NormalFloat:NormalFloat,CursorLine:NormalFloat,Cursor:NormalFloat')
  local spots = {}
  local function show()
    local row, col = { { '  ' } }, 2
    for i, b in ipairs(buttons) do
      spots[i] = { col, col + M.width(b) + 4 }
      row[#row + 1] = { '  ' .. b .. '  ', i == at and 'AryButtonOn' or 'AryButton' }; row[#row + 1] = { '  ' }
      col = col + M.width(b) + 6
    end
    M.draw(buf, vim.iter({ { { { '' } } }, lines, { { { '' } }, row, { { '' } } } }):flatten(1):totable())
    api.nvim_win_set_cursor(win, { #lines + 3, spots[at][1] + 2 })
  end
  local function finish(n)
    if over then return end
    over = true
    M.surfaces[win] = nil
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    require('ary.edit').ready()
    done(n)
  end
  local function key(lhs, fn) vim.keymap.set({ 'n', 'i' }, lhs, function() vim.schedule(fn) end, { buffer = buf, nowait = true }) end
  local function go(by) return function() at = (at - 1 + by) % #buttons + 1; show() end end
  for _, k in ipairs { '<Right>', '<Tab>', '<Down>' } do key(k, go(1)) end
  for _, k in ipairs { '<Left>', '<S-Tab>', '<Up>' } do key(k, go(-1)) end
  key('<CR>', function() finish(at) end); key('<Space>', function() finish(at) end); key('<Esc>', function() finish() end)
  M.surfaces[win] = { click = function(mouse)
    if mouse.line ~= #lines + 3 then return end
    for i, s in ipairs(spots) do if mouse.wincol - 1 > s[1] and mouse.wincol - 1 <= s[2] + 0 then return finish(i) end end
  end }
  api.nvim_create_autocmd('WinLeave', { buffer = buf, once = true, callback = function() vim.schedule(function() finish() end) end })
  show()
  require('ary.edit').ready()
end

--- The menu of the right mouse button, at the mouse. entries: { name, key, function } or '-'. What was selected in the file is
--- selected again when it closes, before the function runs. (Neovim's own menu stops everything else while it is open.)
function M.menu(entries)
  local edit = require 'ary.edit'
  if #entries > vim.o.lines - 3 then entries = vim.tbl_filter(function(e) return e ~= '-' end, entries) end      -- a small window has no room for the lines
  local m, before = fn.getmousepos(), api.nvim_get_current_win()
  local a, b, back = edit.selection()
  local held = a and api.nvim_buf_set_extmark(0, rowns, a[1], a[2], { end_row = b[1], end_col = b[2], hl_group = 'Visual' })
  local from = api.nvim_get_current_buf()
  local name, key = 0, 0
  for _, e in ipairs(entries) do if e ~= '-' then name, key = math.max(name, M.width(e[1])), math.max(key, M.width(e[2] or '')) end end
  local wide = name + key + 7
  local high = math.min(#entries, vim.o.lines - 3)
  local buf, at, over = M.scratch 'menu', nil, false
  local below = m.screenrow + high + 1 < vim.o.lines
  local win = M.float(buf, { row = below and m.screenrow - 1 or math.max(0, m.screenrow - high - 2), col = math.max(0, math.min(m.screencol - 1, vim.o.columns - wide - 2)), width = wide, height = high, enter = true, zindex = 75 }, 'NormalFloat:NormalFloat,CursorLine:NormalFloat,Cursor:NormalFloat')
  local function show()
    local rows = {}
    for i, e in ipairs(entries) do rows[i] = e == '-' and { { ('─'):rep(wide), 'AryLineCard' } } or { { '  ' .. e[1] }, right = { { e[2] or '', i == at and 'AryMutedRow' or 'AryMuted' } } } end
    M.draw(buf, rows)
    M.choose(buf, at and at - 1, 'Card')
    api.nvim_win_set_cursor(win, { at or 1, 0 })
  end
  local function finish(call)
    if over then return end
    over = true
    M.surfaces[win] = nil
    if held and api.nvim_buf_is_valid(from) then api.nvim_buf_del_extmark(from, rowns, held) end
    if api.nvim_get_current_win() == win and api.nvim_win_is_valid(before) then api.nvim_set_current_win(before) end
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    if a and api.nvim_get_current_win() == before then
      if back then a, b = b, a end
      edit.select(a, b, call)
    else edit.ready(); if call then call() end end
  end
  local function go(by) return function() repeat at = ((at or (by > 0 and 0 or 1)) - 1 + by) % #entries + 1 until entries[at] ~= '-'; show() end end
  local function map(lhs, call) vim.keymap.set({ 'n', 'i', 's' }, lhs, function() vim.schedule(call) end, { buffer = buf, nowait = true }) end
  map('<Down>', go(1)); map('<Up>', go(-1)); map('<Tab>', go(1)); map('<S-Tab>', go(-1))
  map('<CR>', function() if at then finish(entries[at][3]) end end); map('<Esc>', function() finish() end); map('<RightMouse>', function() finish() end)
  M.surfaces[win] = { click = function(mouse) local e = entries[mouse.line]; if e and e ~= '-' then finish(e[3]) end end,
    hover = function(mouse) if mouse.line > 0 and entries[mouse.line] and entries[mouse.line] ~= '-' and mouse.line ~= at then at = mouse.line; show() end end }
  api.nvim_create_autocmd('WinLeave', { buffer = buf, once = true, callback = function() vim.schedule(function() a = nil; finish() end) end })
  show()
end

--- A short message at the lower right. It goes by itself, or with a click.
local shown = {}
function M.say(text, level)
  text = vim.trim(tostring(text))
  if text == '' then return end
  local bad = level and level >= vim.log.levels.WARN
  local lines, wide = {}, 0
  for _, l in ipairs(vim.split(text, '\n')) do for _, part in ipairs(fn.split(l, [[.\{1,68}\%(\s\|$\)\zs\|.\{68}\zs]])) do lines[#lines + 1] = { { ' ' .. vim.trim(part) .. ' ', #lines == 0 and bad and 'WarningMsg' or nil } }; wide = math.max(wide, M.width(lines[#lines][1][1])) end end
  lines = vim.list_slice(lines, 1, 8)
  local buf = M.scratch 'message'
  M.draw(buf, lines)
  local below = 0
  for w, h in pairs(shown) do if api.nvim_win_is_valid(w) then below = below + h + 2 else shown[w] = nil end end
  local win = M.float(buf, { anchor = 'SE', row = vim.o.lines - 1 - below, col = vim.o.columns - 1, width = math.max(wide, 1), height = #lines, focusable = false, mouse = true, zindex = 80 })
  shown[win] = #lines
  local function gone() M.surfaces[win] = nil; shown[win] = nil; if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end end
  M.surfaces[win] = { click = gone }
  vim.defer_fn(gone, bad and 9000 or 5000)
end

function M.setup()
  vim.notify = function(text, level) if vim.in_fast_event() then vim.schedule(function() M.say(text, level) end) else M.say(text, level) end end
  vim.ui.input = function(how, done) M.ask(how, done) end
  vim.ui.select = function(items, how, done)
    local name = how.format_item or tostring
    M.pick { title = how.prompt and vim.trim((how.prompt:gsub(':%s*$', ''))) or nil, pick = done, cancel = function() done(nil) end,
      items = function(query) return M.fuzzy(items, query, name, function(item, places) return vim.list_extend({ { '  ' } }, M.lit(name(item):gsub('\n', ' '), places)) end) end }
  end
end

return M
