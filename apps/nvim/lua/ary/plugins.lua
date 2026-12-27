-- The plugins, and the grammars behind the colours of a language, each at the commit that stands here.
-- A plugin is fetched when the editor starts for the first time, a grammar when a file of its language is opened.
local M = {}

M.list = {
  -- the list of files, GPL-3.0
  { src = 'https://github.com/nvim-tree/nvim-tree.lua', version = 'db38ab66edea53ca56d85e462b661d889973d607' },
  -- what has changed since the last commit, in the margin, MIT
  { src = 'https://github.com/lewis6991/gitsigns.nvim', version = 'af9d944f1975414b5642cc189fb80af65f04d547' },
  -- only its queries: which part of a grammar gets which colour, Apache-2.0
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = '8ba77e79d8d734ac2184bfee0aaff397d3eb7f49' },
  -- talks to the debuggers, GPL-3.0; loaded by the first F5
  { src = 'https://github.com/mfussenegger/nvim-dap', version = '844fb68fb8716fb85e68e133668f4f195ac7aa5f', data = 'later' },
  -- tells Claude Code what is open and shows what it proposes, MIT; loaded by the first Ctrl+Esc
  { src = 'https://github.com/coder/claudecode.nvim', version = 'd9ab81b9e21e15f26c6f31bb6b9dae37757a0efe', data = 'later' },
}

-- shortcut: plugins that are there stay at their commit when one above changes; vim.pack.update() is for that day
function M.there(name) return vim.uv.fs_stat(vim.fn.stdpath 'data' .. '/site/pack/core/opt/' .. name) ~= nil end
--- One of those that are loaded when they are used. False, and a word about it, when it could not be fetched yet.
function M.need(name)
  if not M.there(name) then vim.notify(name .. ' could not be fetched yet. The next start with a network tries again.', vim.log.levels.WARN); return false end
  vim.cmd.packadd(name)
  return true
end
--- A file that an extension of Code has brought, the newest one.
function M.of_code(pattern)
  local all = {}
  for _, dir in ipairs { '/.vscode-oss/extensions/', '/.vscode/extensions/' } do vim.list_extend(all, vim.fn.glob(vim.env.HOME .. dir .. pattern, true, true)) end
  table.sort(all, function(a, b) return vim.version.lt(a:match '%-(%d+%.%d+%.%d+)' or '0', b:match '%-(%d+%.%d+%.%d+)' or '0') end)
  return all[#all]
end
function M.load()
  -- Not in this folder: Neovim empties the file when it gets no network.
  vim.o.packlockfile = vim.fn.stdpath 'state' .. '/plugins.json'
  local new = #vim.tbl_filter(function(p) return not M.there(vim.fs.basename(p.src)) end, M.list)
  if new > 0 then io.stderr:write(('Getting %d plugin%s from GitHub, this once...\r\n'):format(new, new == 1 and '' or 's')) end
  -- Without a network it starts all the same with those that are there, and it tries again the next time.
  local ok, why = pcall(vim.pack.add, M.list, { confirm = false, load = function(p) if p.spec.data == 'later' then return end; vim.opt.runtimepath:append(p.path); vim.opt.runtimepath:append(p.path .. '/runtime') end })
  -- Which grammar belongs to which type of file, and the words its queries use.
  for _, name in ipairs { 'filetypes', 'query_predicates' } do local file = vim.api.nvim_get_runtime_file('plugin/' .. name .. '.lua', false)[1]; if file then dofile(file) end end
  if not ok then vim.schedule(function() vim.notify('Not every plugin could be fetched, so something is missing: ' .. table.concat(vim.tbl_map(function(p) return vim.fs.basename(p.src) end, vim.tbl_filter(function(p) return not M.there(vim.fs.basename(p.src)) end, M.list)), ', ') .. '. The next start tries again.\n' .. vim.split(tostring(why), '\n')[1], vim.log.levels.WARN) end) end
end

local G, K = 'https://github.com/tree-sitter/tree-sitter-', 'https://github.com/tree-sitter-grammars/tree-sitter-'
-- language: address, commit, folder in it. Licence MIT where no other is named. C, Lua, Markdown and Vim come with Neovim.
M.grammars = {
  bash = { G .. 'bash', 'a06c2e4415e9bc0346c6b86d401879ffb44058f7' },
  c_sharp = { G .. 'c-sharp', '5d0a9d993d8b6d0c531979d3d27158c17a033679' },
  cmake = { 'https://github.com/uyha/tree-sitter-cmake', 'a3ec2b2144daf7132e7ee824d8cab9610523d10f' },
  cpp = { G .. 'cpp', '70095df84e82f9d022ed884aaf6d002dca0cc11d' },
  css = { G .. 'css', 'dda5cfc5722c429eaba1c910ca32c2c0c5bb1a3f' },
  diff = { K .. 'diff', 'ada384ac7bfc1307f32de474620120add29998fb' },
  dockerfile = { 'https://github.com/camdencheek/tree-sitter-dockerfile', '971acdd908568b4531b0ba28a445bf0bb720aba5' },
  fish = { 'https://github.com/ram02z/tree-sitter-fish', 'b7f1d682941e0c62dfcd6bf9ef481638351bab16' },      -- Unlicense
  glsl = { K .. 'glsl', '24a6c8ef698e4480fecf8340d771fbcb5de8fbb4' },
  go = { 'https://github.com/stefanvanburen/tree-sitter-go', 'cdcf601f23c1101bd614b7cd2077ca4801a4ff65' },
  html = { G .. 'html', '73a3947324f6efddf9e17c0ea58d454843590cc0' },
  hyprlang = { K .. 'hyprlang', 'cecd6b748107d9da1f7b4ca03ef95f1f71d93b8f' },
  ini = { 'https://github.com/justinmk/tree-sitter-ini', 'e4018b5176132b4f3c5d6e61cea383f42288d0f5' },      -- Apache-2.0
  java = { G .. 'java', 'e10607b45ff745f5f876bfa3e94fbcc6b44bdc11' },
  javascript = { G .. 'javascript', '58404d8cf191d69f2674a8fd507bd5776f46cb11' },
  json = { G .. 'json', '254c42a6476413b776221e03982ac8ae159eeb72' },
  kotlin = { 'https://github.com/fwcd/tree-sitter-kotlin', 'd6af96d2e23ef0a8ff5ab512864378cf08fba311' },
  make = { K .. 'make', '70613f3d812cbabbd7f38d104d60a409c4008b43' },
  php = { G .. 'php', '5c10d02ee7baab9c3dc3b269707bf8376b332b12', 'php' },
  python = { G .. 'python', '293fdc02038ee2bf0e2e206711b69c90ac0d413f' },
  qmljs = { 'https://github.com/yuja/tree-sitter-qmljs', 'de96ed62abded51fcdfcbeaaa120e0dd0d20c697' },
  ruby = { G .. 'ruby', 'ad907a69da0c8a4f7a943a7fe012712208da6dee' },
  rust = { G .. 'rust', '77a3747266f4d621d0757825e6b11edcbf991ca5' },
  scss = { 'https://github.com/simeonoff/tree-sitter-scss', 'db0072fc9af1a2b488b646b4e6360e96541f495d' },
  toml = { K .. 'toml', '64b56832c2cffe41758f28e05c756a3a98d16f41' },
  tsx = { G .. 'typescript', '75b3874edb2dc714fb1fd77a32013d0f8699989f', 'tsx' },
  typescript = { G .. 'typescript', '75b3874edb2dc714fb1fd77a32013d0f8699989f', 'typescript' },
  xml = { K .. 'xml', '5000ae8f22d11fbe93939b05c1e37cf21117162d', 'xml' },
  yaml = { K .. 'yaml', 'a1c4812a73ec5e089de8e441fdea3a921e8d5079' },
  zig = { K .. 'zig', '6479aa13f32f701c383083d8b28360ebd682fb7d' },
}
local INSIDE = { html = { 'css', 'javascript' } }      -- languages in another one

--- Fetch and compile the grammar of a language, beside everything else. Without a compiler or a network the older rules of
--- Neovim colour the file, and nothing is said.
function M.grammar(lang, done)
  local g = M.grammars[lang]
  if not g or vim.fn.executable 'cc' == 0 or vim.fn.executable 'git' == 0 then return end
  for _, other in ipairs(INSIDE[lang] or {}) do if not vim.treesitter.language.add(other) then M.grammar(other, done) end end
  local src, out = vim.fn.stdpath 'cache' .. '/grammars/' .. lang .. '-' .. vim.uv.os_getpid(), vim.fn.stdpath 'data' .. '/site/parser'
  vim.fn.mkdir(src, 'p'); vim.fn.mkdir(out, 'p')
  local status = require 'ary.status'
  status.say('Getting the colours for ' .. lang .. '...')
  local script = [[
    set -e
    cd "$1"; git init -q; git -c protocol.version=2 fetch -q --depth 1 "$2" "$3"; git checkout -q FETCH_HEAD
    [ "$(git rev-parse HEAD)" = "$3" ]
    cd "./$4"; more=; [ ! -f src/scanner.c ] || more=src/scanner.c
    nice cc -O2 -fPIC -shared -I src -o "$5.new$$" src/parser.c $more; mv "$5.new$$" "$5"
  ]]
  vim.system({ 'sh', '-c', script, 'sh', src, g[1], g[2], g[3] or '.', out .. '/' .. lang .. '.so' }, { env = { GIT_TERMINAL_PROMPT = '0' }, timeout = 120000 }, vim.schedule_wrap(function(r)
    vim.fn.delete(src, 'rf')
    status.say(nil)
    if r.code == 0 then done() end
  end))
end

return M
