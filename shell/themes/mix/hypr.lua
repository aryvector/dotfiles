-- Windows of the old computer. Tiled ones have a thin edge, lit on the one in use, and Frames.qml draws their title strips and
-- the glow in the gaps. Floating ones have a hard shadow and, with the plugin hyprbars, a strip of their own. Both looks are
-- the same dark room, so there is one set of colours.
local LIT, INK, LINE, DEEP = "rgb(cfe0e8)", "rgb(03090d)", "rgb(2f7392)", "rgb(133f54)"

hl.config({
  general = {
    border_size = 2, col = { active_border = LIT, inactive_border = LINE },
    -- 10 beside a window, and above it 46 for its strip and what it casts.
    gaps_in = { top = 48, right = 10, bottom = 10, left = 10 }, gaps_out = { top = 55, right = 22, bottom = 22, left = 22 },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 10, 10 }, color = "rgb(1f5a78)", color_inactive = DEEP },
  },
  group = { col = { border_active = LIT, border_inactive = LINE, border_locked_active = LIT, border_locked_inactive = LINE } },
  misc = { background_color = INK },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_color = LIT .. " " .. LINE })
hl.window_rule({ match = { title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$", float = true }, no_shadow = true })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true })

local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
dofile(config .. "strip.lua").dress("mix", {
  bar = LIT, ink = "rgb(0b2532)", rest = "rgb(8cabb9)", off = "rgb(15445b)", font = "Departure Mono",
  words = function(name, title) return title ~= "" and title or name end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(2)
