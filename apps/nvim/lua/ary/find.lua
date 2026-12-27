-- Find and replace in the open file: the small box at the upper right.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit, tabs = require 'ary.ui', require 'ary.edit', require 'ary.tabs'
local how = { case = false, word = false, form = false }
local ns = api.nvim_create_namespace 'ary.find'
local f      -- the open box: { win (the box), buf, over (the file), field, with (the second field), from }
local text, with = '', ''

local function form(query)
  local out = how.form and '\\v' .. query or '\\V' .. fn.escape(query, '\\')
  if how.word then out = how.form and '\\v<%(' .. query .. ')>' or '\\<' .. out .. '\\V\\>' end
  return (how.case and '\\C' or '\\c') .. out
end
--- All places, as { row, from, to }.
local function places(buf)
  if text == '' then return {} end
  local ok, all = pcall(fn.matchbufline, buf, form(text), 1, '$')
  return ok and vim.tbl_map(function(m) return { m.lnum - 1, m.byteidx, m.byteidx + #m.text } end, vim.tbl_filter(function(m) return m.text ~= '' end, all)) or {}, not ok
end
local function mark(all, now)
  local buf = f and api.nvim_win_get_buf(f.over) or tabs.buffer()
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for i, p in ipairs(all) do if i <= 5000 then api.nvim_buf_set_extmark(buf, ns, p[1], p[2], { end_col = p[3], hl_group = i == now and 'CurSearch' or 'Search', priority = i == now and 260 or 250 }) end end
end
local function draw(note)
  if not f then return end
  local sign = function(on) return on and 'AryButtonOn' or 'AryMuted' end
  local rows = { { { (' '):rep(26) }, { ' Aa ', sign(how.case) }, { ' ab ', sign(how.word) }, { ' .* ', sign(how.form) }, { (' %-11s'):format(note), note == 'No results' and 'AryBad' or 'AryMuted' }, { ' ↑ ' }, { ' ↓ ' }, { ' × ' } } }
  if f.with then rows[2] = { { (' '):rep(26) }, { ' Replace ', 'AryButton' }, { ' ' }, { ' All ', 'AryButton' } } end
  ui.draw(f.buf, rows)
end
--- Go to the hit after (1) or before (-1) a place; 0: the one there, or the next.
local function go(way, from)
  local over = f and f.over or tabs.group()
  local buf = api.nvim_win_get_buf(over)
  local all, wrong = places(buf)
  local p = from or (function() local c = api.nvim_win_get_cursor(over); return { c[1] - 1, c[2] } end)()
  local now
  if way < 0 then for i = #all, 1, -1 do if all[i][1] < p[1] or all[i][1] == p[1] and all[i][2] < p[2] then now = i break end end; now = now or #all
  else for i, m in ipairs(all) do if m[1] > p[1] or m[1] == p[1] and (way == 0 and m[2] >= p[2] or m[2] > p[2]) then now = i break end end; now = now or 1 end
  if all[now] then
    api.nvim_win_set_cursor(over, { all[now][1] + 1, all[now][2] })
    api.nvim_win_call(over, function() local line = fn.winline(); if line < 3 or line > api.nvim_win_get_height(over) - 3 then require('ary.edit').normal 'zz' end end)
  end
  mark(all, now)
  draw(text == '' and '' or wrong and 'Not valid' or #all == 0 and 'No results' or ('%d of %d'):format(now, #all))
  if f then f.at = all[now] end
  return all[now]
end
function M.close()
  if not f then return end
  local mine = f; f = nil
  local buf = api.nvim_win_is_valid(mine.over) and api.nvim_win_get_buf(mine.over)
  if buf then api.nvim_buf_clear_namespace(buf, ns, 0, -1); api.nvim_set_current_win(mine.over) end
  ui.surfaces[mine.win] = nil
  mine.field.close(); if mine.with then mine.with.close() end
  if api.nvim_win_is_valid(mine.win) then api.nvim_win_close(mine.win, true) end
  edit.ready()
  if buf and mine.at then edit.select({ mine.at[1], mine.at[2] }, { mine.at[1], mine.at[3] }) end      -- as in Code, the hit is selected
end
local function replace_one()
  if not f then return end
  local buf, at = api.nvim_win_get_buf(f.over), f.at
  if at then
    api.nvim_buf_call(buf, edit.new_step)
    local old = api.nvim_buf_get_text(buf, at[1], at[2], at[1], at[3], {})[1]
    local new = how.form and fn.substitute(old, form(text), with, '') or with
    api.nvim_buf_set_text(buf, at[1], at[2], at[1], at[3], vim.split(new, '\n'))
    go(0, { at[1], at[2] + #new })
  end
end
local function replace_all()
  if not f then return end
  local buf = api.nvim_win_get_buf(f.over)
  local all = places(buf)
  api.nvim_buf_call(buf, edit.new_step)
  for i = #all, 1, -1 do
    local m = all[i]
    local new = how.form and fn.substitute(api.nvim_buf_get_text(buf, m[1], m[2], m[1], m[3], {})[1], form(text), with, '') or with
    api.nvim_buf_set_text(buf, m[1], m[2], m[1], m[3], vim.split(new, '\n'))
  end
  go(0); draw(#all .. ' replaced')
end
local function flip(name) return function() how[name] = not how[name]; if f then go(0, f.from) end end end
function M.next(way) if text ~= '' then local hit = go(way or 1); if hit and not f then edit.select({ hit[1], hit[2] }, { hit[1], hit[3] }); mark({}) end end end

function M.open(replace)
  local a, b = edit.selection()
  if vim.b.ary ~= 'field' then
    local word = a and a[1] == b[1] and edit.text(a, b) or not a and not f and edit.word_here() or ''
    if word ~= '' then text = word end
  end
  if f then
    if replace and not f.with then M.close(); return vim.schedule(function() M.open(true) end) end
    local box = replace and f.with or f.field
    api.nvim_set_current_win(box.win); if box == f.field then box.set(text, { 0, #text }) end; edit.ready(); return
  end
  local over = tabs.group()
  if vim.b[api.nvim_win_get_buf(over)].ary then return end
  local buf = ui.scratch 'find'
  local wide = 60
  local from = a or (function() local p = api.nvim_win_get_cursor(over); return { p[1] - 1, p[2] } end)()
  local win = ui.float(buf, { relative = 'win', win = over, row = 0, col = math.max(0, api.nvim_win_get_width(over) - wide - 3), width = wide, height = replace and 2 or 1, focusable = false, mouse = true, zindex = 45 })
  f = { win = win, buf = buf, over = over, from = from }
  local leave = function() if f and f.win == win then local w = api.nvim_get_current_win(); if w ~= f.field.win and not (f.with and w == f.with.win) then f.at = nil; local now = w; M.close(); if api.nvim_win_is_valid(now) then api.nvim_set_current_win(now); edit.ready() end end end end
  local keys = { ['<S-CR>'] = function() go(-1) end, ['<F3>'] = function() go(1) end, ['<S-F3>'] = function() go(-1) end, ['<Down>'] = function() go(1) end, ['<Up>'] = function() go(-1) end, ['<M-c>'] = flip 'case', ['<M-w>'] = flip 'word', ['<M-r>'] = flip 'form', ['<C-M-CR>'] = replace_all }
  local function other() if f.with then api.nvim_set_current_win(api.nvim_get_current_win() == f.field.win and f.with.win or f.field.win); edit.ready() end end
  keys['<Tab>'], keys['<S-Tab>'] = other, other
  if replace then
    f.with = ui.field(win, 1, 1, 24, { hint = 'Replace with', text = with, change = function(t) with = t end, enter = replace_one, cancel = M.close, keys = keys })
  end
  f.field = ui.field(win, 0, 1, 24, { hint = 'Find', text = text, chosen = { 0, #text }, enter = function() go(1) end, cancel = M.close, keys = keys, change = function(t) text = t; go(0, f.from) end })
  for _, box in ipairs { f.field, f.with } do api.nvim_create_autocmd('WinLeave', { buffer = box.buf, callback = function() vim.schedule(leave) end }) end
  ui.surfaces[win] = { click = function(m)
    local x = m.wincol - 1
    if m.line == 1 then
      if x > 26 and x <= 30 then flip 'case' () elseif x > 30 and x <= 34 then flip 'word' () elseif x > 34 and x <= 38 then flip 'form' () elseif x > 50 and x <= 53 then go(-1) elseif x > 53 and x <= 56 then go(1) elseif x > 56 then M.close() end
    elseif x > 26 and x <= 35 then replace_one() elseif x > 36 and x <= 41 then replace_all() end
  end }
  go(0, from)
end

return M
