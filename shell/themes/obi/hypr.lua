-- A page: wide margins, thin rules, no shadow. The margin on the right is for the thumb index, the one above for the
-- running head. A floating window is a loose leaf: a stronger rule, and the sheet under it shows.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local rule, faint, hair, sheet = "rgb(e8e6df)", "rgb(8a8a8a)", "rgb(2a2a2a)", "rgb(2a2a2a)"
if light then rule, faint, hair, sheet = "rgb(1a1a1a)", "rgb(6b6b6b)", "rgb(cfcbbf)", "rgb(cfcbbf)" end

hl.config({
  general = {
    gaps_in = 5, gaps_out = { top = 26, right = 34, bottom = 10, left = 12 }, border_size = 2,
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

-- With the plugin hyprbars a loose leaf has its title on a strip. Without it, only the rule and the sheet. The plugin only
-- takes the upright of a font, so fonts/ObiStrip.ttf is the italic of Gelasio under a name of its own.
if hl.plugin and hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = {
    enabled = true, bar_height = 44, bar_color = light and "rgb(ffffff)" or "rgb(151515)", ["col.text"] = rule,
    bar_text_font = "Obi Strip, Gelasio, Noto Serif", bar_text_size = 22, bar_text_align = "left", bar_padding = 18, bar_button_padding = 10,
    bar_part_of_window = true, bar_precedence_over_border = true, bar_blur = false,
  } } })
  hl.plugin.hyprbars.add_button({ bg_color = light and "rgb(ffffff)" or "rgb(151515)", fg_color = rule, size = 38, icon = "×", action = [[hyprctl dispatch "hl.dsp.window.close()"]] })
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return name:gsub("^%l", string.upper) .. (title ~= "" and " — " .. title or "") end)
end
