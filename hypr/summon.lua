-- Super+letter goes to one app: starts it, jumps to it, or, when it is already in front, back to the window before.
local function installed(command)
  for folder in os.getenv("PATH"):gmatch("[^:]+") do
    local file = io.open(folder .. "/" .. command)
    if file then file:close() return true end
  end
end

local function last_used(windows, except)
  local best
  for _, w in ipairs(windows) do
    if w.address ~= except and (not best or w.focus_history_id < best.focus_history_id) then best = w end
  end
  return best
end

local go = require("aryshell.go")
local launch = installed("uwsm") and "uwsm app -- " or ""
local note

local function summon(class, command, start)
  local name = command:match("%S+")
  local active, windows, app = hl.get_active_window(), hl.get_windows({ mapped = true }), {}
  -- In small letters: Electron apps do not agree on the capitals of their class.
  for _, w in ipairs(windows) do if w.class:lower() == class then app[#app + 1] = w end end

  if #app > 0 then
    local in_front = active and active.class:lower() == class
    local target = in_front and last_used(windows, active.address) or not in_front and last_used(app)
    if target then go.to(target.address) end
  elseif installed(name) then
    -- Code has a start script of ours while the programs follow the theme.
    local ours = (os.getenv("XDG_DATA_HOME") or os.getenv("HOME") .. "/.local/share") .. "/aryshell/" .. name .. ".sh"
    local file = io.open(ours)
    if file then file:close() end
    hl.exec_cmd(launch .. (start or file and ours or command))
  elseif not (note and note:is_alive()) then
    note = hl.notification.create({ text = name .. " is not installed", timeout = 3000, font_size = 11 })
  end
end

-- A third word: what starts it, when that is not the program itself. env, for uwsm takes the .. out of a path before it follows a link.
for key, app in pairs({
  B = { "brave-browser", "brave" },
  T = { "kitty", "kitty" },
  E = { "org.kde.dolphin", "dolphin" },
  C = { "code-oss", "code" },
  N = { "aryshell-code", "nvim", "env '" .. (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/../bin/aryshell' edit" },
  G = { "steam", "steam" },
  H = { "heroic", "heroic" },
  R = { "blender", "blender" },
  O = { "com.obsproject.studio", "obs" },
  M = { "mpv", "mpv --player-operation-mode=pseudo-gui" },
  K = { "bitwarden", "bitwarden-desktop" },
  I = { "com.anthropic.claude", "claude-desktop" },
}) do
  hl.unbind("SUPER + " .. key)
  hl.bind("SUPER + " .. key, function() summon(app[1], app[2], app[3]) end, { description = "go to " .. app[2]:match("%S+") })
end
hl.unbind("SUPER + W") -- the browser is on B

return summon
