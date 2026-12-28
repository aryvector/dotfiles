-- A page: wide margins, thin rules, no shadow. The margin on the right is for the thumb index, the one above for the
-- running head. A floating window is a loose leaf: a stronger rule, and the sheet under it shows.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local rule, faint, hair, sheet = "rgb(e8e6df)", "rgb(8a8a8a)", "rgb(2a2a2a)", "rgb(2a2a2a)"
if light then rule, faint, hair, sheet = "rgb(1a1a1a)", "rgb(6b6b6b)", "rgb(cfcbbf)", "rgb(cfcbbf)" end

hl.config({
  general = {
    -- Above a window 44 for its strip, at the top edge of the screen under the running head.
    gaps_in = { top = 45, right = 5, bottom = 5, left = 5 }, gaps_out = { top = 72, right = 34, bottom = 10, left = 12 },
    border_size = 2,
    col = { active_border = rule, inactive_border = hair },
  },
  decoration = {
    active_opacity = 1, inactive_opacity = 1,
    rounding = 0,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, render_power = 1, offset = { 12, 12 }, color = sheet, color_inactive = sheet },
  },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_color = rule .. " " .. faint })

-- The strip of a loose leaf, by the plugin hyprbars. Without it, only the rule and the sheet.
local config = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/"
dofile(config .. "strip.lua").dress("obi", {
  look = light and "light" or nil, bar = light and "rgb(ffffff)" or "rgb(151515)", ink = rule, off = faint, font = "Gelasio",
  words = function(name, title) return name:gsub("^%l", string.upper) .. (title ~= "" and " — " .. title or "") end,
})

-- Where the tiled windows are, for Frames.qml.
dofile(config .. "frames.lua")(2)
