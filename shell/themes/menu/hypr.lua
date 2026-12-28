-- The frames of the main menu. Tiled windows have a straight border; Desktop.qml draws the plates in the gaps around them.
-- Floating windows lie on a flat blue block and, with the plugin hyprbars, have a title strip.
local home = os.getenv("HOME")
local file = io.open((os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local ACC, INK, DEEP = "rgb(c6ff00)", "rgb(0e0e0e)", "rgb(3122e0)"
-- focus and rest: the border of tiled windows. edge: of floating ones. strip: the title of one without the focus.
local c = light and { focus = "rgb(1a1a1a)", rest = "rgb(b9b5a3)", edge = "rgb(1a1a1a)", strip = "rgb(e9e6db)" }
  or { focus = ACC, rest = "rgb(2a2a2a)", edge = "rgb(e8e6df)", strip = "rgb(e8e6df)" }

hl.config({
  general = {
    border_size = 3, col = { active_border = c.focus, inactive_border = c.rest },
    -- 8, and above a window 40 more for its name plate.
    gaps_in = { top = 44, right = 4, bottom = 4, left = 4 }, gaps_out = { top = 48, right = 8, bottom = 8, left = 8 },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 1, render_power = 1, scale = 1, offset = { -16, 16 }, color = DEEP, color_inactive = DEEP },
  },
  group = { col = { border_active = c.focus, border_inactive = c.rest, border_locked_active = c.focus, border_locked_inactive = c.rest } },
})
local pip = { float = true, title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$" }
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_color = c.edge .. " " .. c.edge })
-- Without a strip the frame itself says which one has the focus: its upper left corner is lit.
if not (hl.plugin and hl.plugin.hyprbars) then
  hl.window_rule({ match = { float = true, focus = true }, border_color = ACC .. " " .. ACC .. (" " .. c.edge):rep(8) .. " 45deg" })
end
hl.window_rule({ match = pip, border_size = 1, no_shadow = true })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true })

-- ---- the title strip of floating windows, and where the tiled windows are, for the plates
local config = (os.getenv("XDG_CONFIG_HOME") or home .. "/.config") .. "/hypr/aryshell/"
dofile(config .. "strip.lua").dress("menu", {
  bar = ACC, rest = c.strip, ink = INK, font = "Menu Lean",
  words = function(app, title) return (title ~= "" and app .. "  " .. title or app):upper() end,
})
dofile(config .. "frames.lua")(3)
