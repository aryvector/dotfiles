-- What is drawn into a text beside the colours of its language: TODO and FIXME, comments that begin with ! ? or *, each step of the
-- indent in a colour of its own, and words that are not in the dictionary.
local M = {}
local api, fn = vim.api, vim.fn
local tabs = require 'ary.tabs'
M.WORDS = { TODO = 'AryTodo', HACK = 'AryTodo', FIXME = 'AryFixme', BUG = 'AryFixme', XXX = 'AryFixme', NOTE = 'AryNote' }
local STARTS = { ['!'] = 'AryBad', ['?'] = 'DiagnosticInfo', ['*'] = 'Added' }
local PROSE = { text = true, markdown = true, gitcommit = true, [''] = true, rst = true, asciidoc = true, tex = true, mail = true }

local function in_comment(buf, row, col)
  if vim.treesitter.highlighter.active[buf] then
    for _, c in ipairs(vim.treesitter.get_captures_at_pos(buf, row, col)) do if vim.startswith(c.capture, 'comment') or c.capture == 'string.documentation' then return true end end
    return false
  end
  return api.nvim_buf_call(buf, function() return fn.synIDattr(fn.synIDtrans(fn.synID(row + 1, col + 1, 1)), 'name') == 'Comment' end)
end
local ns = api.nvim_create_namespace 'ary.notes'
local step
local function line(_, _, buf, row)
  local text = api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''
  local function mark(from, to, look) api.nvim_buf_set_extmark(buf, ns, row, from, { end_col = to, hl_group = look, ephemeral = true, priority = 210 }) end
  local lead, at, n = #text:match '^%s*', 0, 0
  while at < lead do api.nvim_buf_set_extmark(buf, ns, row, at, { virt_text = { { '│', 'AryStep' .. n % 4 + 1 } }, virt_text_pos = 'overlay', hl_mode = 'combine', ephemeral = true }); at = at + (text:byte(at + 1) == 9 and 1 or step); n = n + 1 end
  local from, sign = text:match '[/#%-;][/#%-]*%s+()([!?*])%s'
  if from and in_comment(buf, row, from - 1) then mark(from - 1, #text, STARTS[sign]) end
  if text:find '%u%u%u' then for a, word, b in text:gmatch '%f[%w_]()(%u%u%u+)()%f[^%w_]' do
    if M.WORDS[word] and (PROSE[vim.bo[buf].filetype] or in_comment(buf, row, a - 1)) then mark(a - 1, b - 1, M.WORDS[word]) end
  end end
end

-- ---- words

-- What every program is full of and no dictionary knows. They begin the dictionary of one's own, where they can be taken out again.
local KNOWN = 'TODO FIXME XXX API APIs args argv argc ASCII async autocomplete backend bool boolean callback changelog checkbox CLI CMake codebase config configs const coroutine CPU CSS CSV cwd deduplicate dev dict diff dirname dotfiles endian enum enums env filename filenames filesystem formatter frontend func getter git GitHub GPU GUI hardcoded hostname href HTML HTTP HTTPS IDE init inline int iterable JSON kitty lifecycle linter localhost lookup lua macOS malloc markdown metadata middleware mutex namespace namespaces Neovim nullptr offline param params parser pointer popup preprocessor println py readme refactor regex repo repos runtime SDK setter SQL stateful stateless stderr stdin stdout str struct structs subclass submodule substring symlink symlinks sync syntax timestamp TOML tooltip tuple UI unicode uint url URL URLs username usr UTF util utils validator vec viewport vim wayland whitespace XML YAML'
function M.spell(win)      -- once the first file is on the screen: the dictionary takes a few milliseconds
  if not M.ready then return end
  local buf = api.nvim_win_get_buf(win)
  local file = vim.b[buf].ary == nil and vim.bo[buf].buftype == ''
  vim.wo[win][0].spell = file
  -- In code only what its grammar calls a comment or a text, elsewhere every word.
  if file then vim.bo[buf].spelloptions = PROSE[vim.bo[buf].filetype] and 'camel' or 'camel,noplainbuffer' end
end
local function begin()
  local own = fn.stdpath 'data' .. '/spell/en.utf-8.add'
  if not vim.uv.fs_stat(own) then
    fn.mkdir(vim.fs.dirname(own), 'p'); fn.writefile(vim.split(KNOWN, ' '), own)
    pcall(vim.cmd, 'silent mkspell! ' .. fn.fnameescape(own))
  end
  vim.o.spelllang, vim.o.spellcapcheck, vim.o.spellfile = 'en,cjk', '', own
  M.ready = true
  for _, w in ipairs(tabs.groups()) do M.spell(w) end
end
--- The word at the cursor when it is not in the dictionary: its text, row, first and last column.
local function wrong()
  local win = tabs.group()
  if not vim.wo[win].spell then return end
  return unpack(api.nvim_win_call(win, function()
    local p, buf = api.nvim_win_get_cursor(0), api.nvim_get_current_buf()
    local text = api.nvim_buf_get_lines(buf, p[1] - 1, p[1], false)[1] or ''
    local a = fn.match(text:sub(1, p[2]), '\\k*$')      -- from the beginning of the word, a cursor behind its last letter counts too
    api.nvim_win_set_cursor(0, { p[1], a })
    local word, q = fn.spellbadword()[1], nil
    q = api.nvim_win_get_cursor(0)
    api.nvim_win_set_cursor(0, p)
    if word ~= '' and q[1] == p[1] and q[2] <= p[2] and p[2] <= q[2] + #word then return { word, p[1] - 1, q[2], q[2] + #word } end
    return {}
  end))
end
--- What to do about it, as entries of a menu. Empty when the word is right.
function M.words(most)
  local word, row, a, b = wrong()
  if not word then return {} end
  local buf, out = tabs.buffer(), {}
  for _, other in ipairs(fn.spellsuggest(word, most)) do out[#out + 1] = { other, '', function() require('ary.edit').new_step(); api.nvim_buf_set_text(buf, row, a, row, b, { other }) end } end
  out[#out + 1] = { ('Add "%s" to the dictionary'):format(word), '', function() vim.cmd('silent spellgood ' .. word); vim.cmd 'redraw!' end }
  return out
end

function M.setup()
  api.nvim_set_decoration_provider(ns, {
    on_win = function(_, _, buf) if vim.b[buf].ary or vim.bo[buf].buftype ~= '' and not vim.b[buf].ary_name then return false end; step = math.max(1, api.nvim_buf_call(buf, fn.shiftwidth)) end,
    on_line = line,
  })
  api.nvim_create_autocmd('UIEnter', { once = true, callback = function() vim.defer_fn(begin, 60) end })
  api.nvim_create_autocmd({ 'BufWinEnter', 'FileType' }, { callback = function(e) vim.schedule(function() if api.nvim_buf_is_valid(e.buf) then for _, w in ipairs(fn.win_findbuf(e.buf)) do if tabs.is_group(w) then M.spell(w) end end end end) end })
end

return M
