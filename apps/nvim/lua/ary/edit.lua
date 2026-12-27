-- Typing as in Code: a file is always ready to type in, a selection is replaced by what is typed, and there is no other mode.
-- Neovim has no word for that since 'insertmode' is gone, so ready() puts every window into the mode its content needs.
local M = {}
local api, fn = vim.api, vim.fn
local mc = api.nvim_create_namespace 'ary.many'

-- ---- always ready

local function kind(buf)      -- 'i' text to type in, 't' a terminal, 'n' something to look at
  if vim.bo[buf].buftype == 'terminal' then return 't' end
  if vim.b[buf].ary == 'field' or vim.bo[buf].buftype == 'prompt' then return 'i' end
  return vim.bo[buf].modifiable and (vim.bo[buf].buftype == '' or vim.bo[buf].buftype == 'acwrite') and 'i' or 'n'
end
function M.ready()
  if M.busy then return end
  local want, mode = kind(api.nvim_get_current_buf()), api.nvim_get_mode().mode
  if want ~= 'n' then if mode:find '^n' then vim.cmd.startinsert() end
  -- Later, when it is still so: a box that closes passes through such a window, and a stop cannot be called back.
  elseif mode:find '^[isSt]' then vim.schedule(function() if kind(api.nvim_get_current_buf()) == 'n' and api.nvim_get_mode().mode:find '^[isSt]' then vim.cmd.stopinsert() end end) end
end

--- Where there is nothing to type in, a letter does nothing, or what call(letter) does.
function M.deaf(buf, call)
  for code = 32, 126 do local ch = string.char(code); vim.keymap.set({ 'n', 'i' }, ch == '<' and '<lt>' or ch == ' ' and '<Space>' or ch, call and function() call(ch) end or '<Nop>', { buffer = buf, nowait = true }) end
end

-- ---- places and selections: { row, column }, both from 0

function M.cursor() local p = api.nvim_win_get_cursor(0); return { p[1] - 1, p[2] } end
function M.line(row) return api.nvim_buf_get_lines(0, row, row + 1, false)[1] or '' end
local function set(p) api.nvim_win_set_cursor(0, { p[1] + 1, p[2] }) end
local function before(a, b) return a[1] < b[1] or a[1] == b[1] and a[2] < b[2] end
function M.selection()      -- first place, last place, the cursor stands at the first
  local mode = api.nvim_get_mode().mode
  if not mode:find '^[vVsS\22\19]' then return end
  local v, p = fn.getpos 'v', M.cursor()
  local a, b = { v[2] - 1, v[3] - 1 }, p
  local back = before(b, a)
  if back then a, b = b, a end
  if mode:find '^[VS]' then
    a = { a[1], 0 }
    b = b[1] + 1 < api.nvim_buf_line_count(0) and { b[1] + 1, 0 } or { b[1], #M.line(b[1]) }
  end
  if a[1] == b[1] and a[2] == b[2] then return end
  return a, b, back
end
function M.text(a, b) return table.concat(api.nvim_buf_get_text(0, a[1], a[2], b[1], b[2], {}), '\n') end
local function unselect() if api.nvim_get_mode().mode:find '^[vVsS\22\19]' then vim.cmd 'normal! \27' end; M.ready() end
local function feed(keys) api.nvim_feedkeys(vim.keycode(keys), 'nit', false) end

-- One command of the normal mode. ready() has to wait for its end, or the cursor stands one column too far left.
function M.normal(keys)
  local was = M.busy
  M.busy = true
  pcall(vim.cmd.normal, { keys, bang = true, mods = { silent = true } })
  M.busy = was
  M.ready()
end

local wanted
function M.start_selection()
  local a, b = wanted[1], wanted[2]
  M.busy = false
  if wanted[4] ~= api.nvim_get_current_win() then return end
  set(a); vim.cmd 'normal! v'; set(b)      -- 'selectmode' has cmd in it, so this is what Neovim calls Select mode
  if wanted[3] then wanted[3]() end
end
function M.select(a, b, call)      -- and call that when it is done
  if a[1] == b[1] and a[2] == b[2] then unselect(); set(a); if call then call() end; return end
  wanted, M.busy = { a, b, call or false, api.nvim_get_current_win() }, true
  feed "<C-\\><C-n><Cmd>lua require'ary.edit'.start_selection()<CR>"
end
local function put(a, b, text)      -- text instead of what is between a and b, the cursor behind it
  local lines = vim.split(text, '\n', { plain = true })
  api.nvim_buf_set_text(0, a[1], a[2], b[1], b[2], lines)
  local p = #lines == 1 and { a[1], a[2] + #text } or { a[1] + #lines - 1, #lines[#lines] }
  set(p)
  return p
end
function M.new_step() vim.go.undolevels = vim.go.undolevels end      -- what follows is undone by itself

-- ---- clipboard, undo

local whole      -- the last text copied without a selection: a whole line, which goes in above the line of the cursor
function M.copy()
  local a, b = M.selection()
  if a then whole = nil; fn.setreg('+', M.text(a, b), 'c')
  else whole = M.line(M.cursor()[1]) .. '\n'; fn.setreg('+', whole, 'c') end
end
function M.cut()
  if vim.b.ary == 'field' and not M.selection() then return end
  M.new_step(); M.copy()
  if M.selection() then M.remove() else M.delete_lines() end
end
function M.paste(from)
  local text = fn.getreg(from or '+'):gsub('\r\n', '\n')
  if text == '' then return end
  if vim.b.ary == 'field' and not vim.b.ary_tall then text = text:gsub('\n+$', ''):gsub('\n', ' ') end
  if api.nvim_get_mode().mode == 't' then api.nvim_paste(text, true, -1); return end
  M.new_step()
  local a, b = M.selection()
  if not a and text == whole then
    local p = M.cursor()
    api.nvim_buf_set_lines(0, p[1], p[1], false, { (text:gsub('\n$', '')) })
    set { p[1] + 1, p[2] }
  else
    if a then unselect() else a = M.cursor(); b = a end
    put(a, b, text)
  end
  M.new_step()
end
function M.remove()      -- what is selected
  local a, b = M.selection()
  if not a then return end
  M.new_step()
  unselect(); put(a, b, '')
  M.many_begin()
end
-- The list of suggestions leaves a step behind in which nothing has changed: over it, or the key seems dead.
local function step(how)
  unselect(); M.many_end()
  local function text() return table.concat(api.nvim_buf_get_lines(0, 0, -1, false), '\n') end
  local was, at = text(), nil
  repeat at = fn.undotree().seq_cur; vim.cmd('silent! ' .. how) until text() ~= was or fn.undotree().seq_cur == at
end
function M.undo() step 'undo' end
function M.redo() step 'redo' end
function M.all()
  local last = api.nvim_buf_line_count(0) - 1
  M.select({ 0, 0 }, { last, #M.line(last) })
end

-- ---- words

--- Where the word to the left (-1) or right (1) ends, as Ctrl with an arrow goes.
function M.word(p, way)
  local row, col, text = p[1], p[2], M.line(p[1])
  -- The kind of letter beside that place (blank, sign, word) and how many bytes it has.
  local function beside(at)
    if way > 0 then if at >= #text then return end; local n = 1 + vim.str_utf_end(text, at + 1); return fn.charclass(text:sub(at + 1, at + n)), n end
    if at <= 0 then return end
    local n = 1 - vim.str_utf_start(text, at); return fn.charclass(text:sub(at - n + 1, at)), n
  end
  local what, n = beside(col)
  if not what then
    if way > 0 then return row + 1 < api.nvim_buf_line_count(0) and { row + 1, 0 } or p end
    return row > 0 and { row - 1, #M.line(row - 1) } or p
  end
  while what == 0 do col = col + way * n; what, n = beside(col) end
  local first = what
  while what and what == first do col = col + way * n; what, n = beside(col) end
  return { row, col }
end
function M.go_word(way) M.many_end(); if M.selection() then unselect() end; set(M.word(M.cursor(), way)) end
function M.select_to(place)      -- the end of the selection with the cursor goes there
  local p = M.cursor()
  local from = M.selection() and (function() local v = fn.getpos 'v'; return { v[2] - 1, v[3] - 1 } end)() or p
  M.select(from, place(p))
end
function M.delete_word(way)
  if M.selection() then return M.remove() end
  M.new_step()
  local p = M.cursor()
  local q = M.word(p, way)
  if before(q, p) then put(q, p, '') else put(p, q, '') end
end
local function word_at(p)
  local text = M.line(p[1])
  local from = fn.match(text, [[\k*\%]] .. (p[2] + 1) .. [[c]])
  local to = fn.matchend(text, [[\%]] .. (p[2] + 1) .. [[c\k*]])
  if from >= 0 and to > from then return { p[1], from }, { p[1], to } end
end
function M.word_here() local a, b = word_at(M.cursor()); return a and M.text(a, b) or '' end
function M.home(p)      -- the first letter of the line, and from there the edge
  local first = #M.line(p[1]):match '^%s*'
  return { p[1], p[2] == first and 0 or first }
end

-- ---- lines

local function rows()      -- first and last row of the selection, or that of the cursor
  local a, b = M.selection()
  if not a then local r = M.cursor()[1]; return r, r end
  return a[1], b[2] == 0 and b[1] > a[1] and b[1] - 1 or b[1], a, b
end
local function again(a, b, back, by) if back then a, b = b, a end; M.select({ a[1] + by, a[2] }, { b[1] + by, b[2] }) end
function M.move_lines(by)
  local first, last, a, b = rows()
  local _, _, back = M.selection()
  if first + by < 0 or last + by >= api.nvim_buf_line_count(0) then return end
  M.new_step()
  local p, block = M.cursor(), api.nvim_buf_get_lines(0, first, last + 1, false)
  if by < 0 then local up = M.line(first - 1); api.nvim_buf_set_lines(0, first - 1, last + 1, false, vim.list_extend(vim.deepcopy(block), { up }))
  else local down = M.line(last + 1); api.nvim_buf_set_lines(0, first, last + 2, false, vim.list_extend({ down }, block)) end
  if a then again(a, b, back, by) else set { p[1] + by, p[2] } end
end
function M.copy_lines(by)
  local first, last, a, b = rows()
  local _, _, back = M.selection()
  M.new_step()
  local p = M.cursor()
  api.nvim_buf_set_lines(0, last + 1, last + 1, false, api.nvim_buf_get_lines(0, first, last + 1, false))
  local down = by > 0 and last - first + 1 or 0
  if a then again(a, b, back, down) else set { p[1] + down, p[2] } end
end
function M.delete_lines()
  local first, last = rows()
  M.new_step()
  local col = M.cursor()[2]
  unselect()
  api.nvim_buf_set_lines(0, first, last + 1, false, {})
  local row = math.min(first, api.nvim_buf_line_count(0) - 1)
  set { row, math.min(col, #M.line(row)) }
end
function M.new_line(below)
  M.new_step()
  local p = M.cursor(); unselect()
  if below then set { p[1], #M.line(p[1]) }; feed '<CR>'
  else
    local indent = M.line(p[1]):match '^%s*'
    api.nvim_buf_set_lines(0, p[1], p[1], false, { indent }); set { p[1], #indent }
  end
end
function M.select_line() local first, last = rows(); M.select({ first, 0 }, last + 1 < api.nvim_buf_line_count(0) and { last + 1, 0 } or { last, #M.line(last) }) end
function M.indent(way)
  local first, last, a, b = rows()
  local _, _, back = M.selection()
  local p = M.cursor()
  local step = fn.shiftwidth()
  M.new_step()
  local function shift(row)
    local text = M.line(row)
    local lead = text:match '^%s*'
    if way > 0 and text == '' and first ~= last then return 0 end
    local wide = fn.strdisplaywidth(lead)
    local want = way > 0 and (math.floor(wide / step) + 1) * step or math.max(0, (math.ceil(wide / step) - 1) * step)
    local new = vim.bo.expandtab and (' '):rep(want) or ('\t'):rep(math.floor(want / vim.bo.tabstop)) .. (' '):rep(want % vim.bo.tabstop)
    if new ~= lead then api.nvim_buf_set_text(0, row, 0, row, #lead, { new }) end
    return #new - #lead
  end
  local by = {}
  for row = first, last do by[row] = shift(row) end
  local function moved(q) return { q[1], q[2] == 0 and 0 or math.max(0, q[2] + (by[q[1]] or 0)) } end
  if a then a, b = moved(a), moved(b); if back then a, b = b, a end; M.select(a, b) else set { p[1], math.max(0, p[2] + by[p[1]]) } end
end
function M.comment()
  if vim.bo.commentstring == '' then vim.notify('No comments are known for ' .. (vim.bo.filetype ~= '' and vim.bo.filetype or 'plain text') .. '.'); return end
  local first, last, a, b = rows()
  local _, _, back = M.selection()
  local p = M.cursor()
  M.new_step()
  local was = {}
  for _, r in ipairs { p[1], a and a[1], b and b[1] } do was[r] = #M.line(r) end
  require('vim._comment').toggle_lines(first + 1, last + 1, { p[1] + 1, p[2] })
  local function moved(q) return { q[1], q[2] == 0 and 0 or math.max(0, math.min(q[2] + #M.line(q[1]) - was[q[1]], #M.line(q[1]))) } end
  if a then a, b = moved(a), moved(b); if back then a, b = b, a end; M.select(a, b) else set(moved(p)) end
end
--- The first sign in a line that things stand in columns by: = with what belongs to it, or a colon. wish: this one and no other.
local function sign_in(text, wish)
  if wish then local a, b = text:find(wish, 1, true); return a, b end
  local quote
  for i = 1, #text do
    local ch, before, after = text:sub(i, i), text:sub(i - 1, i - 1), text:sub(i + 1, i + 1)
    if quote then if ch == quote and before ~= '\\' then quote = nil end
    elseif ch == '"' or ch == "'" then quote = ch
    elseif ch == '=' and after ~= '=' and not before:find '[=<>!~]' then return before:find '[-+*/%%|&^:.]' and i - 1 or i, after == '>' and i + 1 or i
    elseif ch == ':' and before ~= ':' and (after == '' or after:find '%s') then return i, i end
  end
end
--- The selected lines, or those around the cursor with the same indent, with their signs one below the other.
function M.align(wish)
  local first, last, a = rows()
  local lead = M.line(first):match '^%s*'
  if not a then
    local function same(row) return row >= 0 and row < api.nvim_buf_line_count(0) and M.line(row):match '^%s*' == lead and sign_in(M.line(row), wish) ~= nil end
    if not same(first) then vim.notify 'There is no = or : in this line.' return end
    while same(first - 1) do first = first - 1 end
    while same(last + 1) do last = last + 1 end
  end
  local parts, wide, most = {}, 0, 0
  for row = first, last do
    local text = M.line(row)
    local from, to = sign_in(text, wish)
    if from and from > 1 then
      local p = { row = row, text = text, left = text:sub(1, from - 1):gsub('%s+$', ''), sign = text:sub(from, to), right = text:sub(to + 1):gsub('^%s+', '') }
      parts[#parts + 1] = p
      wide, most = math.max(wide, fn.strdisplaywidth(p.left)), math.max(most, #p.sign)
    end
  end
  if #parts == 0 then vim.notify 'There is nothing to align.' return end
  M.new_step()
  local p = M.cursor(); unselect()
  for _, l in ipairs(parts) do
    local gap = wide - fn.strdisplaywidth(l.left) + most - #l.sign + (l.sign:find '=' and 1 or 0)
    local new = l.left .. (' '):rep(gap) .. l.sign .. (l.right ~= '' and ' ' .. l.right or '')
    if new ~= l.text then api.nvim_buf_set_lines(0, l.row, l.row + 1, false, { new }) end
  end
  set { p[1], math.min(p[2], #M.line(p[1])) }
end
function M.align_at() local win = api.nvim_get_current_win(); local a, b = M.selection(); require('ary.ui').ask({ prompt = 'Align at', hint = '= or : or , or any other sign' }, function(sign) if sign and sign ~= '' then api.nvim_set_current_win(win); if a then M.select(a, b, function() M.align(sign) end) else M.align(sign) end end end) end
function M.trim() for i, l in ipairs(api.nvim_buf_get_lines(0, 0, -1, false)) do local t = l:gsub('%s+$', ''); if t ~= l then api.nvim_buf_set_text(0, i - 1, #t, i - 1, #l, {}) end end end

-- ---- pairs

local closes = { ['('] = ')', ['['] = ']', ['{'] = '}', ['"'] = '"', ["'"] = "'", ['`'] = '`' }
local function around() local p = M.cursor(); local text = M.line(p[1]); return text:sub(p[2], p[2]), text:sub(p[2] + 1, p[2] + 1) end
local function opener(open)
  local close = closes[open]
  return function()
    local prev, next = around()
    if open == close and next == close then return '<Right>' end
    local free = next == '' or next:find '[%s%)%]}>,;:]'
    if vim.b.ary == 'field' or not free or open == close and prev:find '[%w_\\\'"`]' then return open end
    return open .. close .. '<Left>'
  end
end
function M.surround(open)
  return function()
    local a, b, back = M.selection()
    if not a then return feed(open) end
    M.new_step()
    api.nvim_buf_set_text(0, b[1], b[2], b[1], b[2], { closes[open] }); api.nvim_buf_set_text(0, a[1], a[2], a[1], a[2], { open })
    b = { b[1], b[2] + (a[1] == b[1] and 1 or 0) }; a = { a[1], a[2] + 1 }
    if back then a, b = b, a end
    M.select(a, b)
  end
end
-- Vim's own rule for Python loses its way in brackets inside of strings, so this one is as plain as that of Code.
function M.python_indent()
  local row = fn.prevnonblank(vim.v.lnum - 1)
  local before, here, step = fn.getline(row), fn.getline(vim.v.lnum), fn.shiftwidth()
  local code = before:gsub('%s+#.*$', ''):gsub('%s+$', '')
  local deep = fn.indent(row)
  if here:find '^%s*[%]%)}]' then return deep end
  if code:find '[:%(%[{]$' then return deep + step end
  local word = code:match '^%s*(%a+)'
  local ends = word == 'return' or word == 'raise' or word == 'pass' or word == 'break' or word == 'continue'
  return ends and math.max(0, deep - step) or deep
end
local function enter()
  if fn.pumvisible() == 1 and fn.complete_info({ 'selected' }).selected >= 0 then return '<C-y>' end
  if (vim.bo.filetype == 'c' or vim.bo.filetype == 'cpp') and M.line(M.cursor()[1]):find '^%s*/%*%*%s*$' then return "<Cmd>lua require'ary.coding'.describe(true)<CR>" end
  local prev, next = around()
  return ('({['):find(prev, 1, true) and prev ~= '' and next == closes[prev] and '<CR><Up><End><CR>' or '<CR>'
end
local function tab()
  if fn.pumvisible() == 1 and fn.complete_info({ 'selected' }).selected >= 0 then return '<C-y>' end
  if vim.snippet.active { direction = 1 } then return '<Cmd>lua vim.snippet.jump(1)<CR>' end
  return '<Tab>'
end
function M.tab_selected(way)
  if vim.snippet.active { direction = way } then return vim.snippet.jump(way) end
  local a, b = M.selection()
  if way > 0 and a and a[1] == b[1] and b[2] - a[2] < #M.line(a[1]) then unselect(); put(a, b, ''); feed '<Tab>' else M.indent(way) end
end

-- ---- the same word in many places. The places that wait are marked; the first letter goes into all of them.

local many
local function places() return many and vim.tbl_map(function(m) return { { m[2], m[3] }, { m[4].end_row, m[4].end_col } } end, api.nvim_buf_get_extmarks(many.buf, mc, 0, -1, { details = true })) or {} end
function M.next_same(all)
  local a, b = M.selection()
  if not a then a, b = word_at(M.cursor()); if a then M.many_end(); many = { buf = api.nvim_get_current_buf(), word = true }; M.select(a, b) end; if not (a and all) then return end end
  local text = M.text(a, b)
  if text:find '\n' then return end
  many = many and many.buf == api.nvim_get_current_buf() and many or { buf = api.nvim_get_current_buf() }
  local form = '\\C\\V' .. (many.word and '\\<' or '') .. fn.escape(text, '\\') .. (many.word and '\\>' or '')
  if many.word and not text:find '^[%w_]+$' then form = '\\C\\V' .. fn.escape(text, '\\') end
  local taken = {}
  for _, p in ipairs(places()) do taken[p[1][1] .. ':' .. p[1][2]] = true end
  taken[a[1] .. ':' .. a[2]] = true
  local found, next = fn.matchbufline('%', form, 1, '$'), nil
  local later, sooner = {}, {}
  for _, m in ipairs(found) do
    if not taken[(m.lnum - 1) .. ':' .. m.byteidx] then local l = before(a, { m.lnum - 1, m.byteidx }) and later or sooner; l[#l + 1] = m end
  end
  local function mark(p, q) api.nvim_buf_set_extmark(0, mc, p[1], p[2], { end_row = q[1], end_col = q[2], hl_group = 'Visual', right_gravity = false, end_right_gravity = true }) end
  if all then for _, m in ipairs(vim.list_extend(later, sooner)) do mark({ m.lnum - 1, m.byteidx }, { m.lnum - 1, m.byteidx + #text }) end; return end
  next = later[1] or sooner[1]
  if not next then return end
  mark(a, b)
  M.select({ next.lnum - 1, next.byteidx }, { next.lnum - 1, next.byteidx + #text })
end
function M.add_cursor(p)
  if not many or many.buf ~= api.nvim_get_current_buf() then many = { buf = api.nvim_get_current_buf() } end
  api.nvim_buf_set_extmark(0, mc, p[1], p[2], { end_row = p[1], end_col = p[2], right_gravity = false, end_right_gravity = true })
  M.many_begin()
end
function M.cursor_beside(by) local p = M.cursor(); if p[1] + by < 0 or p[1] + by >= api.nvim_buf_line_count(0) then return end; set { p[1] + by, math.min(p[2], #M.line(p[1] + by)) }; M.add_cursor { p[1], p[2] } end
--- From here on every place holds what is typed at the cursor.
function M.many_begin()
  if not many or #places() == 0 then return end
  local p = M.cursor()
  many.own = many.own and api.nvim_buf_get_extmark_by_id(0, mc, many.own, {})[1] and many.own or nil
  if not many.live then for _, q in ipairs(places()) do api.nvim_buf_set_text(0, q[1][1], q[1][2], q[2][1], q[2][2], {}) end end
  p = M.cursor()
  many.own = api.nvim_buf_set_extmark(0, mc, p[1], p[2], { end_row = p[1], end_col = p[2], right_gravity = false, end_right_gravity = true })
  many.live, many.text = true, ''
  M.many_show()
end
function M.many_end() if many then if api.nvim_buf_is_valid(many.buf) then api.nvim_buf_clear_namespace(many.buf, mc, 0, -1) end; many = nil end end
local cursors = api.nvim_create_namespace 'ary.cursors'
function M.many_show()
  api.nvim_buf_clear_namespace(0, cursors, 0, -1)
  if not (many and many.live) then return end
  for _, m in ipairs(api.nvim_buf_get_extmarks(0, mc, 0, -1, { details = true })) do
    if m[1] ~= many.own then
      local row, col = m[4].end_row, m[4].end_col
      if col < #M.line(row) then api.nvim_buf_set_extmark(0, cursors, row, col, { end_col = col + 1, hl_group = 'Cursor', strict = false })
      else api.nvim_buf_set_extmark(0, cursors, row, col, { virt_text = { { ' ', 'Cursor' } }, virt_text_pos = 'overlay' }) end
    end
  end
end
local function many_typed()
  if not (many and many.live) or many.buf ~= api.nvim_get_current_buf() then return end
  local own = api.nvim_buf_get_extmark_by_id(0, mc, many.own, { details = true })
  if not own[1] then return M.many_end() end
  local text = M.text({ own[1], own[2] }, { own[3].end_row, own[3].end_col })
  if text ~= many.text then
    many.text = text
    pcall(vim.cmd, 'undojoin')
    for _, m in ipairs(api.nvim_buf_get_extmarks(0, mc, 0, -1, { details = true })) do
      if m[1] ~= many.own then
        api.nvim_buf_set_text(0, m[2], m[3], m[4].end_row, m[4].end_col, vim.split(text, '\n'))
        local lines = vim.split(text, '\n')
        api.nvim_buf_set_extmark(0, mc, m[2], m[3], { id = m[1], end_row = m[2] + #lines - 1, end_col = #lines == 1 and m[3] + #text or #lines[#lines], right_gravity = false, end_right_gravity = true })
      end
    end
  end
  M.many_show()
end
function M.many_back()      -- Backspace where nothing typed is left: one letter before each place
  pcall(vim.cmd, 'undojoin')
  for _, m in ipairs(api.nvim_buf_get_extmarks(0, mc, 0, -1, {})) do
    local p = api.nvim_buf_get_extmark_by_id(0, mc, m[1], {})
    local n = p[2] > 0 and #fn.matchstr(M.line(p[1]):sub(1, p[2]), '.$') or 0
    if n > 0 then api.nvim_buf_set_text(0, p[1], p[2] - n, p[1], p[2], {}) end
  end
  M.many_show()
end
function M.many_on() return many ~= nil and #places() > 0 end

--- From one place of a snippet to the next. Neovim selects the text there with keys of its normal mode, which are typed into the
--- text here: its keys are left out, and the place is selected in our way.
local function own_snippets()
  local jump = vim.snippet.jump
  function vim.snippet.jump(way)
    local at = vim.snippet._session and vim.snippet._session:get_dest_index(way) and vim.snippet._session
    local feed = api.nvim_feedkeys
    api.nvim_feedkeys = function() end
    local ok, why = pcall(jump, way)
    api.nvim_feedkeys = feed
    if not ok then error(why, 0) end
    local place = at and at.current_tabstop
    if not place or place.choices then return end
    local r = place:get_range()
    if place.index == 0 or r[1] == r[3] and r[2] == r[4] then unselect(); set { r[3], r[4] } else M.select({ r[1], r[2] }, { r[3], r[4] }) end
  end
end

function M.escape()
  if fn.pumvisible() == 1 then feed '<C-e>' end
  if many then M.many_end(); api.nvim_buf_clear_namespace(0, cursors, 0, -1) end
  if vim.snippet.active() then vim.snippet.stop() end
  for _, w in ipairs(api.nvim_list_wins()) do if vim.w[w].ary_peek or api.nvim_win_get_config(w).relative ~= '' and vim.w[w]['textDocument/hover'] then pcall(api.nvim_win_close, w, true) end end
  unselect()
end

function M.setup()
  local group = api.nvim_create_augroup('ary.edit', {})
  local function on(events, call, pattern) api.nvim_create_autocmd(events, { group = group, pattern = pattern, callback = call }) end
  -- At once and not a moment later: the next key may be waiting already, and here a letter would be a command.
  on('ModeChanged', function() M.ready() end, '*:n')
  on({ 'WinEnter', 'BufEnter', 'TermOpen', 'CmdlineLeave' }, function() M.ready() end)
  -- After a terminal Neovim believes it is in the middle of a command and waits for its end: here is one.
  on('TermLeave', function() vim.schedule(function() if vim.bo.buftype ~= 'terminal' then M.ready(); feed '<Cmd><CR>' end end) end)
  -- Suggestions come from typing, not from the cursor standing beside a word.
  on('InsertEnter', function() if vim.b.ary == nil then vim.bo.autocomplete = false end end)
  on('InsertCharPre', function() if vim.b.ary == nil and vim.bo.buftype == '' then vim.bo.autocomplete = true end end)
  on('InsertEnter', function() if many and not many.live then if #places() > 0 then M.many_begin() else many = nil end end end)
  on({ 'TextChangedI', 'TextChangedP' }, many_typed)
  on('CursorMovedI', function()      -- away from the place that was typed in: one cursor again
    if not (many and many.live) then return end
    local own, p = api.nvim_buf_get_extmark_by_id(0, mc, many.own, { details = true }), M.cursor()
    if not own[1] or before(p, own) or before({ own[3].end_row, own[3].end_col }, p) then M.many_end(); api.nvim_buf_clear_namespace(0, cursors, 0, -1) end
  end)
  on('BufLeave', function() if many then M.many_end() end end)
  -- One step of undo for each word.
  local last
  on('InsertCharPre', function() local space = vim.v.char:find '%s' ~= nil; if space and last == false then M.new_step() end; last = space end)
  on('FileType', function()
    vim.bo.formatoptions = 'jql'
    if vim.bo.filetype == 'python' then vim.bo.indentexpr, vim.bo.indentkeys = "v:lua.require'ary.edit'.python_indent()", 'o,O' end
  end)

  vim.defer_fn(own_snippets, 100)

  local map = vim.keymap.set
  for open, close in pairs(closes) do
    map('i', open, opener(open), { expr = true })
    map('s', open, M.surround(open))
    if open ~= close then map('i', close, function() local _, next = around(); return next == close and '<Right>' or close end, { expr = true }) end
  end
  map('i', '<BS>', function()
    if many and many.live and many.text == '' then return "<Cmd>lua require'ary.edit'.many_back()<CR>" end
    local prev, next = around(); return prev ~= '' and closes[prev] == next and vim.b.ary ~= 'field' and '<BS><Del>' or '<BS>'
  end, { expr = true })
  for _, key in ipairs { '<BS>', '<Del>', '<C-h>' } do map('s', key, M.remove) end
  map('i', '<CR>', enter, { expr = true })
  map('i', '<Tab>', tab, { expr = true })
  map('i', '<S-Tab>', function() if vim.snippet.active { direction = -1 } then vim.snippet.jump(-1) else M.indent(-1) end end)
  map('s', '<Tab>', function() M.tab_selected(1) end); map('s', '<S-Tab>', function() M.tab_selected(-1) end)
  map('s', '<CR>', function() M.remove(); feed '<CR>' end)
end

return M
