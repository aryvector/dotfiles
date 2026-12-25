-- What Hyprland draws for command deck. A gradient over the diagonal lights two opposite corners of the frame, like the
-- panels of the desktop, so the bracket stays on a floating window while it is dragged.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local c = light
  and { bg = "f6f4ee", fg = "1a1a1a", line = "b9b5a8", acc = "7a9900", muted = "62625e" }
  or { bg = "0e0e0e", fg = "e8e6df", line = "3a3a3a", acc = "c6ff00", muted = "8f8f8f" }
local function rgb(hex) return "rgb(" .. hex .. ")" end
local function corners(corner, side)
  return rgb(corner) .. (" " .. rgb(side)):rep(8) .. " " .. rgb(corner) .. " 45deg"
end

hl.config({
  general = {
    gaps_in = 5, gaps_out = 18, border_size = 2,
    col = { active_border = rgb(c.acc), inactive_border = rgb(c.line) },
  },
  decoration = { rounding = 0, active_opacity = 1, inactive_opacity = 1, shadow = { enabled = false }, blur = { enabled = false }, dim_inactive = false },
  misc = { background_color = rgb(c.bg) },
})
hl.window_rule({ match = { float = true }, border_size = 3, border_color = corners(c.acc, c.fg) .. " " .. corners(c.muted, c.line) })

-- The title strip of floating windows, when the plugin hyprbars is there. Without it these keys are errors.
if hl.plugin and hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = {
    bar_height = 40, bar_color = rgb(c.bg), col = { text = rgb(c.fg) }, bar_text_font = "JetBrains Mono", bar_text_size = 15,
    bar_text_align = "left", bar_padding = 14, bar_button_padding = 10, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  hl.plugin.hyprbars.add_button({ bg_color = rgb(c.bg), fg_color = rgb(c.muted), size = 22, icon = "×", action = [[hyprctl dispatch "hl.dsp.window.close()"]] })
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return name .. (title ~= "" and "  " .. title or "") end)
end

-- Left and right on the tactical map. They only exist while Super+Tab is held, beside the keys of hypr/init.lua.
hl.define_submap("party", function()
  hl.bind("SUPER + Left", hl.dsp.event("aryshell move -1"))
  hl.bind("SUPER + Right", hl.dsp.event("aryshell move 1"))
end)
