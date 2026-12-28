-- What helps with code: colours by grammar, suggestions while typing, errors, hover, definitions, and what Git says about a line.
-- Language servers are used where they are installed. Where one is missing nothing is said until somebody asks for what only it can do.
local M = {}
local api, fn = vim.api, vim.fn
local ui, edit, tabs = require 'ary.ui', require 'ary.edit', require 'ary.tabs'

-- ---- colours by grammar

local tried = {}
local function colour(buf)
  if not api.nvim_buf_is_loaded(buf) or vim.bo[buf].buftype ~= '' and vim.bo[buf].buftype ~= 'acwrite' then return end
  local ft = vim.bo[buf].filetype
  local lang = ft == 'opencl' and 'c' or vim.treesitter.language.get_lang(ft)      -- register() would give C the comments of OpenCL
  if not lang or ft == '' or api.nvim_buf_get_offset(buf, api.nvim_buf_line_count(buf)) > 2e6 then return end
  if vim.treesitter.language.add(lang) then pcall(vim.treesitter.start, buf, lang)
  elseif not tried[lang] then
    tried[lang] = true
    require('ary.plugins').grammar(lang, function() for _, b in ipairs(api.nvim_list_bufs()) do if vim.treesitter.language.get_lang(vim.bo[b].filetype) == lang then colour(b) end end end)
  end
end

--- Spaces or tabs, and how many: as the file has them already.
local function measure(buf)
  local tab, steps, last = 0, {}, 0
  for _, l in ipairs(api.nvim_buf_get_lines(buf, 0, 600, false)) do
    if l:find '^\t' then tab = tab + 1
    elseif l:find '%S' then
      local n = #l:match '^ *'
      local d = math.abs(n - last); if d > 1 and d <= 8 then steps[d] = (steps[d] or 0) + 1 end
      last = n
    end
  end
  local best
  for _, d in ipairs { 2, 4, 8, 3 } do if steps[d] and (not best or steps[d] > steps[best] * 1.5) then best = d end end
  if vim.b[buf].editorconfig and next(vim.b[buf].editorconfig) then return end
  if tab > (best and steps[best] or 0) then vim.bo[buf].expandtab, vim.bo[buf].shiftwidth, vim.bo[buf].tabstop = false, 0, 4
  elseif best then vim.bo[buf].expandtab, vim.bo[buf].shiftwidth, vim.bo[buf].tabstop = true, best, best end
end

-- ---- language servers

local CODE = '/usr/lib/code/extensions/%s-language-features/server/dist/node/%sServerMain.js'      -- Code brings these three, and they run without it
local function of_code(name) local js = CODE:format(name, name); return fn.executable 'node' == 1 and vim.uv.fs_stat(js) and { 'node', js, '--stdio' } or nil end
-- An extension of Code may have brought one, too.
local function python_of_code() local file = fn.executable 'python3' == 1 and require('ary.plugins').of_code 'ms-python.python-*/python_files/run-jedi-language-server.py'; return file and { 'python3', '-B', file } or nil end
local function have(...) if fn.executable((...)) == 1 then return { ... } end end
local SERVERS = {      -- name, command, languages, what the top folder of a project has in it
  { 'clangd', function() return have('clangd', '--log=error') end, { 'c', 'cpp', 'objc' }, { 'compile_commands.json', '.clangd', '.git' } },
  { 'rust', function() return have 'rust-analyzer' end, { 'rust' }, { 'Cargo.toml', '.git' } },
  { 'python', function() return have('basedpyright-langserver', '--stdio') or have('pyright-langserver', '--stdio') or have 'pylsp' or python_of_code() end, { 'python' }, { 'pyproject.toml', 'setup.py', 'pyrightconfig.json', '.git' }, { python = { analysis = { autoSearchPaths = true, diagnosticMode = 'openFilesOnly' } }, basedpyright = { analysis = { typeCheckingMode = 'standard', diagnosticMode = 'openFilesOnly' } } } },
  { 'ruff', function() local file = not have 'ruff' and require('ary.plugins').of_code 'charliermarsh.ruff-*/bundled/libs/bin/ruff'; return file and { file, 'server' } or have('ruff', 'server') end, { 'python' }, { 'pyproject.toml', 'ruff.toml', '.git' } },
  { 'typescript', function() return have('typescript-language-server', '--stdio') end, { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' }, { 'tsconfig.json', 'jsconfig.json', 'package.json', '.git' } },
  { 'json', function() return have('vscode-json-language-server', '--stdio') or have('vscode-json-languageserver', '--stdio') or of_code 'json' end, { 'json', 'jsonc' }, { '.git' }, { json = { validate = { enable = true } } } },
  { 'css', function() return have('vscode-css-language-server', '--stdio') or have('vscode-css-languageserver', '--stdio') or of_code 'css' end, { 'css', 'scss', 'less' }, { '.git' }, { css = { validate = true }, scss = { validate = true }, less = { validate = true } } },
  { 'html', function() return have('vscode-html-language-server', '--stdio') or have('vscode-html-languageserver', '--stdio') or of_code 'html' end, { 'html' }, { '.git' } },
  { 'qml', function() return have 'qmlls6' or have 'qmlls' end, { 'qml' }, { '.qmlls.ini', '.git' } },
  { 'shell', function() return have('bash-language-server', 'start') end, { 'sh', 'bash' }, { '.git' } },
  { 'lua', function() return have 'lua-language-server' end, { 'lua' }, { '.luarc.json', '.git' } },
  { 'go', function() return have 'gopls' end, { 'go', 'gomod' }, { 'go.mod', '.git' } },
  { 'toml', function() return have('taplo', 'lsp', 'stdio') end, { 'toml' }, { '.git' } },
  { 'yaml', function() return have('yaml-language-server', '--stdio') end, { 'yaml' }, { '.git' } },
  { 'markdown', function() return have('marksman', 'server') end, { 'markdown' }, { '.marksman.toml', '.git' } },
}
local PACKAGES = { python = 'pyright and ruff', javascript = 'typescript-language-server', typescript = 'typescript-language-server', javascriptreact = 'typescript-language-server', typescriptreact = 'typescript-language-server', sh = 'bash-language-server', bash = 'bash-language-server', lua = 'lua-language-server', go = 'gopls', toml = 'taplo-cli', yaml = 'yaml-language-server', markdown = 'marksman', c = 'clang', cpp = 'clang', rust = 'rust-analyzer', json = 'vscode-json-languageserver', jsonc = 'vscode-json-languageserver', css = 'vscode-css-languageserver', html = 'vscode-html-languageserver', qml = 'qt6-declarative' }

--- Is there a server for that? If not, say which package has one.
local function asks(method, what)
  local buf = tabs.buffer()
  api.nvim_set_current_win(tabs.group())
  if #vim.lsp.get_clients { bufnr = buf, method = method } > 0 then return true end
  local language = require('ary.status').language(buf)
  if #vim.lsp.get_clients { bufnr = buf } > 0 then vim.notify(('The language server for %s cannot do this: %s.'):format(language, what))
  else local p = PACKAGES[vim.bo[buf].filetype]; vim.notify(('%s needs a language server for %s%s.'):format(what, language, p and '. The package ' .. p .. ' has one' or ', and none is known here')) end
end
local function list(title, whole)
  return function(found)
    local items = found.items
    if #items == 0 then vim.notify('Nothing found.') return end
    if #items == 1 and not whole then return tabs.open(items[1].filename, { row = items[1].lnum - 1, column = items[1].col - 1 }) end
    ui.pick { title = title, pick = function(i) tabs.open(i.filename, { row = i.lnum - 1, column = i.col - 1 }) end,
      items = function(q) return ui.fuzzy(items, q, function(i) return i.text .. ' ' .. i.filename end, function(i) return { { '  ' .. vim.trim(i.text):sub(1, 70) }, right = { { fn.fnamemodify(i.filename, ':t') .. ':' .. i.lnum, 'AryMuted' } } } end) end }
  end
end
function M.definition() if asks('textDocument/definition', 'Go to definition') then require('ary.edit').normal "m'"; vim.lsp.buf.definition { on_list = list 'Definitions' } end end
function M.references() if asks('textDocument/references', 'Find references') then require('ary.edit').normal "m'"; vim.lsp.buf.references(nil, { on_list = list('References', true) }) end end
function M.rename() if asks('textDocument/rename', 'Rename') then vim.lsp.buf.rename() end end
function M.fix()
  local words = require('ary.notes').words(8)
  if #words > 0 then return vim.ui.select(words, { prompt = 'Spelling', format_item = function(w) return w[1] end }, function(w) if w then w[3]() end end) end
  if asks('textDocument/codeAction', 'Quick fix') then vim.lsp.buf.code_action() end
end
--- The languages of prettier are formatted by it, when it is there: in the project, on the system, or from the extension of Code.
local PRETTY = {}; for name in ('javascript javascriptreact typescript typescriptreact json jsonc css scss less html vue markdown yaml graphql'):gmatch '%S+' do PRETTY[name] = true end
local function prettier(path)
  local near = vim.fs.find('node_modules/.bin/prettier', { upward = true, path = vim.fs.dirname(path) })[1]
  if near then return { near } end
  local file = fn.executable 'prettier' == 0 and fn.executable 'node' == 1 and require('ary.plugins').of_code 'esbenp.prettier-vscode-*/node_modules/prettier/bin/prettier.cjs'
  return file and { 'node', file } or have 'prettier'
end
function M.format()
  local buf, path = tabs.buffer(), tabs.path()
  local cmd = path and PRETTY[vim.bo[buf].filetype] and prettier(path)
  if not cmd and PRETTY[vim.bo[buf].filetype] and #vim.lsp.get_clients { bufnr = buf, method = 'textDocument/formatting' } == 0 then vim.notify('Nothing here formats ' .. require('ary.status').language(buf) .. '. The package prettier does.') return end
  if not cmd then return M.format_by_server() end
  local old = api.nvim_buf_get_lines(buf, 0, -1, false)
  local r = vim.system(vim.list_extend(cmd, { '--stdin-filepath', path, '--config-precedence', 'prefer-file', '--tab-width', tostring(fn.shiftwidth()), vim.bo[buf].expandtab and '--no-use-tabs' or '--use-tabs' }), { stdin = table.concat(old, '\n') .. '\n', text = true, timeout = 8000, cwd = vim.fs.dirname(path) }):wait()
  if r.code ~= 0 then vim.notify('Prettier says: ' .. vim.trim(r.stderr or ''):gsub('^%[error%] ', ''):gsub('\n.*', ''), vim.log.levels.WARN) return end
  local new = vim.split((r.stdout:gsub('\n$', '')), '\n')
  if vim.deep_equal(old, new) then return end
  edit.new_step()
  local at = api.nvim_win_get_cursor(tabs.group())
  api.nvim_buf_set_lines(buf, 0, -1, false, new)
  api.nvim_win_set_cursor(tabs.group(), { math.min(at[1], #new), at[2] })
end
function M.sort_imports() if asks('textDocument/codeAction', 'Sort the imports') then edit.new_step(); vim.lsp.buf.code_action { context = { only = { 'source.organizeImports' }, diagnostics = {} }, apply = true } end end
function M.format_by_server() if asks('textDocument/formatting', 'Format') then edit.new_step(); vim.lsp.buf.format { async = false, timeout_ms = 3000, filter = function(c) return not (c.name == 'python' and #vim.lsp.get_clients { bufnr = 0, name = 'ruff' } > 0) end } end end
function M.symbols()
  if not asks('textDocument/documentSymbol', 'The list of symbols') then return end
  vim.lsp.buf.document_symbol { on_list = function(found)
    ui.pick { title = 'Symbols in this file', pick = function(i) tabs.open(i.filename ~= '' and i.filename or tabs.path(), { row = i.lnum - 1, column = i.col - 1 }) end,
      items = function(q) return ui.fuzzy(found.items, q, function(i) return i.text end, function(i, at) local kind, name = i.text:match '^%[(.-)%] (.*)$'; return vim.list_extend({ { '  ' } }, vim.list_extend(ui.lit(name or i.text, at, nil, kind and #kind + 3 or 0), { { '  ' .. (kind or ''):lower(), 'AryMuted' } })) end) end }
  end }
end

-- ---- a comment for Doxygen

local NAMED = { identifier = true, field_identifier = true }
local function first(node, kinds) if kinds[node:type()] then return node end; for child in node:iter_children() do local n = first(child, kinds); if n then return n end end end
--- Above the function at the cursor, or the next one: what it does, its parameters and what it returns, with Tab from one to the other.
--- typed: the line of the cursor has the beginning of such a comment, which this one replaces.
function M.describe(typed)
  local win = tabs.group(); local buf = api.nvim_win_get_buf(win)
  api.nvim_set_current_win(win)
  local lang = ({ c = 'c', cpp = 'cpp' })[vim.bo[buf].filetype]
  if not lang then vim.notify 'This is for functions in C and C++.' return end
  if not vim.treesitter.language.add(lang) then vim.notify 'The grammar of C++ is not there yet. It comes with the colours of the first file.' return end
  local at = api.nvim_win_get_cursor(win)[1] - 1
  edit.new_step()
  if typed then api.nvim_buf_set_lines(buf, at, at + 1, false, {}) end
  while (api.nvim_buf_get_lines(buf, at, at + 1, false)[1] or 'x'):find '^%s*$' do at = at + 1 end
  local tree = vim.treesitter.get_parser(buf, lang):parse()[1]
  local text = api.nvim_buf_get_lines(buf, at, at + 1, false)[1] or ''
  local node, found = tree:root():named_descendant_for_range(at, #text:match '^%s*', at, #text:match '^%s*'), nil
  while node and node:type() == 'template_declaration' and not found do node = node:named_child(node:named_child_count() - 1); found = node end
  while node do
    if node:type():find '^function_definition' or node:type():find 'declaration$' and node:type() ~= 'parameter_declaration' and node:type() ~= 'template_declaration' then found = first(node, { function_declarator = true }) and node end
    if found then break end
    node = node:parent()
  end
  local call = found and first(found, { function_declarator = true })
  if not call then vim.notify 'There is no function at the cursor.' return end
  local lines, n = { '/**', ' * @brief ${1:What it does}' }, 1
  local function add(word) if n == 1 then lines[#lines + 1] = ' *' end; n = n + 1; lines[#lines + 1] = (' * %s ${%d}'):format(word, n) end
  for p in call:field 'parameters'[1]:iter_children() do
    local name = p:type():find 'parameter_declaration' and p:field 'declarator'[1]; name = name and first(name, NAMED)
    if name then add('@param ' .. vim.treesitter.get_node_text(name, buf)) end
  end
  local kind = found:field 'type'[1]
  if kind and (vim.treesitter.get_node_text(kind, buf) ~= 'void' or found:field 'declarator'[1]:type() ~= 'function_declarator') then add '@return' end
  lines[#lines + 1] = ' */'
  local top = found:parent() and found:parent():type() == 'template_declaration' and found:parent() or found
  local row = top:start()
  local indent = (api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''):match '^%s*'
  api.nvim_buf_set_lines(buf, row, row, false, { indent })
  api.nvim_win_set_cursor(win, { row + 1, #indent })
  edit.ready()
  vim.schedule(function() vim.snippet.expand(table.concat(lines, '\n')) end)
end

-- ---- errors

function M.problems()
  local all = vim.diagnostic.get()
  table.sort(all, function(a, b) return a.severity < b.severity or a.severity == b.severity and (a.bufnr < b.bufnr or a.bufnr == b.bufnr and a.lnum < b.lnum) end)
  if #all == 0 then vim.notify('No problems in the open files.') return end
  local sign, look = { '\u{ea87}', '\u{ea6c}', '\u{ea74}', '\u{ea74}' }, { 'AryBad', 'WarningMsg', 'DiagnosticInfo', 'AryMuted' }
  ui.pick { title = 'Problems', pick = function(d) tabs.open(api.nvim_buf_get_name(d.bufnr), { row = d.lnum, column = d.col }) end,
    items = function(q) return ui.fuzzy(all, q, function(d) return d.message end, function(d) return { { '  ' .. sign[d.severity] .. ' ', look[d.severity] }, { d.message:gsub('\n.*', '') }, right = { { tabs.name(d.bufnr) .. ':' .. d.lnum + 1, 'AryMuted' } } } end) end }
end
function M.next_problem(way)
  api.nvim_set_current_win(tabs.group())
  local d = vim.diagnostic.jump { count = way, float = false }
  if d then M.peek(d.lnum, d.col, 'cursor') end
end

-- ---- what is under the mouse

local box
function M.unpeek() if box then local w = box.win; box = nil; if api.nvim_win_is_valid(w) then api.nvim_win_close(w, true) end end end
--- Errors and the words of the language server about a place, beside the mouse or the cursor.
function M.peek(row, col, beside)
  local win = tabs.group(); local buf = api.nvim_win_get_buf(win)
  M.unpeek()
  local function show(words)
    local lines = {}
    for _, d in ipairs(vim.diagnostic.get(buf, { lnum = row })) do if col >= d.col and (d.end_lnum > row or col <= math.max(d.end_col, d.col + 1)) then vim.list_extend(lines, vim.split(d.message, '\n')) end end
    local bad = #lines
    if words and #words > 0 then if bad > 0 then lines[#lines + 1] = '---' end; vim.list_extend(lines, words) end
    if #lines == 0 then return end
    M.unpeek()
    local b, w = vim.lsp.util.open_floating_preview(lines, 'markdown', { relative = beside, focusable = true, focus = false, max_width = 80, max_height = 16, close_events = beside == 'cursor' and { 'CursorMovedI', 'InsertCharPre', 'BufLeave' } or { 'InsertCharPre', 'BufLeave' }, border = require('ary.colours').now.round and 'rounded' or 'single' })
    for i = 0, bad - 1 do pcall(api.nvim_buf_set_extmark, b, api.nvim_create_namespace 'ary.peek', i, 0, { line_hl_group = 'DiagnosticError' }) end
    vim.w[w].ary_peek = true
    box = { win = w, row = row, col = col }
  end
  local client = vim.lsp.get_clients({ bufnr = buf, method = 'textDocument/hover' })[1]
  if not client then return show() end
  local text = api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''
  client:request('textDocument/hover', { textDocument = { uri = vim.uri_from_bufnr(buf) }, position = { line = row, character = vim.str_utfindex(text, client.offset_encoding, math.min(col, #text), false) } }, function(_, r) show(r and r.contents and vim.lsp.util.convert_input_to_markdown_lines(r.contents)) end, buf)
end
local rest = vim.uv.new_timer()
local function mouse_moved()
  local m = fn.getmousepos()
  local s = ui.surfaces[m.winid]
  if s then if s.hover then s.hover(m) end; return end
  if box then
    if m.winid == box.win then return end
    if m.line - 1 ~= box.row or math.abs(m.column - 1 - box.col) > 3 then M.unpeek() end
  end
  rest:start(450, 0, vim.schedule_wrap(function()
    local n = fn.getmousepos()
    if n.screenrow ~= m.screenrow or n.screencol ~= m.screencol or box or not tabs.is_group(n.winid) or n.winid ~= tabs.group() or n.line == 0 or api.nvim_win_get_config(0).relative ~= '' then return end
    local text = api.nvim_buf_get_lines(api.nvim_win_get_buf(n.winid), n.line - 1, n.line, false)[1] or ''
    if n.column > #text or n.coladd > 0 or not text:sub(n.column, n.column):find '%S' then return end
    if fn.pumvisible() == 0 then M.peek(n.line - 1, n.column - 1, 'mouse') end
  end))
end

-- ---- Git

-- That of the plugin sends keys, which are typed into the text here.
local function next_change(way)
  local starts = vim.tbl_map(function(h) return math.max(1, h.added.start) end, require('gitsigns').get_hunks(0) or {})
  if #starts == 0 then vim.notify 'Nothing in this file has changed.' return end
  local row, to = api.nvim_win_get_cursor(0)[1], way > 0 and starts[1] or starts[#starts]
  for i = way > 0 and #starts or 1, way > 0 and 1 or #starts, -way do if (starts[i] - row) * way > 0 then to = starts[i] end end
  edit.normal "m'"
  api.nvim_win_set_cursor(0, { math.min(to, api.nvim_buf_line_count(0)), 0 })
  edit.normal 'zz'
end
function M.git(what)
  local ok, g = pcall(require, 'gitsigns')
  if not ok then return end
  api.nvim_set_current_win(tabs.group())
  if what == 'look' then g.preview_hunk() elseif what == 'back' then edit.new_step(); g.reset_hunk() elseif what == 'next' then next_change(1) elseif what == 'before' then next_change(-1) elseif what == 'who' then g.blame_line { full = false } end
end
--- A click beside the text: at the edge a breakpoint, at its other end the change of this line, or the line is selected.
function M.margin()
  local m = fn.getmousepos()
  vim.schedule(function()
    if not tabs.is_group(m.winid) or m.line == 0 then return end
    if m.wincol <= 2 then return require('ary.debug').toggle(api.nvim_win_get_buf(m.winid), m.line - 1) end
    api.nvim_set_current_win(m.winid); api.nvim_win_set_cursor(m.winid, { m.line, 0 })
    for _, s in ipairs(vim.b.ary == nil and require('gitsigns').get_hunks(0) or {}) do
      local from = s.added.start; local to = from + math.max(s.added.count, 1) - 1
      if m.line >= from and m.line <= to and m.wincol <= api.nvim_win_call(m.winid, function() return fn.getwininfo(m.winid)[1].textoff end) and m.wincol > fn.getwininfo(m.winid)[1].textoff - 3 then return M.git 'look' end
    end
    edit.select_line()
  end)
end
--- Errors in a shader, from glslangValidator. The end of the name says which kind it is.
--- A message too long for the end of its line stands whole below it, while the cursor rests there.
-- Not virtual_lines of Neovim: these wait for CursorHold, which does not come while typing, and here one is always typing.
local whole, wait, shown = api.nvim_create_namespace 'ary.whole', vim.uv.new_timer(), nil
local function wrapped(text, width)
  local lines, line = {}, ''
  for word in text:gmatch '%S+' do
    if line ~= '' and fn.strdisplaywidth(line .. ' ' .. word) > width then lines[#lines + 1] = line; line = '' end
    line = line == '' and word or line .. ' ' .. word
    while fn.strdisplaywidth(line) > width do local n = math.max(1, #fn.strcharpart(line, 0, width)); lines[#lines + 1] = line:sub(1, n); line = line:sub(n + 1) end
  end
  if line ~= '' then lines[#lines + 1] = line end
  return lines
end
local function hide_whole() if shown and api.nvim_buf_is_valid(shown.buf) then api.nvim_buf_clear_namespace(shown.buf, whole, 0, -1) end; shown = nil end
local function show_whole()
  hide_whole()
  local buf, row = api.nvim_get_current_buf(), api.nvim_win_get_cursor(0)[1] - 1
  if vim.b[buf].ary then return end
  local info, left = fn.getwininfo(api.nvim_get_current_win())[1], fn.winsaveview().leftcol
  local width = info.width - info.textoff
  local free = width - (fn.virtcol { row + 1, '$' } - 1 - left) - 3
  local indent = math.min(math.max(0, fn.indent(row + 1) - left), math.floor(width / 2))
  local below = {}
  local all = vim.diagnostic.get(buf, { lnum = row }); table.sort(all, function(a, b) return a.severity < b.severity end)
  for _, d in ipairs(all) do
    if fn.strdisplaywidth((d.message:gsub('\n.*', ''))) > free then
      local colour = 'Diagnostic' .. ({ 'Error', 'Warn', 'Info', 'Hint' })[d.severity]
      for part in d.message:gmatch '[^\n]+' do for _, l in ipairs(wrapped(part, width - indent - 1)) do below[#below + 1] = { { (' '):rep(indent) }, { l, colour } } end end
    end
  end
  if #below > 0 then api.nvim_buf_set_extmark(buf, whole, row, 0, { virt_lines = below }); shown = { buf = buf, row = row } end
end
local function rested()
  if shown and (shown.buf ~= api.nvim_get_current_buf() or shown.row ~= api.nvim_win_get_cursor(0)[1] - 1) then hide_whole() end
  wait:start(300, 0, vim.schedule_wrap(show_whole))
end

local STAGES = { vert = true, tesc = true, tese = true, geom = true, frag = true, comp = true, mesh = true, task = true, rgen = true, rint = true, rahit = true, rchit = true, rmiss = true, rcall = true }
local shaders = api.nvim_create_namespace 'ary.shader'
local function shader(buf)
  local stage = api.nvim_buf_get_name(buf):gsub('%.glsl$', ''):match '%.(%w+)$'
  if not STAGES[stage] or fn.executable 'glslangValidator' == 0 then return end
  vim.system({ 'glslangValidator', '--stdin', '-S', stage }, { stdin = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), '\n') .. '\n', text = true, timeout = 5000 }, vim.schedule_wrap(function(r)
    if not api.nvim_buf_is_valid(buf) then return end
    local out = {}
    for how, line, text in r.stdout:gmatch '(%u+): %d+:(%d+): ([^\n]+)' do
      local row = math.min(tonumber(line), api.nvim_buf_line_count(buf)) - 1
      local words = api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
      if not text:find 'compilation terminated' then out[#out + 1] = { lnum = row, col = #words:match '^%s*', end_col = #words, message = vim.trim(text), source = 'glslang', severity = how == 'ERROR' and 1 or 2 } end
    end
    vim.diagnostic.set(shaders, buf, out)
  end))
end
function M.setup()
  local group = api.nvim_create_augroup('ary.coding', {})
  local function on(events, call) api.nvim_create_autocmd(events, { group = group, callback = call }) end
  on('FileType', function(e)
    if vim.b[e.buf].ary then return end
    colour(e.buf)
  end)
  on('BufReadPost', function(e) measure(e.buf) end)

  for _, s in ipairs(SERVERS) do
    local cmd = s[2]()
    if cmd then vim.lsp.config(s[1], { cmd = cmd, filetypes = s[3], root_markers = s[4], settings = s[5], init_options = (s[1] == 'json' or s[1] == 'css' or s[1] == 'html') and { provideFormatter = true } or nil }); vim.lsp.enable(s[1]) end
  end
  vim.lsp.log.set_level 'off'
  vim.filetype.add { extension = { cl = 'opencl', mesh = 'glsl', task = 'glsl',
    -- the plan of an RPM package has a Name, any other .spec is a list of words
    spec = function(_, buf) for _, l in ipairs(api.nvim_buf_get_lines(buf, 0, 200, false)) do if l:find '^Name:' then return 'spec' end end; return 'jproperties' end } }
  on({ 'FileType', 'BufWritePost' }, function(e) if vim.bo[e.buf].filetype == 'glsl' then shader(e.buf) end end)
  vim.diagnostic.config { virtual_text = { spacing = 3, prefix = '', format = function(d) return (d.message:gsub('\n.*', '')) end }, signs = false, underline = true, update_in_insert = true, severity_sort = true }

  on({ 'CursorMoved', 'CursorMovedI', 'BufEnter', 'DiagnosticChanged', 'WinResized' }, rested)

  -- Suggestions: from the language server first, then words of the open files.
  vim.o.autocompletedelay = 60
  local kinds = { Text = '\u{ea93}', Method = '\u{ea8c}', Function = '\u{ea8c}', Constructor = '\u{ea8c}', Field = '\u{eb5f}', Variable = '\u{ea88}', Class = '\u{eb5b}', Interface = '\u{eb61}', Module = '\u{ea8b}', Property = '\u{eb65}', Keyword = '\u{eb62}', Snippet = '\u{eb66}', Constant = '\u{eb5d}', Struct = '\u{ea91}', Enum = '\u{ea95}', EnumMember = '\u{eb5e}', Value = '\u{ea95}', File = '\u{ea7b}' }
  on('BufWinEnter', function(e)
    local file = vim.b[e.buf].ary == nil and vim.bo[e.buf].buftype == ''
    vim.bo[e.buf].autocomplete = false      -- edit.lua switches it on with the first letter
    if file and vim.bo[e.buf].omnifunc ~= 'v:lua.vim.lsp.omnifunc' then vim.bo[e.buf].complete = '.^8,b^5' end
  end)
  on('LspAttach', function(e)
    local client = vim.lsp.get_client_by_id(e.data.client_id)
    client.server_capabilities.semanticTokensProvider = nil      -- the colours are those of the grammar, in every language
    if client:supports_method 'textDocument/completion' then
      vim.bo[e.buf].omnifunc, vim.bo[e.buf].complete = 'v:lua.vim.lsp.omnifunc', 'o,.^3'
      vim.lsp.completion.enable(true, client.id, e.buf, { convert = function(item) local kind = vim.lsp.protocol.CompletionItemKind[item.kind] or 'Text'; return { abbr = vim.trim(item.label):sub(1, 44), kind = kinds[kind] or ' ', menu = '' } end })
    end
  end)
  on('InsertCharPre', function(e)
    local ch, buf = vim.v.char, e.buf
    M.unpeek()
    vim.schedule(function()
      for _, c in ipairs(vim.lsp.get_clients { bufnr = buf, method = 'textDocument/signatureHelp' }) do
        if vim.list_contains(c.server_capabilities.signatureHelpProvider.triggerCharacters or {}, ch) then vim.lsp.buf.signature_help { focusable = false, silent = true, max_height = 6, max_width = 80, anchor_bias = 'above' } return end
      end
    end)
  end)
  -- The other places with the word under the cursor.
  on({ 'CursorHold', 'CursorHoldI' }, function(e) if #vim.lsp.get_clients { bufnr = e.buf, method = 'textDocument/documentHighlight' } > 0 then vim.lsp.buf.clear_references(); vim.lsp.buf.document_highlight() end end)

  local ok, g = pcall(require, 'gitsigns')
  if ok then
    local sign = { text = '\u{258e}' }
    g.setup { signs = { add = sign, change = sign, changedelete = sign, topdelete = { text = '\u{2594}' }, delete = { text = '\u{2581}' }, untracked = sign }, signs_staged_enable = false, attach_to_untracked = false, preview_config = { border = 'single', focusable = false }, sign_priority = 6 }
  end
  vim.keymap.set({ 'i', 'n', 's' }, '<MouseMove>', mouse_moved)
end

return M
