-- What Hyprland draws for samurai: the red line of the window in use, and paper with a hard red shadow for a floating window. And
-- where the tiled windows are, for the swords that Title.qml draws above them.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
-- line: the border of the others. float: a floating window is the opposite of its ground. quiet: its title while it rests.
local c = light and { bg = "e4dfd9", line = "8d8486", float = "171415", words = "fdfcf8", quiet = "8d8486" }
  or { bg = "0a0708", line = "3b3637", float = "f3f1ed", words = "171415", quiet = "8d8486" }
local red = "f9523a"
local function rgb(hex) return "rgb(" .. hex .. ")" end

hl.config({
  general = {
    gaps_in = { top = 44, right = 8, bottom = 8, left = 8 }, gaps_out = { top = 50, right = 14, bottom = 14, left = 14 },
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
-- One cut and the window is there: the sword lies where it will be, so a window that slides would come after them.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").dress("samurai", {
  bar = rgb(c.float), ink = rgb(c.words), off = rgb(c.quiet), font = "Anton",
  words = function(app, title)
    title = title:gsub(" %- Code.*$", "")
    return title ~= "" and title .. " / " .. app or app
  end,
})

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm = {}, 0
local edge = 2      -- the border is not in its size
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
