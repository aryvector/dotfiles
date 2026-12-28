-- Run what is open: the program of a CMake project, or a single file in C, C++ or Python.
-- A project is a folder with a CMakeLists.txt. It is built in its folder `build`, where the CMake extension of Code builds it too.
local M = {}
local fn = vim.fn
local tabs, side, folders = require 'ary.tabs', require 'ary.side', require 'ary.folders'

local function first(...) for i = 1, select('#', ...) do local name = select(i, ...); if name and fn.executable(name) == 1 then return name end end end
--- The Python of the project, or that of the system.
function M.python()
  local root = fn.getcwd()
  return first(vim.env.VIRTUAL_ENV and vim.env.VIRTUAL_ENV .. '/bin/python', root .. '/.venv/bin/python', root .. '/venv/bin/python', 'python3', 'python')
end
local project      -- is the open folder one of CMake? Asked again when a file was written or the folder is another one
function M.project() if project == nil then project = vim.uv.fs_stat(fn.getcwd() .. '/CMakeLists.txt') ~= nil end; return project end
vim.api.nvim_create_autocmd({ 'DirChanged', 'BufWritePost', 'FocusGained' }, { callback = function() project = nil end })
function M.can(buf) return M.project() or ({ c = true, cpp = true, python = true })[vim.bo[buf].filetype] or false end
function M.menu()
  local out = { { 'Run', 'Ctrl+F5', M.run }, { 'Debug', 'F5', function() require('ary.debug').go() end } }
  if M.project() then vim.list_extend(out, { '-', { 'Choose the program...', '', function() M.choose() end }, { 'Build', 'F7', M.build }, { 'Configure', '', function() M.configure() end } }) end
  return out
end

-- A build shows what it calls. The words are given as they are, so a space in a name does no harm.
local function build(cmd, cwd, done)
  side.start('build', vim.list_extend({ 'sh', '-c', [[printf '%s ' "$@"; printf '\n'; exec "$@"]], 'sh' }, cmd), { cwd = cwd, ended = function(code)
    if code == 0 then done() else vim.notify('The build has failed. What it says stands below.', vim.log.levels.WARN) end
  end })
end

-- ---- CMake

local function place() return fn.getcwd() .. '/build' end
local function read(path) local f = io.open(path); local text = f and f:read 'a'; if f then f:close() end; local ok, r = pcall(vim.json.decode, text or ''); return ok and r or nil end
--- The programs of the project as CMake itself lists them: { name, path }. Nil when it was not configured with our question in it.
local function programs()
  local reply = place() .. '/.cmake/api/v1/reply/'
  local all = fn.glob(reply .. 'index-*.json', true, true)
  local index = all[1] and read(all[#all])
  local model = vim.tbl_get(index or {}, 'reply', 'client-aryshell', 'codemodel-v2', 'jsonFile')
  model = model and read(reply .. model)
  if not model then return end
  local out = {}
  for _, t in ipairs(model.configurations[1].targets) do
    local target = read(reply .. t.jsonFile)
    if target and target.type == 'EXECUTABLE' and target.artifacts then out[#out + 1] = { name = target.name, path = vim.fs.normalize(vim.fs.joinpath(target.artifacts[1].path:sub(1, 1) == '/' and '' or place(), target.artifacts[1].path)) } end
  end
  return out
end
function M.configure(done)
  if not M.project() then vim.notify 'There is no CMakeLists.txt in the open folder.' return end
  if fn.executable 'cmake' == 0 then vim.notify('CMake is not installed. The package is called cmake.', vim.log.levels.WARN) return end
  local ask = place() .. '/.cmake/api/v1/query/client-aryshell'
  fn.mkdir(ask, 'p'); fn.writefile({}, ask .. '/codemodel-v2')
  local cmd = { 'cmake', '-S', fn.getcwd(), '-B', place(), '-DCMAKE_EXPORT_COMPILE_COMMANDS=ON' }      -- for clangd
  -- What was chosen for this folder before, in Code or by hand, stays.
  if not vim.uv.fs_stat(place() .. '/CMakeCache.txt') then
    cmd[#cmd + 1] = '-DCMAKE_BUILD_TYPE=Debug'
    if fn.executable 'ninja' == 1 and not vim.env.CMAKE_GENERATOR then vim.list_extend(cmd, { '-G', 'Ninja' }) end
  end
  tabs.save_all(function(ok) if ok then build(cmd, fn.getcwd(), done or function() end) end end)
end
local function ready(done)      -- configured, and not older than the project
  local at, list = vim.uv.fs_stat(place() .. '/CMakeCache.txt'), vim.uv.fs_stat(fn.getcwd() .. '/CMakeLists.txt')
  if at and programs() and at.mtime.sec >= list.mtime.sec then done() else M.configure(done) end
end
function M.build()
  if not M.project() then return M.program(function() end) end
  tabs.save_all(function(ok) if ok then ready(function() build({ 'cmake', '--build', place(), '--parallel' }, fn.getcwd(), function() end) end) end end)
end
function M.choose(done)
  if not M.project() then vim.notify 'There is no CMakeLists.txt in the open folder.' return end
  ready(function()
    local all = programs() or {}
    if #all == 0 then vim.notify 'This project builds no program that could run.' return end
    local function take(p) if p then folders.memory.target = p.name; folders.keep(true); vim.cmd.redrawstatus(); if done then done(p) end end end
    if #all == 1 then return take(all[1]) end
    vim.ui.select(all, { prompt = 'The program to run', format_item = function(p) return p.name end }, take)
  end)
end
local function of_project(done)
  tabs.save_all(function(ok) if ok then ready(function()
    local function go(p) build({ 'cmake', '--build', place(), '--parallel', '--target', p.name }, fn.getcwd(), function() done({ p.path }, vim.fs.dirname(p.path)) end) end
    for _, p in ipairs(programs() or {}) do if p.name == folders.memory.target then return go(p) end end
    M.choose(go)
  end) end end)
end

--- Save, build when it is needed, and then call done(the program and its words, its folder).
function M.program(done)
  local buf, ft = tabs.buffer(), vim.bo[tabs.buffer()].filetype
  if M.project() and ft ~= 'python' then return of_project(done) end
  if not M.can(buf) then vim.notify 'Only files in C, C++ and Python can be run from here.' return end
  tabs.save(buf, function(ok)
    if not ok then return end
    local path = tabs.path(buf)
    local dir = vim.fs.dirname(path)
    if ft == 'python' then
      local python = M.python()
      if not python then vim.notify('Python is not installed.', vim.log.levels.WARN) return end
      return done({ python, path }, dir)
    end
    local cc = ft == 'c' and first(vim.env.CC, 'cc', 'gcc', 'clang') or ft == 'cpp' and first(vim.env.CXX, 'c++', 'g++', 'clang++')
    if not cc then vim.notify('There is no compiler for it. The package gcc has one.', vim.log.levels.WARN) return end
    local out = ('%s/run/%s-%s'):format(fn.stdpath 'cache', fn.sha256(path):sub(1, 8), fn.fnamemodify(path, ':t:r'))
    fn.mkdir(vim.fs.dirname(out), 'p')
    build({ cc, '-g', '-Wall', path, '-o', out, '-lm' }, dir, function() done({ out }, dir) end)
  end)
end

--- What Ctrl+Shift+B starts in Code: the build task in the nearest .vscode/tasks.json above the open file.
-- shortcut: only a task with a command of its own, none that starts others first (dependsOn) or asks (${input:...}); more when a project needs it
function M.task()
  tabs.save_all(function(ok)
    if not ok then return end
    local file = tabs.path()
    local root = vim.fs.root(file or fn.getcwd(), function(name, dir) return name == '.vscode' and vim.uv.fs_stat(dir .. '/.vscode/tasks.json') ~= nil end)
    if not root then return M.build() end
    local f = io.open(root .. '/.vscode/tasks.json')
    local text = f and f:read 'a' or ''; if f then f:close() end
    local function decode(s) return pcall(vim.json.decode, s, { luanil = { object = true }, skip_comments = true }) end
    local good, all = decode(text)
    if not good then good, all = decode((text:gsub(',(%s*[%]}])', '%1'))) end      -- Code allows a comma after the last one
    if not good or type(all) ~= 'table' then vim.notify('tasks.json cannot be read: ' .. tostring(all), vim.log.levels.WARN) return end
    local some, main = {}, nil
    for _, t in ipairs(all.tasks or {}) do
      local kind = type(t.group) == 'table' and t.group or { kind = t.group }
      if kind.kind == 'build' then some[#some + 1] = t; if kind.isDefault then main = t end end
    end
    if #some == 0 then vim.notify 'tasks.json has no build task.' return end
    local function go(t)
      if not t then return end
      t = vim.tbl_extend('force', t, t.linux or {})
      local words = { workspaceFolder = root, cwd = root, file = file, fileDirname = file and vim.fs.dirname(file), fileBasename = file and vim.fs.basename(file),
        fileBasenameNoExtension = file and fn.fnamemodify(file, ':t:r'), relativeFile = file and vim.fs.relpath(root, file) }
      local missing
      local function fill(s) return (tostring(s):gsub('%${(.-)}', function(w) if not words[w] then missing = w end; return words[w] end)) end
      local how = t.options or {}
      local command, args, dir = t.command and fill(t.command), vim.tbl_map(function(a) return fill(type(a) == 'table' and a.value or a) end, t.args or {}), fill(how.cwd or root)
      local env = {}; for k, v in pairs(how.env or {}) do env[#env + 1] = k .. '=' .. fill(v) end
      if not command or t.dependsOn then vim.notify(('The task "%s" cannot be started from here.'):format(t.label or '')) return end
      if missing then vim.notify(('The task "%s" needs ${%s}, which there is not here.'):format(t.label or '', missing)) return end
      -- With words of its own a command is a program. Without, it is a line for the shell.
      local cmd = (t.type == 'process' or #args > 0) and vim.list_extend({ command }, args) or { 'sh', '-c', command }
      build(#env > 0 and vim.list_extend(vim.list_extend({ 'env' }, env), cmd) or cmd, dir, function() end)
    end
    if main or #some == 1 then go(main or some[1]) else vim.ui.select(some, { prompt = 'The build task', format_item = function(t) return t.label or t.command end }, go) end
  end)
end
function M.run() M.program(function(cmd, dir) side.start('run', cmd, { cwd = dir, focus = true }) end) end

return M
