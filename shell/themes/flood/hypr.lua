-- Windows of flood. Frames.qml draws the frame of a tiled one in the gaps: paper, name, eyes, flames. Floating ones have a light
-- behind them and, with the plugin hyprbars, a strip of their own. The colours are those of the picture that hangs, as in
-- shell/flood.js.
local function read(path) local file = io.open(path) local text = file and file:read("a") or "" if file then file:close() end return text end
local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
local state = read((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local theme = read(config .. "../shell/themes/flood/theme.json")
local look = state:match('"look"%s*:%s*"light"') and "light" or "dark"
local told = theme:match('"pictures"%s*:%s*(%b{})') or ""
local function flood(name) return told:match('"' .. name:gsub("%p", "%%%0") .. '"%s*:%s*%b{}') and told:match('"' .. name:gsub("%p", "%%%0") .. '"%s*:%s*(%b{})'):match('"flood"%s*:%s*"(%w+)"') end
local hung = (state:match('"wallpaper"%s*:%s*(%b{})') or ""):match('"flood"%s*:%s*"([^"]*)"') or ""
if not flood(hung) then hung = theme:match('"picture"%s*:%s*"([^"]*)"') or "" end
local name = look == "light" and flood((hung:gsub("(%.%w+)$", "-light%1"))) or flood(hung) or "red"
local set = ((theme:match('"floods"%s*:%s*(%b{})') or ""):match('"' .. name .. '"%s*:%s*(%b{})') or ""):match('"' .. look .. '"%s*:%s*(%b{})') or ""
local function colour(which, thick) return "rgba(" .. (set:match('"' .. which .. '"%s*:%s*"#(%x+)"') or "0d0304") .. (thick or "ff") .. ")" end

hl.config({
  general = {
    border_size = 4, col = { active_border = colour("rim"), inactive_border = colour("rimOff") },
    -- Beside a window 8 for its paper and 9 for the light, above it 60 with the name and some air for the flames.
    -- Below them the card of the workspace in use stands 40 higher than the bar.
    gaps_in = { top = 66, right = 17, bottom = 14, left = 17 }, gaps_out = { top = 72, right = 34, bottom = 48, left = 34 },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = false, range = 34, render_power = 2, scale = 1, offset = { 0, 0 }, color = colour("halo", "d0"), color_inactive = colour("haloOff", "70") },
  },
  group = { col = { border_active = colour("rim"), border_inactive = colour("rimOff"), border_locked_active = colour("rim"), border_locked_inactive = colour("rimOff") } },
  misc = { background_color = colour("ink") },
})
-- A tiled window has paper around it: its own border is a part of that.
hl.window_rule({ match = { float = false }, no_shadow = true, border_size = 2, border_color = colour("bg") .. " " .. colour("bg") })
hl.window_rule({ match = { title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$", float = true }, no_shadow = true })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true })

-- The strip of a floating window. Its pieces are drawn in the dark red; strip.json has every other flood, by the name used here.
dofile(config .. "strip.lua").dress("flood", {
  look = (name ~= "red" or look == "light") and name .. (look == "light" and "light" or "") or nil,
  bar = colour("tab"), rest = colour("tabOff"), ink = colour("onTab"), font = "Dela Gothic One",
  -- The spaces: without a picture before it the title would touch the edge.
  words = function(app, title) return "   " .. (title ~= "" and title or app) end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(2)
