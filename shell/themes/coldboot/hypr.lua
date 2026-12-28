-- Windows of cold boot. A tiled one has a thin dark line, and Frames.qml draws the rest of its frame in the gaps: ice, title strip,
-- snow and shadow. Floating ones have a hard shadow and, with the plugin hyprbars, a strip of their own.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local night = not (file and file:read("a"):match('"look"%s*:%s*"light"'))
if file then file:close() end
local EDGE, OFF, ICE, STRIP = "rgb(17245a)", "rgb(4e6bb0)", "rgb(bfe0ff)", "rgb(e2f1ff)"
if night then EDGE, OFF, ICE, STRIP = "rgb(9fd0ff)", "rgb(5f78ca)", "rgb(2b3b91)", "rgb(16215c)" end

hl.config({
  general = {
    border_size = 2, col = { active_border = EDGE, inactive_border = OFF },
    -- Beside a window 8 for its frame and 8 for the shadow, above it 50 with the title and 12 for the snow.
    gaps_in = { top = 62, right = 16, bottom = 16, left = 8 }, gaps_out = { top = 76, right = 26, bottom = 26, left = 20 },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 8, 8 }, color = "rgba(0b1440bf)", color_inactive = "rgba(0b1440bf)" },
  },
  group = { col = { border_active = EDGE, border_inactive = OFF, border_locked_active = EDGE, border_locked_inactive = OFF } },
  misc = { background_color = "rgb(0b1440)" },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$", float = true }, no_shadow = true })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true })

local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
dofile(config .. "strip.lua").dress("coldboot", {
  look = not night and "light" or nil, bar = ICE, ink = night and "rgb(e3f1ff)" or EDGE, rest = STRIP, off = night and "rgb(a6bbea)" or "rgb(4a5f9e)", font = "DotGothic16",
  words = function(name, title) return title ~= "" and title or name end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(2)
