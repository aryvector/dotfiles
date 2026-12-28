-- Every window hangs on the wire. Tiled: a thin line, lit on the one in use, and room above for the wires that Frames.qml draws.
-- Floating: a frame on a hard block, 12 px aside, which is lit while the window is in use, and a strip by the plugin hyprbars.
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local ground, card, words, line, lit, block, off = "rgb(0e0e0e)", "rgb(151515)", "rgb(e8e6df)", "rgb(3a3a3a)", "rgb(c6ff00)", "rgb(5f7a00)", "rgb(2a2a2a)"
if light then ground, card, words, line, lit, block, off = "rgb(f6f4ee)", "rgb(ffffff)", "rgb(1a1a1a)", "rgb(8a8a80)", "rgb(5a7300)", "rgb(7a9900)", "rgb(c9c5b6)" end

hl.config({
  general = {
    gaps_in = { top = 44, right = 4, bottom = 4, left = 4 }, gaps_out = { top = 46, right = 7, bottom = 7, left = 7 }, border_size = 2,
    col = { active_border = lit, inactive_border = line },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1, inactive_opacity = 1, dim_inactive = false,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 12, 12 }, color = block, color_inactive = off },
  },
  misc = { background_color = ground },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 3, border_color = lit .. " " .. words })

local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
dofile(config .. "strip.lua").dress("wired", {
  look = light and "light" or nil, bar = card, ink = words, off = light and "rgb(646464)" or "rgb(8a8a8a)", font = "DotGothic16",
  words = function(name, title) return name .. (title ~= "" and "  " .. title or "") end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(2)
