-- What Hyprland draws for torn: the edge of a window and the field that slid from under it. And where the tiled windows
-- are, for the plates that Desktop.qml lays above them.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
-- rest and use: the edge. field: what slid out under the window in use, slid: under the others.
local c = light and { void = "e9e4d6", ink = "141414", rest = "a39c89", use = "141414", slid = "a39c89", field = "b0101c", float = "5d584a" }
  or { void = "8f0a16", ink = "ffffff", rest = "000000", use = "ffffff", slid = "000000", field = "ff1a38", float = "8e8e8e" }
local function rgb(hex) return "rgb(" .. hex .. ")" end
local slant = rgb(c.use) .. " " .. rgb(c.use) .. " " .. rgb(c.field) .. " " .. rgb(c.field) .. " 45deg"
local bars = hl.plugin and hl.plugin.hyprbars

hl.config({
  general = {
    -- 44 above a window: 36 for its plate and 8 of the ground.
    gaps_in = { top = 44, right = 8, bottom = 8, left = 8 }, gaps_out = { top = 44, right = 20, bottom = 20, left = 20 },
    border_size = 3, col = { active_border = rgb(c.use), inactive_border = rgb(c.rest) },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 1, render_power = 1, offset = { 10, 10 }, color = rgb(c.field), color_inactive = rgb(c.slid) },
  },
  misc = { background_color = rgb(c.void) },
})
-- A floating window is a piece cut out and laid on top: twice the edge, white running into the field.
hl.window_rule({ match = { float = true }, border_size = 6, border_color = slant .. " " .. rgb(c.float) })
-- The tape is on pause. A plate stands where its window will be, so a window that slides there would come after it.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

if bars then
  -- The plugin draws a strip of the wound at the head of a floating window, inside the edge.
  hl.config({ plugin = { hyprbars = {
    bar_height = 40, bar_color = rgb(c.void), col = { text = rgb(c.ink) }, inactive_button_color = 0,
    bar_text_font = "DotGothic16, JetBrains Mono, Noto Sans Mono", bar_text_size = 24, bar_text_align = "left",
    bar_padding = 14, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  -- A plate of light to press on, as every lit thing here.
  bars.add_button({ bg_color = rgb(c.ink), fg_color = rgb(c.void), size = 28, icon = "✕", action = "hyprctl -q dispatch 'hl.dsp.window.close()'" })
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
end

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm = {}, 0
local function look()
  local spaces = {}
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible then
      local line, full = {}, space.fullscreen_window
      for _, w in ipairs(hl.get_workspace_windows(space)) do
        if not w.floating and not w.hidden and (not full or full.address == w.address) then
          line[#line + 1] = table.concat({ w.address:gsub("^0x", ""), math.floor(w.at.x), math.floor(w.at.y), math.floor(w.size.x), math.floor(w.size.y) }, ",")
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
