-- Windows are ink panels: a heavy edge, gutters between them, and room above each for the caption tab that Desktop.qml
-- pins there. Floating ones have the edge in the spot colour and lie on a flat block of ink.
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"') ~= nil
if file then file:close() end

local ink, rest = light and "rgb(1a1a1a)" or "rgb(e8e6df)", light and "rgb(8a877e)" or "rgb(6d6b66)"
hl.config({
  general = {
    border_size = 4,
    gaps_in = { top = 30, right = 5, bottom = 5, left = 5 },
    gaps_out = { top = 33, right = 10, bottom = 10, left = 10 },
    col = { active_border = ink, inactive_border = rest },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1,
    inactive_opacity = 1,
    blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 16, 16 }, color = ink, color_inactive = ink },
  },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 5, border_color = "rgb(c6ff00) " .. rest })
-- The strip of the plugin hyprbars, for floating windows only. Its names are errors while it is not loaded.
if hl.plugin and hl.plugin.hyprbars then
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  hl.config({ plugin = { hyprbars = {
    bar_height = 30, bar_color = "rgb(c6ff00)", ["col.text"] = "rgb(0e0e0e)", bar_text_size = 16, bar_text_font = "JetBrains Mono", bar_text_weight = "bold",
    bar_text_align = "left", bar_padding = 14, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return name .. (title ~= "" and " · " .. title or "") .. " · floating" end)
  hl.plugin.hyprbars.add_button({ bg_color = "rgb(0e0e0e)", fg_color = "rgb(c6ff00)", size = 24, icon = "×", action = "hyprctl -q dispatch 'hl.dsp.window.close()'" })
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
