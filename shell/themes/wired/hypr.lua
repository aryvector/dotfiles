-- Every window hangs on the wire. Tiled: a thin line, lit on the one in use, and more room above for the line from the
-- bar. Floating: a frame on a hard block, 12 px aside, which is lit while the window is in use.
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local ground, card, words, line, lit, block, off = "rgb(0e0e0e)", "rgb(151515)", "rgb(e8e6df)", "rgb(3a3a3a)", "rgb(c6ff00)", "rgb(5f7a00)", "rgb(2a2a2a)"
if light then ground, card, words, line, lit, block, off = "rgb(f6f4ee)", "rgb(ffffff)", "rgb(1a1a1a)", "rgb(8a8a80)", "rgb(5a7300)", "rgb(7a9900)", "rgb(c9c5b6)" end

hl.config({
  general = {
    gaps_in = 6, gaps_out = { top = 32, right = 12, bottom = 12, left = 12 }, border_size = 2,
    col = { active_border = lit, inactive_border = line },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1, inactive_opacity = 1, dim_inactive = false,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 12, 12 }, color = block, color_inactive = off },
  },
  misc = { background_color = ground },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 3, border_color = lit .. " " .. words })

-- With the plugin hyprbars a floating window has its name on a strip, and □ × at the end of it. Its names are errors while
-- it is not loaded.
if hl.plugin and hl.plugin.hyprbars then
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  hl.config({ plugin = { hyprbars = {
    bar_height = 36, bar_color = card, ["col.text"] = words, bar_text_font = "JetBrains Mono", bar_text_size = 14,
    bar_text_align = "left", bar_padding = 12, bar_button_padding = 10, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return name .. (title ~= "" and "  " .. title or "") end)
  hl.plugin.hyprbars.add_button({ bg_color = card, fg_color = words, size = 20, icon = "×", action = [[hyprctl dispatch "hl.dsp.window.close()"]] })
  hl.plugin.hyprbars.add_button({ bg_color = card, fg_color = words, size = 20, icon = "□", action = [[hyprctl dispatch "hl.dsp.window.fullscreen({ mode = 'maximized' })"]] })
end
