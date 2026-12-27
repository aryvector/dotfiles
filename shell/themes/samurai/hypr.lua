-- What Hyprland draws for samurai: the red bar of the window in use, black ones for the rest, and paper with a hard red shadow for
-- a floating window. And where the tiled windows are, for the four strokes that Desktop.qml paints in the gap.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
-- rest: the border and the bar of the others. float: a floating window is the opposite of its ground.
local c = light and { bg = "e4dfd9", line = "8d8486", bar = "f7f4ee", text = "3a3435", float = "171415", words = "fdfcf8" }
  or { bg = "0a0708", line = "4a4647", bar = "1b1819", text = "cfcac8", float = "f3f1ee", words = "171415" }
local red, ink = "f9523a", "190402"
local function rgb(hex) return "rgb(" .. hex .. ")" end
local bars = hl.plugin and hl.plugin.hyprbars

hl.config({
  general = {
    gaps_in = 8, gaps_out = { top = 17, right = 14, bottom = 14, left = 14 },
    border_size = 2, col = { active_border = rgb(red), inactive_border = rgb(c.line) },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 1, render_power = 1, offset = { 9, 11 }, color = rgb(red), color_inactive = rgb(red) },
  },
  misc = { background_color = rgb(c.bg) },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 3, border_color = rgb(c.float) .. " " .. rgb(c.float) })
-- One cut and the window is there: the strokes stand where it will be, so a window that slides would come after them.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

if bars then
  hl.config({ plugin = { hyprbars = {
    bar_height = 30, bar_color = rgb(c.bar), col = { text = rgb(c.text) }, inactive_button_color = 0,
    bar_text_font = "JetBrains Mono, Noto Sans Mono", bar_text_size = 14, bar_text_weight = "bold", bar_text_align = "left",
    bar_padding = 14, bar_button_padding = 12, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  -- Dark plates: they are read on red, on black and on paper.
  for _, button in ipairs({ { "✕", "hl.dsp.window.close()" }, { "□", 'hl.dsp.window.fullscreen({ mode = "maximized" })' } }) do
    bars.add_button({ bg_color = rgb(ink), fg_color = rgb("fdfcf8"), size = 20, icon = button[1], action = "hyprctl -q dispatch '" .. button[2] .. "'" })
  end
  hl.window_rule({ match = { float = false, focus = true }, ["hyprbars:bar_color"] = rgb(red), ["hyprbars:title_color"] = rgb(ink) })
  hl.window_rule({ match = { float = true }, ["hyprbars:bar_color"] = rgb(c.float), ["hyprbars:title_color"] = rgb(c.words) })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title)
    title = title:gsub(" %- Code.*$", "")
    return title ~= "" and title .. "  /  " .. name or name
  end)
end

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm = {}, 0
local head = bars and 38 or 0      -- the bar of a window is not in its size
local function look()
  local spaces = {}
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible then
      local line, full = {}, space.fullscreen_window
      for _, w in ipairs(hl.get_workspace_windows(space)) do
        if not w.floating and not w.hidden and (not full or full.address == w.address) then
          line[#line + 1] = table.concat({ w.address:gsub("^0x", ""), math.floor(w.at.x), math.floor(w.at.y) - head, math.floor(w.size.x), math.floor(w.size.y) + head }, ",")
        end
      end
      -- The scratchpad lies over another workspace of the same screen.
      local screen, own = space.monitor and space.monitor.name or "", table.concat(line, ";")
      spaces[screen] = (spaces[screen] or "") .. ((spaces[screen] or "") ~= "" and own ~= "" and ";" or "") .. own
    end
  end
  return spaces
end
local timer
local function tick()
  local spaces = look()
  calm = calm + 1
  for screen, line in pairs(spaces) do
    if last[screen] ~= line then
      last[screen], calm = line, 0
      hl.dispatch(hl.dsp.event("aryshell frames " .. screen .. " " .. line))
    end
  end
  timer:set_timeout(calm < 20 and 8 or 100)
end
timer = hl.timer(tick, { timeout = 50, type = "repeat" })
for _, event in ipairs({ "window.open", "window.close", "window.active", "window.fullscreen", "window.move_to_workspace", "window.update_state", "workspace.active" }) do
  hl.on(event, function() calm = 0; timer:set_timeout(8) end)
end
-- A desktop that has just come does not know them yet.
hl.on("layer.opened", function(layer) if layer.namespace == "aryshell-desktop" then last = {} end end)

-- The switcher goes to an app by the letter that Super opens it with. J K L M U I O P are there already.
hl.define_submap("party", function()
  for letter in ("BTECNGHR"):gmatch(".") do hl.bind("SUPER + " .. letter, hl.dsp.event("aryshell letter " .. letter)) end
  hl.bind("SUPER + SHIFT + Tab", hl.dsp.event("aryshell back"))
end)
