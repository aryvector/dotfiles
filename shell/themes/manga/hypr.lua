-- Windows are ink panels: a heavy edge, gutters between them, and room above each for the strip that Frames.qml
-- draws there. Floating ones have the edge in the spot colour and lie on a flat block of ink.
local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"') ~= nil
if file then file:close() end

local ink, rest = light and "rgb(1a1a1a)" or "rgb(e8e6df)", light and "rgb(8a877e)" or "rgb(6d6b66)"
hl.config({
  general = {
    border_size = 4,
    -- 44 above a window are its strip, and 4 are air.
    gaps_in = { top = 43, right = 5, bottom = 5, left = 5 },
    gaps_out = { top = 48, right = 10, bottom = 10, left = 10 },
    col = { active_border = ink, inactive_border = rest },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1,
    inactive_opacity = 1,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 16, 16 }, color = ink, color_inactive = ink },
  },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 5, border_color = "rgb(c6ff00) " .. rest })
dofile(config .. "strip.lua").dress("manga", {
  bar = "rgb(e8e6df)", ink = "rgb(0e0e0e)", rest = "rgb(9c9a93)", off = "rgb(33322f)", font = "Yusei Magic",
  words = function(name, title) return name .. (title ~= "" and " · " .. title or "") end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(4)

-- Hyprland does not say when a window changes its size, so look after everything that can do it, and tell the shell only
-- when something has changed. Letting go of Super comes after a resize with the mouse.
local last, waiting
local function compare()
  waiting = false
  local all = {}
  for _, w in ipairs(hl.get_windows()) do all[#all + 1] = table.concat({ w.address, w.at.x, w.at.y, w.size.x, w.size.y, tostring(w.floating), w.fullscreen or 0 }, " ") end
  local now = table.concat(all, ";")
  if now ~= last then last = now; hl.dispatch(hl.dsp.event("aryshell panels")) end
end
-- A moment later: a window that closes is still in its place when the event comes.
local function look()
  if waiting then return end
  waiting = true
  hl.timer(compare, { timeout = 60, type = "oneshot" })
end
for _, event in ipairs({ "window.open", "window.close", "window.active", "window.fullscreen", "window.update_state", "window.update_rules", "window.move_to_workspace", "workspace.active", "layer.opened", "layer.closed", "config.reloaded" }) do
  hl.on(event, look)
end
hl.on("input.keyboard.key", function(_, _, down) if down == 0 then look() end end)
