-- Every command with its key, once: this list makes the keys, the list behind Ctrl+Shift+P, and the menu of the right mouse button.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit, tabs, side, coding = require 'ary.ui', require 'ary.edit', require 'ary.tabs', require 'ary.side', require 'ary.coding'
local find = require 'ary.find'

function M.go_to_line()
  local last = api.nvim_buf_line_count(tabs.buffer())
  ui.ask({ prompt = 'Go to line', hint = ('1 to %d, or line:column'):format(last) }, function(x) local l, c = (x or ''):match '^:?(%d+)[:, ]*(%d*)'; if l then local win = tabs.group(); edit.normal "m'"; api.nvim_win_set_cursor(win, { math.max(1, math.min(tonumber(l), last)), math.max(0, (tonumber(c) or 1) - 1) }); edit.normal 'zz' end end)
end

local listing = {}      -- the files of a folder, kept while the box is open
local function files()
  if listing.root == fn.getcwd() and vim.uv.now() - listing.time < 3000 then return listing.all end
  local cmd = fn.executable 'rg' == 1 and { 'rg', '--files', '--hidden', '--glob', '!.git' } or { 'find', '.', '-type', 'f', '-not', '-path', '*/.git/*', '-printf', '%P\n' }
  local all = vim.split(vim.system(cmd, { cwd = fn.getcwd(), text = true, timeout = 4000 }):wait().stdout or '', '\n', { trimempty = true })
  table.sort(all)
  listing = { root = fn.getcwd(), time = vim.uv.now(), all = all }
  return all
end
local function in_order(query)
  local rows, root, seen = {}, fn.getcwd() .. '/', {}
  local function row(path, at, note) local name = vim.fs.basename(path); local dir = path:sub(1, #path - #name - 1); local r = vim.list_extend({ { '  ' } }, ui.lit(name, at, nil, #path - #name)); r[#r + 1] = { '  ' .. dir, 'AryMuted' }; r.right = note and { { note, 'AryMuted' } }; r.item = path; return r end
  if query == '' then      -- the ones used last come first
    for _, win in ipairs { tabs.group() } do for _, buf in ipairs(tabs.recently(win)) do local p = tabs.path(buf); if p and buf ~= tabs.buffer() and vim.startswith(p, root) then seen[p:sub(#root + 1)] = true; rows[#rows + 1] = row(p:sub(#root + 1), {}, 'used last') end end end
    for _, p in ipairs(files()) do if not seen[p] then rows[#rows + 1] = row(p, {}) end; if #rows > 300 then break end end
    return rows
  end
  local all, small, words = files(), query:lower():gsub('%s', ''), {}
  local r = fn.matchfuzzypos(all, small, { limit = 400 })
  for i, p in ipairs(r[1]) do      -- a name that begins with the words, one that has them in it, then the rest
    local name = vim.fs.basename(p):lower()
    words[i] = { path = p, at = r[2][i], rank = (vim.startswith(name, small) and 0 or name:find(small, 1, true) and 1 or 2) * 1000 + i }
  end
  table.sort(words, function(a, b) return a.rank < b.rank end)
  for i, w in ipairs(words) do if i > 200 then break end; rows[i] = row(w.path, w.at) end
  rows.note = 'No file has this name'
  return rows
end
local function shown(key) return key and (key:gsub('^<', ''):gsub('>$', ''):gsub('C%-', 'Ctrl+'):gsub('S%-', 'Shift+'):gsub('M%-', 'Alt+'):gsub('CR', 'Enter'):gsub('Bslash', '\\'):gsub('%+(%l)$', function(l) return '+' .. l:upper() end)) or '' end
function M.box(start)
  listing = {}
  ui.pick { hint = 'Name of a file  (> commands, : line)', text = start, pick = function(item) if type(item) == 'table' then item[3]() else tabs.open(fn.getcwd() .. '/' .. item) end end,
    items = function(query)
      if query:sub(1, 1) == '>' then
        return ui.fuzzy(vim.tbl_filter(function(c) return not c.hidden end, M.commands), vim.trim(query:sub(2)), function(c) return c[1] end, function(c, at) return vim.list_extend({ { '  ' } }, vim.tbl_extend('force', ui.lit(c[1], at), { right = { { shown(type(c[2]) == 'table' and c[2][1] or c[2]), 'AryMuted' } } })) end)
      elseif query:sub(1, 1) == ':' then return { { { '  Go to line ' .. query:sub(2) }, item = { '', '', function() local n = tonumber(query:match '%d+'); if n then api.nvim_win_set_cursor(0, { math.min(math.max(n, 1), api.nvim_buf_line_count(0)), 0 }); edit.normal 'zz' end end } } } end
      return in_order(query)
    end }
end

-- { name, key or keys, what it does, hidden = not in the list, field = also in a box to type in, term = also in the terminal }
M.commands = {
  { 'File: New', '<C-n>', tabs.new }, { 'File: Open folder...', nil, function() require('ary.folders').choose() end },
  { 'File: Folders used before...', '<C-r>', function() vim.ui.select(require('ary.folders').recent(), { prompt = 'Open folder', format_item = function(p) return fn.fnamemodify(p, ':~') end }, function(p) if p then require('ary.folders').open(p) end end) end },
  { 'File: Save', '<C-s>', function() tabs.save() end }, { 'File: Save as...', '<C-S-s>', function() tabs.save_as() end }, { 'File: Save all', nil, function() tabs.save_all() end },
  { 'File: Close', { '<C-w>', '<C-F4>' }, function() tabs.close() end, term = true }, { 'File: Open the one closed last', '<C-S-t>', tabs.reopen }, { 'Quit', '<C-q>', tabs.quit, term = true },
  { 'Go to a file...', '<C-p>', function() M.box '' end, term = true }, { 'Show all commands', { '<C-S-p>', '<F1>' }, function() M.box '>' end, term = true }, { 'Go to line...', '<C-g>', M.go_to_line }, { 'Go to symbol...', '<C-S-o>', coding.symbols },
  { 'Go back', '<M-Left>', function() edit.normal '\15' end }, { 'Go forward', '<M-Right>', function() edit.normal '1\9' end },
  { 'Tabs: The one used before', '<C-Tab>', function() tabs.recent(1) end, term = true }, { 'Tabs: Back again', '<C-S-Tab>', function() tabs.recent(-1) end, term = true }, { 'Tabs: Next', '<C-PageDown>', function() tabs.beside(1) end }, { 'Tabs: Previous', '<C-PageUp>', function() tabs.beside(-1) end },
  { 'Tabs: Move to the right', '<C-S-PageDown>', function() tabs.shift(1) end }, { 'Tabs: Move to the left', '<C-S-PageUp>', function() tabs.shift(-1) end },
  { 'View: Split right', '<C-Bslash>', function() tabs.split() end }, { 'View: Split down', nil, function() tabs.split 'below' end }, { 'View: Other part of the split', '<C-0>', tabs.other },
  { 'View: File list on or off', '<C-b>', side.toggle, term = true }, { 'View: Go to the file list', '<C-S-e>', function() side.files(true) end, term = true }, { 'View: Search in all files', '<C-S-f>', function() side.search() end, term = true }, { 'View: Replace in all files', '<C-S-h>', function() side.search(nil, true) end, term = true }, { 'Edit: Take back the last replace in all files', nil, side.replace_back },
  { 'View: Terminal on or off', { '<C-`>', '<C-j>' }, side.terminal_focus, term = true }, { 'View: New terminal', '<C-S-`>', function() _G.AryTermNew() end, term = true }, { 'View: Problems', '<C-S-m>', coding.problems }, { 'View: Long lines go on below', '<M-z>', function() local w = tabs.group(); vim.wo[w][0].wrap = not vim.wo[w].wrap end },
  { 'Edit: Undo', '<C-z>', edit.undo, field = true }, { 'Edit: Redo', { '<C-S-z>', '<C-y>' }, edit.redo, field = true }, { 'Edit: Cut', { '<C-x>', '<S-Del>' }, edit.cut, field = true }, { 'Edit: Copy', { '<C-c>', '<C-Insert>', '<C-S-c>' }, edit.copy, field = true }, { 'Edit: Paste', { '<C-v>', '<S-Insert>', '<C-S-v>' }, edit.paste, field = true }, { 'Edit: Select all', '<C-a>', edit.all, field = true },
  { 'Edit: Find', '<C-f>', function() find.open() end }, { 'Edit: Replace', '<C-h>', function() find.open(true) end }, { 'Edit: Next hit', '<F3>', function() find.next(1) end }, { 'Edit: Previous hit', '<S-F3>', function() find.next(-1) end },
  { 'Edit: Also the next same word', '<C-d>', function() edit.next_same() end }, { 'Edit: All the same words', { '<C-S-l>', '<C-F2>' }, function() edit.next_same(true) end }, { 'Edit: Cursor above too', '<C-M-Up>', function() edit.cursor_beside(-1) end }, { 'Edit: Cursor below too', '<C-M-Down>', function() edit.cursor_beside(1) end },
  { 'Edit: Comment on or off', { '<C-/>', '<C-_>' }, edit.comment }, { 'Edit: Delete line', '<C-S-k>', edit.delete_lines }, { 'Edit: Move line up', '<M-Up>', function() edit.move_lines(-1) end }, { 'Edit: Move line down', '<M-Down>', function() edit.move_lines(1) end }, { 'Edit: Copy line up', '<S-M-Up>', function() edit.copy_lines(-1) end }, { 'Edit: Copy line down', '<S-M-Down>', function() edit.copy_lines(1) end },
  { 'Edit: New line below', '<C-CR>', function() edit.new_line(true) end }, { 'Edit: New line above', '<C-S-CR>', function() edit.new_line(false) end }, { 'Edit: Select line', '<C-l>', edit.select_line }, { 'Edit: Indent more', '<C-]>', function() edit.indent(1) end }, { 'Edit: Indent less', nil, function() edit.indent(-1) end }, { 'Edit: Take away spaces at the ends of lines', nil, edit.trim },
  { 'Edit: Align', '<M-a>', function() edit.align() end }, { 'Edit: Align at a sign...', nil, edit.align_at }, { 'Code: Comment for Doxygen above the function', '<C-M-d>', function() coding.describe() end }, { 'View: TODO and FIXME in all files', '<C-M-t>', side.todos, term = true },
  { 'Bookmarks: On or off', '<C-M-k>', function() require('ary.marks').toggle('book', tabs.buffer(), api.nvim_win_get_cursor(tabs.group())[1] - 1) end }, { 'Bookmarks: Next', '<C-M-l>', function() require('ary.marks').go(1) end }, { 'Bookmarks: Previous', '<C-M-j>', function() require('ary.marks').go(-1) end }, { 'Bookmarks: List...', nil, function() require('ary.marks').books() end }, { 'Bookmarks: Take away all', nil, function() require('ary.marks').remove 'book' end },
  { 'Code: Go to definition', '<F12>', coding.definition }, { 'Code: Find references', '<S-F12>', coding.references }, { 'Code: Rename', '<F2>', coding.rename }, { 'Code: Quick fix', '<C-.>', coding.fix }, { 'Code: Format file', { '<S-M-f>', '<M-F>', '<C-S-i>' }, coding.format }, { 'Code: Sort the imports', nil, coding.sort_imports }, { 'Code: Suggest', '<C-Space>', function() if #vim.lsp.get_clients { bufnr = 0, method = 'textDocument/completion' } > 0 then vim.lsp.completion.get() else api.nvim_feedkeys(vim.keycode '<C-x><C-n>', 'n', false) end end }, { 'Code: What is this', nil, function() local p = api.nvim_win_get_cursor(tabs.group()); coding.peek(p[1] - 1, p[2], 'cursor') end },
  { 'Code: Next problem', '<F8>', function() coding.next_problem(1) end }, { 'Code: Previous problem', '<S-F8>', function() coding.next_problem(-1) end }, { 'Code: Matching bracket', '<C-S-Bslash>', function() edit.normal '%' end }, { 'Code: Language of this file...', nil, function() require('ary.status').languages() end },
  { 'Run', '<C-F5>', function() require('ary.run').run() end }, { 'Run the build task of tasks.json', '<C-S-b>', function() require('ary.run').task() end, term = true }, { 'CMake: Build', '<F7>', function() require('ary.run').build() end }, { 'CMake: Configure', nil, function() require('ary.run').configure() end }, { 'CMake: Choose the program...', nil, function() require('ary.run').choose() end }, { 'Debug: Start or go on', '<F5>', function() require('ary.debug').go() end, term = true }, { 'Debug: Stop', '<S-F5>', function() require('ary.debug').stop() end, term = true }, { 'Debug: Again from the start', '<C-S-F5>', function() require('ary.debug').again() end, term = true }, { 'Debug: Pause', '<F6>', function() require('ary.debug').step 'pause' end, term = true },
  { 'Debug: Step over', '<F10>', function() require('ary.debug').step 'step_over' end, term = true }, { 'Debug: Step into', '<F11>', function() require('ary.debug').step 'step_into' end, term = true }, { 'Debug: Step out', '<S-F11>', function() require('ary.debug').step 'step_out' end, term = true },
  { 'Debug: Breakpoint on or off', '<F9>', function() require('ary.debug').toggle(tabs.buffer(), api.nvim_win_get_cursor(tabs.group())[1] - 1) end }, { 'Debug: Take away all breakpoints', nil, function() require('ary.debug').clear() end }, { 'Debug: Choose what to start...', nil, function() require('ary.debug').choose() end }, { 'View: Run and debug', '<C-S-d>', function() require('ary.debug').open(true) end, term = true }, { 'View: Console of the debugger', '<C-S-y>', function() require('ary.debug').console() end, term = true },
  { 'Git: Look at this change', nil, function() coding.git 'look' end }, { 'Git: Take this change back', nil, function() coding.git 'back' end }, { 'Git: Next change', '<M-F5>', function() coding.git 'next' end }, { 'Git: Previous change', '<S-M-F5>', function() coding.git 'before' end }, { 'Git: Who wrote this line', nil, function() coding.git 'who' end }, { 'View: Git', '<C-S-g>', function() require('ary.git').open() end, term = true }, { 'Git: Commit', nil, function() require('ary.git').commit() end },
  { 'Git: Compare this file with the last commit', nil, function() require('ary.git').compare_open() end },
  { 'Claude Code: There, and back to the file', '<C-Esc>', function() require('ary.claude').toggle() end, term = true }, { 'Claude Code: Send the file or the selected lines', '<M-k>', function() require('ary.claude').send() end }, { 'Claude Code: Take the change', nil, function() require('ary.claude').answer(true) end }, { 'Claude Code: Leave the change', nil, function() require('ary.claude').answer(false) end }, { 'Claude Code: End it', nil, function() require('ary.claude').stop() end },
}

--- Right mouse button in a file: the selection stays when it was hit.
local function text_menu()
  local path = tabs.path()
  local list = { { 'Go to definition', 'F12', coding.definition }, { 'Find references', 'Shift+F12', coding.references }, { 'Rename...', 'F2', coding.rename }, { 'Quick fix...', 'Ctrl+.', coding.fix }, { 'Format file', 'Shift+Alt+F', coding.format }, '-',
    { 'Cut', 'Ctrl+X', edit.cut }, { 'Copy', 'Ctrl+C', edit.copy }, { 'Paste', 'Ctrl+V', edit.paste }, '-', { 'Look at this change', '', function() coding.git 'look' end }, { 'Take this change back', '', function() coding.git 'back' end } }
  if path then vim.list_extend(list, { '-', { 'Copy path', '', function() fn.setreg('+', path) end }, { 'Show in file list', '', function() side.reveal(path) end }, { 'Open in file manager', '', function() side.show_outside(path) end }, { 'Open in terminal', '', function() side.terminal(vim.fs.dirname(path)) end } }) end
  local words, a, b = require('ary.notes').words(4), edit.selection()
  if #words > 0 then words[#words + 1] = '-'; list = vim.list_extend(words, list) end
  if a and b[1] > a[1] then vim.list_extend(list, { '-', { 'Align', 'Alt+A', function() edit.align() end } }) end
  if vim.bo.filetype == 'c' or vim.bo.filetype == 'cpp' then vim.list_extend(list, { '-', { 'Comment for Doxygen', 'Ctrl+Alt+D', function() coding.describe() end } }) end
  if path then vim.list_extend(list, { '-', { 'Send to Claude Code', 'Alt+K', function() require('ary.claude').send() end } }) end
  vim.list_extend(list, { '-', { 'All commands...', 'Ctrl+Shift+P', function() M.box '>' end } })
  ui.menu(list)
end

--- Map a function in the modes a file is in. While suggestions are shown Neovim forbids most things, so they go first.
local calls = {}
function M.run(n) calls[n]() end
local function map(modes, lhs, rhs, how)
  if type(rhs) == 'function' and not how then
    calls[#calls + 1] = rhs
    local n, call = #calls, rhs
    rhs = function()
      if api.nvim_get_mode().mode:find '^i[cx]' then api.nvim_feedkeys(vim.keycode("<C-e><Cmd>lua require'ary.keys'.run(" .. n .. ')<CR>'), 'nit', false) else call() end
    end
  end
  vim.keymap.set(modes, lhs, rhs, how or {})
end

function M.setup()
  -- With Shift, Ctrl or Alt some terminals say F13 to F60 for F1 to F12.
  for from, with in pairs { [12] = 'S', [24] = 'C', [48] = 'M' } do
    for n = 1, 12 do vim.keymap.set({ 'n', 'i', 'x', 's', 't' }, ('<F%d>'):format(from + n), ('<%s-F%d>'):format(with, n), { remap = true }) end
  end
  for _, c in ipairs(M.commands) do
    for _, key in ipairs(type(c[2]) == 'table' and c[2] or { c[2] }) do
      map({ 'i', 's', 'x', 'n' }, key, function() if c.field or c.term or vim.b.ary ~= 'field' then if not c.field then coding.unpeek() end; c[3]() end end)
      if c.term then map('t', key, c[3]) end
    end
  end
  for n = 1, 9 do map({ 'i', 's', 'n', 't' }, '<M-' .. n .. '>', function() tabs.number(n) end) end
  -- the terminal: Ctrl+C stays with it while nothing is selected
  map('t', '<C-S-v>', edit.paste); map('t', '<S-Insert>', edit.paste); map('t', '<C-v>', edit.paste)

  -- moving and deleting by words
  map({ 'i', 's' }, '<C-Left>', function() edit.go_word(-1) end); map({ 'i', 's' }, '<C-Right>', function() edit.go_word(1) end)
  map({ 'i', 's' }, '<C-S-Left>', function() edit.select_to(function(p) return edit.word(p, -1) end) end); map({ 'i', 's' }, '<C-S-Right>', function() edit.select_to(function(p) return edit.word(p, 1) end) end)
  map({ 'i', 's' }, '<S-Home>', function() edit.select_to(edit.home) end)
  map('i', '<Home>', function() local p = edit.home(edit.cursor()); api.nvim_win_set_cursor(0, { p[1] + 1, p[2] }) end)
  map({ 'i', 's' }, '<C-BS>', function() edit.delete_word(-1) end); map({ 'i', 's' }, '<C-Del>', function() edit.delete_word(1) end)
  map({ 'i', 's' }, '<C-Up>', function() edit.normal '\25' end); map({ 'i', 's' }, '<C-Down>', function() edit.normal '\5' end)
  map({ 'i', 's' }, '<Esc>', edit.escape)
  for _, key in ipairs { '<S-Up>', '<S-Down>' } do map('n', key, '<Nop>') end
  -- An arrow ends a selection at its edge.
  for key, first in pairs { ['<Left>'] = true, ['<Right>'] = false } do
    map('s', key, function() local a, b = edit.selection(); if not a then return end; vim.cmd 'normal! \27'; local p = first and a or b; api.nvim_win_set_cursor(0, { p[1] + 1, p[2] }); edit.ready() end)
  end

  -- the mouse: boxes first, then what Neovim does with it
  local function surface() local m = fn.getmousepos(); return ui.surfaces[m.winid], m end
  local all = { 'n', 'i', 's', 'x', 't' }
  for _, key in ipairs { '<LeftMouse>', '<2-LeftMouse>', '<3-LeftMouse>' } do
    map(all, key, function()
      local s, m = surface()
      if m.line == 0 and m.winid > 0 and api.nvim_win_get_config(m.winid).relative == '' then s = nil end      -- the buttons in its head
      if s then M.pressed = true; if s.click then vim.schedule(function() s.click(m, key == '<2-LeftMouse>') end) end; return '' end
      M.pressed = false
      if key == '<2-LeftMouse>' and tabs.is_group(m.winid) then
        if vim.b[api.nvim_win_get_buf(m.winid)].ary == 'welcome' and m.winrow > 1 then vim.schedule(tabs.new); return '' end
        vim.schedule(tabs.keep)
      end
      return key
    end, { expr = true })
  end
  for _, key in ipairs { '<LeftDrag>', '<LeftRelease>' } do map({ 'n', 'i', 's', 'x' }, key, function() if M.pressed then return '' end; return key end, { expr = true }) end
  for key, by in pairs { ['<ScrollWheelUp>'] = -3, ['<ScrollWheelDown>'] = 3 } do
    map(all, key, function() local s = surface(); if s then if s.wheel then vim.schedule(function() s.wheel(by) end) end; return '' end; return key end, { expr = true })
  end
  map({ 'i', 's', 'n' }, '<C-LeftMouse>', '<LeftMouse><Cmd>lua vim.schedule(require("ary.coding").definition)<CR>')
  map({ 'i', 's', 'n' }, '<M-LeftMouse>', function() local m = fn.getmousepos(); if m.winid == api.nvim_get_current_win() and vim.b.ary == nil and m.line > 0 then edit.add_cursor { m.line - 1, math.min(m.column - 1, #edit.line(m.line - 1)) } end end)
  map({ 'i', 's', 'n', 'x' }, '<RightMouse>', function()
    local s, m = surface()
    if m.winid > 0 and vim.b[api.nvim_win_get_buf(m.winid)].ary == 'files' then return side.files_click(m) end
    if s and s.menu then return vim.schedule(function() s.menu(m) end) end
    if s or not tabs.is_group(m.winid) then return end
    if m.winrow == 1 then return api.nvim_feedkeys(vim.keycode '<RightMouse>', 'n', false) end      -- a tab
    if m.winid ~= api.nvim_get_current_win() then api.nvim_set_current_win(m.winid) end
    if vim.b.ary or m.line == 0 then return end
    if m.wincol <= fn.getwininfo(m.winid)[1].textoff then return vim.schedule(function() require('ary.marks').menu(api.nvim_win_get_buf(m.winid), m.line - 1) end) end
    local a, b = edit.selection()
    local p = { m.line - 1, math.max(0, math.min(m.column - 1 + m.coladd, #edit.line(m.line - 1))) }
    local inside = a and (p[1] > a[1] or p[1] == a[1] and p[2] >= a[2]) and (p[1] < b[1] or p[1] == b[1] and p[2] <= b[2])
    if not inside then if a then vim.cmd 'normal! \27' end; api.nvim_win_set_cursor(0, { p[1] + 1, p[2] }); edit.ready() end
    vim.schedule(text_menu)
  end)
  map({ 'i', 's', 'x' }, '<MiddleMouse>', function()
    local s, m = surface()
    if s or not tabs.is_group(m.winid) then return end
    if m.winrow == 1 then return edit.normal(vim.keycode '<MiddleMouse>') end      -- a tab; while typing Neovim would paste
    if m.winid ~= api.nvim_get_current_win() or vim.b.ary or m.line == 0 then return end
    api.nvim_win_set_cursor(0, { m.line, math.min(m.column - 1, #edit.line(m.line - 1)) }); edit.ready(); edit.paste '*'
  end)
  map({ 'i', 's', 'n', 'x' }, '<RightRelease>', '<Nop>'); map({ 'i', 's', 'n', 'x' }, '<RightDrag>', '<Nop>')
  -- a key of the desktop that no program took: Neovim would write its name into the text
  for code = 33, 126 do local ch = string.char(code); map({ 'i', 's', 'n', 'x', 'c' }, '<D-' .. (ch == '<' and 'lt' or ch) .. '>', '<Nop>') end
  -- in a kitty with keys of its own: while this stands it lets the keys of apps/kitty.conf through to here
  if vim.env.KITTY_WINDOW_ID then
    for value, events in pairs { ['=MQ=='] = { 'UIEnter', 'VimResume' }, [''] = { 'VimLeavePre', 'VimSuspend' } } do
      api.nvim_create_autocmd(events, { callback = function() api.nvim_ui_send('\27]1337;SetUserVar=aryshell_code' .. value .. '\7') end })
    end
  end
  -- where there is nothing to type in, a letter does nothing
  api.nvim_create_autocmd('BufWinEnter', { callback = function(e)
    if vim.b[e.buf].ary == 'welcome' then edit.deaf(e.buf) end
  end })
end

return M
