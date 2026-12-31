-- Tells the shell where the floating windows are: "aryshell floats <monitor> <x,y,w,h;...>", for shell/core/ReachWindow.qml.
local last, waiting, tiled, boxes = {}, false, {}, {}
-- A tiled window that floats now can be as high as the screen or hang off it: then nobody can reach its strip or the buttons on it.
local function reach(w, screen, bar)
  local me, wide, high = "address:" .. w.address, screen.width / screen.scale, screen.height / screen.scale
  local x, y = w.at.x - screen.x, w.at.y - screen.y
  local fits = x >= 0 and x + w.size.x <= wide and y - bar >= 40 and y + w.size.y <= high -- 40: a bar at the top
  if bar == 0 or w.fullscreen ~= 0 or fits and w.size.y + bar <= high * 0.9 then return end
  if w.size.y + bar > high * 0.9 then
    hl.dispatch(hl.dsp.window.resize({ x = math.min(w.size.x, wide * 0.8) // 1, y = high * 0.8 // 1, relative = false, window = me }))
  end
  -- After the window has its new size, or it is centred with the old one.
  hl.timer(function() if hl.get_window(me) then hl.dispatch(hl.dsp.window.center({ window = me })) end end, { timeout = 80, type = "oneshot" })
end
local function look(again)
  local good, high = pcall(hl.get_config, "plugin.hyprbars.bar_height")
  local bar = hl.plugin and hl.plugin.hyprbars and good and tonumber(high) or 0
  local list = {}
  boxes = {}
  for _, screen in ipairs(hl.get_monitors()) do list[screen.name] = {} end
  for _, w in ipairs(hl.get_windows()) do
    local screen, space = w.monitor, w.workspace
    if w.floating and tiled[w.address] and screen then reach(w, screen, bar) end
    tiled[w.address] = w.mapped and not w.floating or nil
    if w.mapped and not w.hidden and space and (space.visible or w.pinned) then
      boxes[#boxes + 1] = { w.at.x, w.at.y - (w.floating and bar or 0), w.at.x + w.size.x, w.at.y + w.size.y, w.class }
    end
    if w.floating and w.mapped and not w.hidden and screen and space and list[screen.name] and (space.visible or w.pinned) then
      table.insert(list[screen.name], ("%d,%d,%d,%d"):format(w.at.x // 1, w.at.y // 1 - bar, w.size.x // 1, w.size.y // 1 + bar))
    end
  end
  for name, boxes in pairs(list) do
    local now = table.concat(boxes, ";")
    if again or last[name] ~= now then
      last[name] = now
      hl.dispatch(hl.dsp.event("aryshell floats " .. name .. " " .. now))
    end
  end
  if aryshell_strips then aryshell_strips() end
end
-- A moment later: a window that closes is still in its place when the event comes.
local function soon()
  if waiting then return end
  waiting = true
  hl.timer(function() waiting = false; look() end, { timeout = 60, type = "oneshot" })
end
for _, event in ipairs({ "window.open", "window.close", "window.fullscreen", "window.move_to_workspace", "window.update_state", "window.active", "workspace.active", "config.reloaded" }) do hl.on(event, soon) end
hl.on("layer.opened", function(layer) if layer.namespace == "aryshell-reach" then look(true) end end)
-- Hyprland does not say that a window was moved: by a key, or by the mouse until its button comes up.
-- Nor that a program has a menu open, which can lie over a strip. Every menu follows a click: for a while after one the shell hears where
-- the pointer is between the windows, "aryshell between <x> <y>", and once without a place when it is there no longer.
-- The menus of Chromium (Brave, VS Code) do not even show that way. So after a right click in a window, "aryshell menu", every strip
-- lets the mouse through until the next click or Escape. A terminal has no menu.
-- shortcut: a menu of such a program from a left click, over the strip of the window below, still loses its clicks there. Until
-- Hyprland says that a popup is open.
local watch, left, was, between, pressed
local function in_window(at)
  for _, b in ipairs(boxes) do if at.x >= b[1] and at.x < b[3] and at.y >= b[2] and at.y < b[4] then return b end end
end
local function away() if between then between = false hl.dispatch(hl.dsp.event("aryshell between")) end end
local function follow()
  left = left - 1
  local at = hl.get_cursor_pos()
  if between ~= "menu" and at and not in_window(at) then
    if not was or at.x ~= was.x or at.y ~= was.y then
      between = true
      hl.dispatch(hl.dsp.event(("aryshell between %d %d"):format(at.x // 1, at.y // 1)))
    end
  elseif between ~= "menu" then
    away()
  end
  was = at
  if left <= 0 then away() watch:set_enabled(false) watch = nil end
end
local function clicked(right)
  soon(); away()
  left, was = 600, hl.get_cursor_pos()      -- half a minute
  -- One that moved meanwhile was Super and the right button, which makes a window larger.
  local box = right and was and pressed and math.abs(was.x - pressed.x) + math.abs(was.y - pressed.y) < 8 and in_window(was)
  if box and box[5] ~= "kitty" and not box[5]:find("^aryshell%-") then between = "menu" hl.dispatch(hl.dsp.event("aryshell menu")) end
  watch = watch or hl.timer(follow, { timeout = 50, type = "repeat" })
end
hl.on("input.keyboard.key", function(code, _, down) if down == 0 then soon() if between ~= "menu" or code == 9 then away() end end end)
hl.bind("mouse:273", function() pressed = hl.get_cursor_pos() end, { ignore_mods = true, non_consuming = true })
for _, button in ipairs({ "mouse:272", "mouse:273" }) do hl.bind(button, function() clicked(button == "mouse:273") end, { ignore_mods = true, non_consuming = true, release = true }) end
