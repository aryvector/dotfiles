-- The debugger, with the adapters that the extensions of Code have brought: CodeLLDB for C, C++ and Rust, debugpy for Python.
-- nvim-dap talks to them. The breakpoints are ours (ary.marks): nvim-dap gets them when it starts and when one changes.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit, tabs, side = require 'ary.ui', require 'ary.edit', require 'ary.tabs', require 'ary.side'
local marks, plugins = require 'ary.marks', require 'ary.plugins'
local dap      -- once it is loaded
local open = { ['1'] = true }      -- what is unfolded among the variables, the first group from the beginning
local folder = function() return require('ary.folders').memory end

local function session() return dap and dap.session() end
local wait = vim.uv.new_timer()
local function paint() wait:start(30, 0, vim.schedule_wrap(function()
  local s = session()
  local f = s and s.stopped_thread_id and s.current_frame
  local path = f and f.source and f.source.path
  marks.arrow = path and fn.bufexists(path) == 1 and { fn.bufadd(path), f.line - 1 } or nil
  local list = side.listed 'debug'; if list then list.paint() else vim.cmd 'redraw!' end
end)) end

local function adapter(kind)
  if kind == 'python' then
    local path = plugins.of_code 'ms-python.debugpy-*/bundled/libs/debugpy/adapter'
    if path then return { type = 'executable', command = 'python3', args = { path }, options = { source_filetype = 'python' } } end
    vim.notify('Debugging Python needs debugpy. The extension "Python Debugger" (ms-python.debugpy) of Code brings it, and it was not found.', vim.log.levels.WARN)
  else
    local path = plugins.of_code 'vadimcn.vscode-lldb-*/adapter/codelldb'
    if path then return { type = 'executable', command = path } end
    vim.notify('Debugging C, C++ and Rust needs CodeLLDB. The extension "CodeLLDB" (vadimcn.vscode-lldb) of Code brings it, and it was not found.', vim.log.levels.WARN)
  end
end
local KIND = { python = 'python', debugpy = 'python', lldb = 'lldb', codelldb = 'lldb' }      -- the names in launch.json

--- All breakpoints to nvim-dap, and to a program that runs already. gone: a file that may have none any more.
local function hand_over(gone)
  local points = require 'dap.breakpoints'
  points.clear()
  for _, m in ipairs(marks.list 'stop') do if vim.uv.fs_stat(m.path) then
    local buf = fn.bufadd(m.path); fn.bufload(buf)
    if m.row < api.nvim_buf_line_count(buf) then points.set({}, buf, m.row + 1) end
  end end
  local all = points.get()
  if gone then all[gone] = all[gone] or {} end
  for _, s in pairs(dap.sessions()) do s:set_breakpoints(all) end
end
local function load()
  if dap then return true end
  for _, name in ipairs { 'DapBreakpoint', 'DapBreakpointCondition', 'DapBreakpointRejected', 'DapLogPoint', 'DapStopped' } do fn.sign_define(name, { culhl = 'CursorLineSign', linehl = name == 'DapStopped' and 'AryStop' or '' }) end      -- drawn by ary.marks; a sign with nothing at all is not kept
  if not plugins.need 'nvim-dap' then return false end
  dap = require 'dap'
  local how = dap.defaults.fallback
  how.switchbuf = function(buf, line, column) tabs.open(api.nvim_buf_get_name(buf), { row = line - 1, column = math.max(0, column - 1) }) end
  how.terminal_win_cmd = function()
    local buf = ui.scratch 'terminal'; vim.bo[buf].bufhidden = 'hide'
    -- What CodeLLDB started the program with ends with an error of its own when the program ends. That is nothing to read.
    api.nvim_create_autocmd('TermClose', { buffer = buf, once = true, callback = vim.schedule_wrap(function()
      for i, line in ipairs(api.nvim_buf_is_valid(buf) and api.nvim_buf_get_lines(buf, 0, -1, false) or {}) do
        if vim.startswith(line, 'Error: Error("EOF while parsing') then vim.bo[buf].modifiable = true; api.nvim_buf_set_lines(buf, i - 1, i, false, { '' }); vim.bo[buf].modifiable = false end
      end
    end) })
    return buf, side.panel('run', buf, false)
  end
  for _, name in ipairs { 'stackTrace', 'scopes', 'variables', 'threads', 'event_stopped', 'event_continued', 'event_exited' } do dap.listeners.after[name].ary = paint end
  dap.listeners.on_session.ary = paint
  return true
end

-- ---- start, stop, step

local function own(done)      -- without a launch.json: the program of the open file
  require('ary.run').program(function(cmd, dir)
    if vim.bo[tabs.buffer()].filetype == 'python' then done { type = 'python', request = 'launch', name = vim.fs.basename(cmd[2]), program = cmd[2], python = { cmd[1] }, cwd = dir, console = 'integratedTerminal' }
    else done { type = 'lldb', request = 'launch', name = vim.fs.basename(cmd[1]), program = cmd[1], cwd = dir, terminal = 'integrated' } end
  end)
end
local function begin(config)
  local kind = KIND[config.type]
  if not kind then vim.notify(('launch.json asks for the debugger "%s". Here are only "lldb" and "python".'):format(config.type), vim.log.levels.WARN) return end
  local with = adapter(kind)
  if not with then return end
  dap.adapters[config.type] = with
  -- shortcut: a second Python that the program starts runs without the debugger; it would wait for a session of its own, which nvim-dap does not open by itself
  if kind == 'python' and config.subProcess == nil then config.subProcess = false end
  hand_over()
  M.open()
  M.console(true)
  dap.run(config, { filetype = vim.bo[tabs.buffer()].filetype })
end
local OPEN = 'The open file'
local function what()      -- F5 starts
  local name = folder().launch
  return name and name ~= OPEN and name or require('ary.run').project() and vim.bo[tabs.buffer()].filetype ~= 'python' and (folder().target or 'The program of the project') or OPEN
end
local function configs()
  if not vim.uv.fs_stat(fn.getcwd() .. '/.vscode/launch.json') then return {} end
  local ok, all = pcall(function() return require('dap.ext.vscode').getconfigs() end)
  if not ok then vim.notify('launch.json cannot be read: ' .. tostring(all), vim.log.levels.WARN) return {} end
  return all
end
api.nvim_create_autocmd('BufEnter', { group = api.nvim_create_augroup('ary.debug', {}), callback = function(e) if side.listed 'debug' and vim.b[e.buf].ary == nil then paint() end end })
function M.choose(go)
  if not load() then return end
  local names = vim.tbl_map(function(c) return c.name end, configs())
  names[#names + 1] = OPEN
  vim.ui.select(names, { prompt = 'What F5 starts', format_item = function(n) return n == OPEN and what() or n end }, function(name) if name then folder().launch = name; require('ary.folders').keep(true); paint(); if go then M.go() end end end)
end
function M.go()
  if not load() then return end
  local s = session()
  if s then if s.stopped_thread_id then dap.continue() else vim.notify 'It is running. F6 pauses it, Shift+F5 ends it.' end return end
  api.nvim_set_current_win(tabs.group())
  local all = configs()
  if #all > 0 and not folder().launch then return M.choose(true) end
  for _, c in ipairs(all) do if c.name == folder().launch then return begin(c) end end
  own(begin)
end
function M.step(how) if session() then dap[how]() end end
function M.stop() if session() then dap.terminate() end end
function M.again() if session() then dap.restart() else M.go() end end
function M.toggle(buf, row) marks.toggle('stop', buf, row); if session() then hand_over(buf) end; paint() end
function M.clear() marks.remove 'stop'; if session() then for buf in pairs(require('dap.breakpoints').get()) do hand_over(buf) end end; paint() end

-- ---- the console: what the debugger says, and a line to ask it something

function M.panel_here() api.nvim_set_current_win(side.panel('console', ui.scratch 'console', true)) end
function M.console(quiet)
  if not load() then return end
  local repl, from = require 'dap.repl', api.nvim_get_current_win()
  local buf = repl.open({}, "lua require'ary.debug'.panel_here()")
  side.panel('console', buf, not quiet)
  if quiet then api.nvim_set_current_win(from); edit.ready() end
end

-- ---- the side bar

local function value(v) return (v.value or v.result or ''):gsub('%s+', ' ') end
local function rows()
  local s, out = session(), {}
  local function head(text, more) out[#out + 1] = { { '' } }; out[#out + 1] = vim.tbl_extend('force', { { '  ' .. text, 'ArySideHead' } }, more or {}) end
  if not s then
    out[#out + 1] = { { '' } }
    out[#out + 1] = { { ' ' }, { '  \u{eacf} Start  ', 'AryButtonOn' }, { '  F5', 'ArySideMuted' }, pick = M.go }
    out[#out + 1] = { { '' } }
    out[#out + 1] = { { '  ' .. what(), 'ArySideMuted' }, pick = function() M.choose() end }
  elseif not s.stopped_thread_id then
    out[#out + 1] = { { '' } }; out[#out + 1] = { { '  Running...', 'ArySideMuted' } }
  else
    head 'VARIABLES'
    local function show(list, key, deep)
      for i, v in ipairs(list) do
        local id = key == '' and tostring(i) or key .. '/' .. (v.name or i)
        local more = (v.variablesReference or 0) > 0
        local turn = more and function() open[id] = not open[id]; paint() end or nil
        out[#out + 1] = { { ('  '):rep(deep + 1) .. (more and (open[id] and '\u{eab4} ' or '\u{eab6} ') or '  '), 'ArySideMuted' }, { v.name, key ~= '' and 'AryName' or nil }, { key ~= '' and '  ' .. value(v):sub(1, 200) or '' }, pick = turn,
          keys = { ['<Right>'] = not open[id] and turn or nil, ['<Left>'] = open[id] and turn or nil }, menu = key ~= '' and { { 'Copy the value', '', function() fn.setreg('+', v.value) end } } or nil }
        if more and open[id] then
          if v.variables then show(v.variables, id, deep + 1)
          elseif not v.asked then v.asked = true; s:request('variables', { variablesReference = v.variablesReference }, function(_, r) v.variables = r and r.variables or {}; paint() end) end
        end
      end
    end
    show(s.current_frame and s.current_frame.scopes or {}, '', 0)
    head 'CALL STACK'
    -- shortcut: of a program with threads only the one that has stopped shows its calls; dap.ui.widgets.threads has them all
    for _, f in ipairs((s.threads[s.stopped_thread_id] or {}).frames or {}) do
      local file = f.source and f.source.path and vim.fs.basename(f.source.path) .. ':' .. f.line or ''
      local room = api.nvim_win_get_width(side.listed 'debug'.win) - ui.width(file) - 8
      out[#out + 1] = { { f == s.current_frame and '  \u{eab6} ' or '    ', 'ArySideHead' }, { ui.width(f.name) > room and f.name:sub(1, math.max(1, room - 1)) .. '…' or f.name }, { '  ' .. file, 'ArySideMuted' }, pick = function() s:_frame_set(f); paint() end }
    end
  end
  local stops = marks.list 'stop'
  if #stops > 0 then
    head('BREAKPOINTS', { icons = { { '\u{ea81}', M.clear } } })
    for _, m in ipairs(stops) do
      local away = function() local buf = fn.bufadd(m.path); fn.bufload(buf); M.toggle(buf, m.row) end
      out[#out + 1] = { { '  ● ', 'AryBad' }, { vim.fs.basename(m.path) .. ':' .. m.row + 1 }, { '  ' .. tabs.folder_of(m.path), 'ArySideMuted' }, icons = { { '×', away } }, keys = { ['<Del>'] = away }, pick = function(stay) tabs.open(m.path, { look = true, row = m.row, stay = stay }) end }
    end
  elseif not s then out[#out + 1] = { { '' } }; out[#out + 1] = { { '  A click left of a line number,', 'ArySideMuted' } }; out[#out + 1] = { { '  or F9, sets a breakpoint.', 'ArySideMuted' } } end
  return out
end
local function buttons()
  local s = session()
  if not s then return { { '\u{eb9b}', function() M.console() end } } end
  return { s.stopped_thread_id and { '\u{eacf}', M.go } or { '\u{ead1}', function() M.step 'pause' end }, { '\u{ead6}', function() M.step 'step_over' end }, { '\u{ead4}', function() M.step 'step_into' end }, { '\u{ead5}', function() M.step 'step_out' end }, { '\u{ead2}', M.again }, { '\u{ead7}', M.stop } }
end
function M.open(focus)
  local from = api.nvim_get_current_win()
  if not side.listed 'debug' then side.list('debug', { title = 'Debug', rows = rows, buttons = buttons }) end
  api.nvim_set_current_win(focus and side.listed 'debug'.win or api.nvim_win_is_valid(from) and from or tabs.group())
  edit.ready()
end

return M
