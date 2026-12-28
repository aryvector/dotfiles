-- What Hyprland itself draws for the theme that is on (borders, gaps, shadow), and the keys of the theme switcher.
-- shell/core/Themes.qml loads this config again when such a theme comes, goes or turns light or dark.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local theme = file and file:read("a"):match('"theme"%s*:%s*"([a-z][a-z0-9-]*)"') or "menu"
if file then file:close() end

local path = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/../shell/themes/" .. theme .. "/hypr.lua"
local own = io.open(path)
if own then
  own:close()
  local good, problem = pcall(dofile, path)
  if not good then hl.notification.create({ text = theme .. "/hypr.lua: " .. problem, timeout = 8000, font_size = 11 }) end
end

-- code:49 is the key left of 1.
hl.bind("SUPER + code:49", hl.dsp.event("aryshell theme"), { description = "theme switcher" })
hl.bind("SUPER + SHIFT + code:49", hl.dsp.event("aryshell theme next"), { description = "next theme" })
hl.bind("SUPER + CTRL + code:49", hl.dsp.event("aryshell theme random"), { description = "any other theme" })

-- For a cursor that answers a click (shell/themes/samurai/Slash.qml): where a button came up, if it did not drag anything. Not in a game.
local down
hl.bind("mouse:272", function() down = hl.get_cursor_pos() end, { ignore_mods = true, non_consuming = true })
hl.bind("mouse:272", function()
  local at, front = hl.get_cursor_pos(), hl.get_active_window()
  if down and at and math.abs(at.x - down.x) + math.abs(at.y - down.y) < 8 and not (front and front.fullscreen == 2) then
    hl.dispatch(hl.dsp.event(("aryshell click %d %d"):format(math.floor(at.x), math.floor(at.y))))
  end
  down = nil
end, { ignore_mods = true, non_consuming = true, release = true })

local go = require("aryshell.go")
local function focus(window)
  local still = hl.get_config("cursor.no_warps")
  hl.config({ cursor = { no_warps = true } })
  hl.dispatch(hl.dsp.focus({ window = "address:" .. window.address }))
  hl.config({ cursor = { no_warps = still } })
end

-- When one of these screens goes, Hyprland gives the keys to the window under the pointer. They belong to the one that had them.
local ours = { ["aryshell-switcher"] = true, ["aryshell-change"] = true, ["aryshell-desktop"] = true, ["aryshell-edge"] = true, ["aryshell-command"] = true }
-- Several can go at once: then the first to go still knows which one that was.
local had
hl.on("layer.closed", function(layer)
  if go.waits() then had = nil return end      -- the owner has just chosen a window: hypr/go.lua gives it the keys
  had = had or ours[layer.namespace] and hl.get_active_window()
  if not had then return end
  hl.timer(function()
    local before, now = had, hl.get_active_window()
    had = nil
    if not before then return end
    if not before.mapped or now and now.address == before.address then return end
    focus(before)
  end, { timeout = 1, type = "oneshot" })
end)

-- On an empty desktop our own screen has the keys, and Hyprland gives a new window none then. It would only get them if it
-- happened to open under the pointer.
hl.on("window.open", function(window)
  local space = hl.get_active_workspace()
  if hl.get_active_window() or not space or not window.workspace or window.workspace.name ~= space.name then return end
  for _, open in ipairs({ "panel", "dashboard", "popout" }) do
    if #hl.get_layers({ namespace = "aryshell-" .. open }) > 0 then return end
  end
  focus(window)
end)
