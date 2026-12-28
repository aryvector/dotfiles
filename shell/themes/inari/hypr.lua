-- Windows of inari. Frames.qml draws the frame of a tiled one in the gaps: the edge, the name with her ears, Inari herself.
-- Floating ones have a border and, with the plugin hyprbars, a strip of their own.
local function read(path) local file = io.open(path) local text = file and file:read("a") or "" if file then file:close() end return text end
local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
local state = read((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = state:match('"look"%s*:%s*"light"') ~= nil
local function colour(dark, pale) return "rgba(" .. (light and pale or dark) .. ")" end

hl.config({
  general = {
    border_size = 2, col = { active_border = { colors = { colour("ffffffff", "e0202cff"), "rgba(ff5a50ff)", "rgba(d8182aff)", colour("4a0a12ff", "8a0f1aff") }, angle = 45 }, inactive_border = colour("6b3036ff", "a98a72ff") },
    -- Beside a window 4 for its edge and 3 for the light, above it 52 with the name and her ears. Between two that makes 14 and 56.
    gaps_in = { top = 48, right = 7, bottom = 8, left = 7 }, gaps_out = { top = 56, right = 10, bottom = 10, left = 10 },
  },
  decoration = {
    -- With the power 1 a round corner is a straight cut.
    rounding = 22, rounding_power = 1.0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = false, range = 18, render_power = 2, scale = 1, offset = { 0, 0 }, color = "rgba(ff2a34a0)", color_inactive = colour("00000090", "1c0d1040") },
  },
  group = { col = { border_active = "rgba(e0202cff)", border_inactive = colour("6b3036ff", "a98a72ff"), border_locked_active = "rgba(e0202cff)", border_locked_inactive = colour("6b3036ff", "a98a72ff") } },
  misc = { background_color = colour("0a0507ff", "fdf6e6ff") },
})
hl.window_rule({ match = { float = false }, no_shadow = true, border_size = 0 })
hl.window_rule({ match = { title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$", float = true }, no_shadow = true })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true, rounding = 0 })

dofile(config .. "strip.lua").dress("inari", {
  look = light and "light" or nil,
  bar = colour("f3eff3ff", "fffdf8ff"), ink = "rgba(a80f1cff)", rest = colour("1d0f11ff", "ead8b8ff"), off = colour("d9d56eff", "6d5650ff"), font = "Protest Revolution",
  words = function(app, title) return title ~= "" and title or app end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(0)
