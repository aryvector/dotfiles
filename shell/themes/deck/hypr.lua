-- What Hyprland draws for command deck. A gradient over the diagonal lights two opposite corners of the frame of a floating window that
-- rests, like the panels of the desktop. In use all of it is lit.
local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local c = light
  and { bg = "f6f4ee", fg = "1a1a1a", line = "b9b5a8", acc = "7a9900", rest = "e9e6db", muted = "62625e" }
  or { bg = "0e0e0e", fg = "e8e6df", line = "3a3a3a", acc = "c6ff00", rest = "1b1b1b", muted = "8f8f8f" }
local function rgb(hex) return "rgb(" .. hex .. ")" end
local function corners(corner, side)
  return rgb(corner) .. (" " .. rgb(side)):rep(8) .. " " .. rgb(corner) .. " 45deg"
end

hl.config({
  general = {
    -- Above a window 42 for its strip (Frames.qml) and a little air: to the scale of the bar, or to the window above.
    gaps_in = { top = 41, right = 5, bottom = 5, left = 5 }, gaps_out = { top = 50, right = 12, bottom = 12, left = 12 }, border_size = 2,
    col = { active_border = rgb(c.acc), inactive_border = rgb(c.line) },
  },
  decoration = { rounding = 0, active_opacity = 1, inactive_opacity = 1, shadow = { enabled = false }, blur = { enabled = false }, dim_inactive = false },
  misc = { background_color = rgb(c.bg) },
})
hl.window_rule({ match = { float = true }, border_size = 3, border_color = rgb(c.acc) .. " 45deg " .. corners(c.muted, c.line) })

dofile(config .. "strip.lua").dress("deck", {
  look = light and "light" or nil, bar = rgb(c.bg), ink = rgb(c.fg), rest = rgb(c.rest), off = rgb(c.muted), font = "JetBrains Mono", weight = "bold",
  words = function(app, title) return app .. (title ~= "" and "  " .. title or "") end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(2)

-- Left and right on the tactical map. They only exist while Super+Tab is held, beside the keys of hypr/init.lua.
hl.define_submap("party", function()
  hl.bind("SUPER + Left", hl.dsp.event("aryshell move -1"))
  hl.bind("SUPER + Right", hl.dsp.event("aryshell move 1"))
end)
