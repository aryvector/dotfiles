-- The windows of the page: a hairline, ten units between them, and over each tiled one the strip that Desktop.qml draws in the
-- gutter. A floating one has a heavy line and a mat of the page around it instead of a shadow.
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"') ~= nil
if file then file:close() end

local ink, line, page, strip, muted, spot = "rgb(e8e6df)", "rgb(2a2a2a)", "rgb(0e0e0e)", "rgb(1a1a1a)", "rgb(8a8a8a)", "rgb(c6ff00)"
if light then ink, line, page, strip, muted, spot = "rgb(1a1a1a)", "rgb(1a1a1a)", "rgb(f6f4ee)", "rgb(ece9df)", "rgb(666666)", "rgb(587000)" end
hl.config({
  general = {
    border_size = 1,
    gaps_in = { top = 41, right = 5, bottom = 5, left = 5 },
    gaps_out = { top = 46, right = 11, bottom = 11, left = 11 },
    col = { active_border = ink, inactive_border = line },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1,
    inactive_opacity = 1,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 10, scale = 1, offset = { 0, 0 }, color = page, color_inactive = page },
  },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 2 })
-- The strip of the plugin hyprbars, for floating windows only. Its names are errors while it is not loaded.
if hl.plugin and hl.plugin.hyprbars then
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  hl.config({ plugin = { hyprbars = {
    bar_height = 38, bar_color = strip, ["col.text"] = ink, bar_text_size = 15, bar_text_font = "JetBrains Mono",
    bar_text_align = "left", bar_padding = 14, bar_button_padding = 14, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return name .. (title ~= "" and " / " .. title or "") end)
  for _, button in ipairs({ { "×", "hl.dsp.window.close()" }, { "□", "hl.dsp.window.fullscreen({ mode = \"maximized\" })" } }) do
    hl.plugin.hyprbars.add_button({ bg_color = strip, fg_color = muted, size = 26, icon = button[1], action = "hyprctl dispatch " .. "'" .. button[2] .. "'" })
  end
end
-- Hyprland does not say when a window changes its size, so look after everything that can do it, and tell the shell only
-- when something has changed. Letting go of Super comes after a resize with the mouse.
local last, waiting
local function compare()
  waiting = false
  local all = {}
  for _, w in ipairs(hl.get_windows()) do all[#all + 1] = table.concat({ w.address, w.at.x, w.at.y, w.size.x, w.size.y, tostring(w.floating), w.fullscreen or 0 }, " ") end
  local now = table.concat(all, ";")
  if now ~= last then last = now; hl.dispatch(hl.dsp.event("aryshell panels")) end
end
-- A moment later: a window that closes is still in its place when the event comes.
local function look()
  if waiting then return end
  waiting = true
  hl.timer(compare, { timeout = 60, type = "oneshot" })
end
for _, event in ipairs({ "window.open", "window.close", "window.active", "window.fullscreen", "window.update_state", "window.update_rules", "window.move_to_workspace", "workspace.active", "layer.opened", "layer.closed", "config.reloaded" }) do
  hl.on(event, look)
end
hl.on("input.keyboard.key", function(_, _, down) if down == 0 then look() end end)
