-- Windows are cut out of the mat: a thick line and round corners. Tiled ones lie flat, a floating one casts a hard pink
-- shadow. The dashed line in the gap between them is drawn by Desktop.qml.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local edge, idle, card, pink = "rgb(f6efdc)", "rgb(3a3a42)", "rgb(1d1d22)", "rgb(ff6f91)"
if light then edge, idle, card = "rgb(0d0d0f)", "rgb(0d0d0f)", "rgb(fffdf6)" end

hl.config({
  general = {
    gaps_in = 8, gaps_out = 16, border_size = 3,
    col = { active_border = "rgb(c6ff00)", inactive_border = idle },
  },
  decoration = {
    active_opacity = 1, inactive_opacity = 1,
    rounding = 16,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, render_power = 1, offset = { 12, 12 }, color = pink, color_inactive = pink },
  },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_color = "rgb(c6ff00) " .. edge })

-- With the plugin hyprbars a floating window has a strip with its title and three round buttons: tile it, make it as large
-- as the screen, close it. A tiled one floats again from the menu in the dock (right click). Without it, only the line and the shadow.
if hl.plugin and hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = {
    enabled = true, bar_height = 48, bar_color = card, ["col.text"] = edge,
    bar_text_font = "JetBrains Mono", bar_text_weight = "bold", bar_text_size = 15, bar_text_align = "left", bar_padding = 18, bar_button_padding = 10,
    bar_part_of_window = true, bar_precedence_over_border = true, bar_blur = false,
  } } })
  local function button(color, icon, action) hl.plugin.hyprbars.add_button({ bg_color = color, fg_color = "rgb(0d0d0f)", size = 28, icon = icon, action = 'hyprctl dispatch "' .. action .. '"' }) end
  button(pink, "×", "hl.dsp.window.close()")
  button("rgb(74d3ff)", "□", "hl.dsp.window.fullscreen({ mode = 1 })")
  button("rgb(c6ff00)", "◧", "hl.dsp.window.float({ action = 'disable' })")
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return title ~= "" and title .. "  " .. name or name end)
end

-- The switcher goes to an app by the letter that Super opens it with. J K L M U I O P are there already.
hl.define_submap("party", function()
  for letter in ("BTECNGHR"):gmatch(".") do hl.bind("SUPER + " .. letter, hl.dsp.event("aryshell letter " .. letter:lower())) end
end)
