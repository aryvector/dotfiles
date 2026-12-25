-- Windows are frames of the tape. Tiled: a thin rule, paper on the one in use. Floating: a heavy paper edge with the caption
-- of a koma above it, and under it a hard shadow, 14 px aside.
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local paper, ink, rule, shadow, red = "rgb(f0ece1)", "rgb(0c0c0c)", "rgb(3a3936)", "rgb(000000)", "rgb(cf1626)"
if light then paper, ink, rule, shadow, red = "rgb(1a1a1a)", "rgb(f6f4ee)", "rgb(8f8c84)", "rgb(b9b6ad)", "rgb(b51220)" end

hl.config({
  general = {
    gaps_in = 8, gaps_out = 16, border_size = 2,
    col = { active_border = paper, inactive_border = rule },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1, inactive_opacity = 1, dim_inactive = false,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 14, 14 }, color = shadow, color_inactive = shadow },
  },
  misc = { background_color = ink },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 4, border_color = paper .. " " .. paper })

-- The caption of a floating window, drawn by the plugin hyprbars: ink on paper, and × in red at its end. Its names are errors
-- while it is not loaded.
if hl.plugin and hl.plugin.hyprbars then
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  hl.config({ plugin = { hyprbars = {
    bar_height = 34, bar_color = paper, ["col.text"] = ink, bar_text_font = "JetBrains Mono Bold", bar_text_size = 14,
    bar_text_align = "left", bar_padding = 8, bar_button_padding = 10, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return name .. (title ~= "" and "  " .. title or "") end)
  hl.plugin.hyprbars.add_button({ bg_color = red, fg_color = "rgb(ffffff)", size = 24, icon = "×", action = [[hyprctl dispatch "hl.dsp.window.close()"]] })
  hl.plugin.hyprbars.add_button({ bg_color = paper, fg_color = ink, size = 24, icon = "□", action = [[hyprctl dispatch "hl.dsp.window.fullscreen({ mode = 'maximized' })"]] })
end
