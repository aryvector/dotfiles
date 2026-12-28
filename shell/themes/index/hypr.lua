-- The windows of the page: a hairline, ten units between them, and over each tiled one the strip that Frames.qml draws in the
-- gutter. A floating one has a heavy line and a mat of the page around it instead of a shadow.
local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"') ~= nil
if file then file:close() end

local ink, line, page, strip, muted = "rgb(e8e6df)", "rgb(2a2a2a)", "rgb(0e0e0e)", "rgb(1a1a1a)", "rgb(a19f98)"
if light then ink, line, page, strip, muted = "rgb(1a1a1a)", "rgb(1a1a1a)", "rgb(f6f4ee)", "rgb(ece9df)", "rgb(595957)" end
hl.config({
  general = {
    border_size = 1,
    -- 42 above a window are its strip, the rest is air.
    gaps_in = { top = 43, right = 3, bottom = 3, left = 3 },
    gaps_out = { top = 48, right = 6, bottom = 6, left = 6 },
    col = { active_border = ink, inactive_border = line },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1,
    inactive_opacity = 1,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 10, scale = 1, offset = { 0, 0 }, color = page, color_inactive = page },
  },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 2 })
dofile(config .. "strip.lua").dress("index", {
  look = light and "light" or nil, bar = strip, ink = ink, rest = strip, off = muted, font = "Gelasio", weight = "medium",
  words = function(name, title) return name .. (title ~= "" and " / " .. title or "") end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(1)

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
