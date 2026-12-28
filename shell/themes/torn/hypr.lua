-- What Hyprland draws for torn: the edge of a window and the field that slid from under it. And where the tiled windows
-- are, for the labels that Desktop.qml lays above them.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
-- rest and field: the edge, and what slid out under the window in use. slid: under the others. use: the edge of a floating one.
local c = light and { void = "e9e4d6", ink = "141414", rest = "a39c89", use = "141414", slid = "a39c89", field = "b0101c", float = "5d584a" }
  or { void = "8f0a16", ink = "ffffff", rest = "000000", use = "ffffff", slid = "000000", field = "ff1a38", float = "8e8e8e" }
local function rgb(hex) return "rgb(" .. hex .. ")" end
local slant = rgb(c.use) .. " " .. rgb(c.use) .. " " .. rgb(c.field) .. " " .. rgb(c.field) .. " 45deg"

hl.config({
  general = {
    -- 46 above a window for its label and the hand. Between two there are 6 more: the field of the upper one falls in there.
    gaps_in = { top = 47, right = 5, bottom = 5, left = 5 }, gaps_out = { top = 46, right = 10, bottom = 14, left = 10 },
    border_size = 3, col = { active_border = rgb(c.field), inactive_border = rgb(c.rest) },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 1, render_power = 1, offset = { 10, 10 }, color = rgb(c.field), color_inactive = rgb(c.slid) },
  },
  misc = { background_color = rgb(c.void) },
})
-- A floating window is a piece cut out and laid on top: twice the edge, white running into the field.
hl.window_rule({ match = { float = true }, border_size = 6, border_color = slant .. " " .. rgb(c.float) })
-- The tape is on pause. A label stands where its window will be, so a window that slides there would come after it.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").dress("torn", {
  look = light and "light" or nil, bar = rgb(light and c.field or c.void), ink = rgb("ffffff"), off = rgb("ffb3b8"), font = "DotGothic16",
  words = function(app, title) return title ~= "" and title or app end,
})

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm = {}, 0
local edge = 3      -- the border is not in its size
local function look()
  local spaces = {}
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible then
      local line, full = {}, space.fullscreen_window
      for _, w in ipairs(hl.get_workspace_windows(space)) do
        if not w.floating and not w.hidden and (not full or full.address == w.address) then
          line[#line + 1] = table.concat({ w.address:gsub("^0x", ""), math.floor(w.at.x) - edge, math.floor(w.at.y) - edge, math.floor(w.size.x) + 2 * edge, math.floor(w.size.y) + 2 * edge }, ",")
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
