-- What Hyprland draws for ink: a thin line round every window, and a heavier one with a red top round the one you are in.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local bg, fg, line = "rgb(0b0b0b)", "rgb(e8e6df)", "rgb(3a3a38)"
if light then bg, fg, line = "rgb(e8e6df)", "rgb(0b0b0b)", "rgb(a5a299)" end
local red = "rgb(d61f2c)"

hl.config({
  general = {
    gaps_in = 7, gaps_out = 14, border_size = 2,
    -- From the top to the bottom: only the top line is red.
    col = { active_border = { colors = { red, fg, fg, fg, fg, fg, fg, fg, fg, fg }, angle = 90 }, inactive_border = line },
  },
  decoration = { rounding = 0, active_opacity = 1, inactive_opacity = 1, shadow = { enabled = false }, blur = { enabled = false }, dim_inactive = false },
  misc = { background_color = bg },
})

-- With the plugin hyprbars a floating window says what it is, under its red line.
if hl.plugin and hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = {
    bar_height = 40, bar_color = light and "rgb(f2f0ea)" or "rgb(151515)", ["col.text"] = light and "rgb(55534e)" or "rgb(8a8a8a)", bar_text_font = "JetBrains Mono", bar_text_size = 14,
    bar_text_align = "left", bar_padding = 14, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  hl.plugin.hyprbars.add_button({ bg_color = "rgba(00000000)", fg_color = fg, size = 30, icon = "✕", action = "hyprctl -q dispatch 'hl.dsp.window.close()'" })
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return title ~= "" and title .. " · " .. name or name end)
end

-- The parting. These keys only exist while Super+Tab is held, beside the ones of hypr/init.lua.
hl.define_submap("party", function()
  hl.bind("SUPER + Left", hl.dsp.event("aryshell move -1"))
  hl.bind("SUPER + Right", hl.dsp.event("aryshell move 1"))
  hl.bind("SUPER + Q", hl.dsp.event("aryshell close"))
  for letter in ("BTECNGHR"):gmatch(".") do hl.bind("SUPER + " .. letter, hl.dsp.event("aryshell letter " .. letter:lower())) end
end)
