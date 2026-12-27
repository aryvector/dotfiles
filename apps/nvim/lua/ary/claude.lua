-- Claude Code at the right of the files, in a terminal. claudecode.nvim tells it which file is open and what is selected, and shows what
-- it wants to change as a comparison, as the extension of Code does. Nothing of this is loaded or listens before the first use.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit, tabs, side = require 'ary.ui', require 'ary.edit', require 'ary.tabs', require 'ary.side'
local buf, job, width, clock      -- the terminal, its program, how wide its window was, and what looks for changed files

local function window() for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do if vim.w[w].ary_beside then return w end end end
local function running() return buf and api.nvim_buf_is_valid(buf) end
function M.program() for _, p in ipairs { 'claude', vim.env.HOME .. '/.local/bin/claude' } do if fn.executable(p) == 1 then return fn.exepath(p) end end end

local function show(focus)
  local w, from = window(), tabs.group()
  if not w then
    w = api.nvim_open_win(buf, false, { split = 'right', win = -1, width = math.min(width or math.max(48, math.floor(vim.o.columns * .36)), math.floor(vim.o.columns / 2)) })
    vim.w[w].ary_beside = true
    tabs.last = from
  end
  local o = vim.wo[w][0]
  o.number, o.signcolumn, o.statuscolumn, o.cursorline, o.winfixwidth, o.list, o.winbar, o.scrolloff, o.sidescrolloff = false, 'no', '', false, true, false, "%{%v:lua.require'ary.claude'.head()%}", 0, 0
  if focus then api.nvim_set_current_win(w) end
  edit.ready()
end
function M.head()
  local button = function(name, sign) return ('%%@v:lua.%s@ %s %%X'):format(name, sign) end
  return '%#AryPanel#  CLAUDE CODE%#AryPanelOff#%=' .. button('AryClaudeSend', '@') .. button('AryClaudeEnd', '\u{ea81}') .. button('AryClaudeHide', '×') .. ' '
end
local function back() api.nvim_set_current_win(tabs.group()); edit.ready() end
function M.hide() local w = window(); if w then width = api.nvim_win_get_width(w); if api.nvim_get_current_win() == w then back() end; api.nvim_win_close(w, true); edit.ready() end end
function M.stop() if running() then fn.jobstop(job) end end

local function diff_away() for _, w in ipairs(tabs.groups()) do local b = api.nvim_win_get_buf(w); if M.proposal(b) then require('claudecode.diff')._cleanup_diff_state(vim.b[b].claudecode_diff_tab_name, 'Claude has ended') end end end
local function start(env)
  local program = M.program()
  buf = ui.scratch 'terminal'
  vim.bo[buf].bufhidden = 'hide'
  local mine = buf
  show(true)
  job = fn.jobstart({ program }, { term = true, cwd = fn.getcwd(), env = side.env(env), clear_env = true, on_exit = function() vim.schedule(function()
    clock:stop()
    if buf == mine then M.hide(); buf = nil end
    diff_away()
    if api.nvim_buf_is_valid(mine) then api.nvim_buf_delete(mine, { force = true }) end
  end) end })
  vim.keymap.set('n', '<LeftRelease>', function() vim.schedule(edit.ready) end, { buffer = mine })
  vim.keymap.set('t', '<S-CR>', function() fn.chansend(job, '\27\r') end, { buffer = mine })      -- a new line in the message
  -- What it writes shows at once in the files that are open. One with changes of your own stays, and saving it asks.
  clock = clock or vim.uv.new_timer()
  clock:start(1000, 1000, vim.schedule_wrap(function() if fn.getcmdwintype() == '' then vim.cmd 'silent! checktime' end end))
end

local plugin
local function load()
  if plugin then return true end
  if not M.program() then vim.notify('Claude Code is not installed: there is no program called claude.', vim.log.levels.WARN) return false end
  if not require('ary.plugins').need 'claudecode.nvim' then return false end
  local nothing = function() end
  local function open(_, env, _, focus) if running() then show(focus ~= false) else start(env) end end
  plugin = require 'claudecode'
  plugin.setup {
    log_level = 'warn', focus_after_send = true,
    diff_opts = { keep_terminal_focus = true, auto_resize_terminal = false, on_new_file_reject = 'close_window' },
    terminal = { provider = { setup = nothing, open = open, close = M.hide, simple_toggle = open, focus_toggle = open, get_active_bufnr = function() return running() and buf or nil end, is_available = function() return true end } },
  }
  -- What it wants to change stands in a part of its own, with the two answers over it, beside the file as it is.
  local diff = require 'claudecode.diff'
  local compare = diff.open_diff_blocking
  function diff.open_diff_blocking(old, ...)
    if package.loaded['ary.git'] then require('ary.git').finish() end      -- one comparison at a time
    local b = fn.bufnr(old)
    if b ~= -1 and vim.bo[b].modified then      -- the question then stands in its terminal
      vim.notify('Claude wants to change ' .. vim.fs.basename(old) .. ', which has changes that you did not save. Save them first, then answer.', vim.log.levels.WARN)
      error { code = -32000, message = 'The file has unsaved changes in the editor', data = old }
    end
    if vim.uv.fs_stat(old) then tabs.open(old, { look = true, stay = true }) end
    return compare(old, ...)
  end
  -- In a box, a list or a proposal it still sees the file you came from.
  local seen = require 'claudecode.selection'
  local terminal = seen.is_claude_terminal_buffer
  function seen.is_claude_terminal_buffer(b) return terminal(b) or api.nvim_buf_is_valid(b) and (vim.b[b].ary ~= nil or M.proposal(b)) end
  api.nvim_create_autocmd('User', { pattern = 'ClaudeCodeDiffOpened', callback = function(e)
    local w = e.data.diff_window
    if not api.nvim_win_is_valid(w) then return end
    local b = api.nvim_win_get_buf(w)
    vim.b[b].ary_title, vim.b[b].ary_name = vim.fs.basename(e.data.file_path) .. ' (Claude)', 'Claude'
    if e.data.is_new_file and #tabs.groups() > 2 then pcall(api.nvim_win_close, e.data.target_window, true); vim.wo[w].diff = false end      -- nothing to compare it with
    tabs.only(w, b); tabs.last = w
    for _, x in ipairs(tabs.groups()) do tabs.dress(x) end
    vim.cmd.redrawstatus { bang = true }
  end })
  api.nvim_create_autocmd('User', { pattern = 'ClaudeCodeDiffClosed', callback = function() vim.schedule(function() for _, x in ipairs(tabs.groups()) do tabs.dress(x) end; edit.ready() end) end })
  return true
end

--- Ctrl+Esc: there, and back to the file.
function M.toggle()
  if running() and window() == api.nvim_get_current_win() then return back() end
  if load() then require('claudecode.terminal').open() end
end
--- The open file, or the lines that are selected, into the message to Claude.
function M.send()
  local path = tabs.path()
  if not path or vim.bo[tabs.buffer()].buftype ~= '' then vim.notify 'There is no file to send.' return end
  local a, b
  if api.nvim_get_current_win() == tabs.group() then a, b = edit.selection() end
  if not load() then return end
  local last = b and (b[2] == 0 and b[1] > a[1] and b[1] - 1 or b[1])      -- a selection up to the start of a line does not mean that line
  local ok, why = plugin.send_at_mention(path, a and a[1], last, 'aryshell')
  if not ok then vim.notify('Not sent: ' .. tostring(why), vim.log.levels.WARN) end
end
--- The answer to a proposal: is this buffer one, and take it or not.
function M.proposal(b) return vim.b[b].claudecode_diff_tab_name ~= nil end
function M.answer(yes)
  local b = tabs.buffer()
  if not M.proposal(b) then
    b = nil
    for _, w in ipairs(tabs.groups()) do if M.proposal(api.nvim_win_get_buf(w)) then b = api.nvim_win_get_buf(w) end end
    if not b then vim.notify 'Claude has not proposed a change.' return end
  end
  local diff = require 'claudecode.diff'
  api.nvim_buf_call(b, yes and diff.accept_current_diff or diff.deny_current_diff)
end

for name, call in pairs { AryClaudeSend = M.send, AryClaudeEnd = M.stop, AryClaudeHide = M.hide } do _G[name] = function() vim.schedule(call) end end

return M
