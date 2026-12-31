-- Goes to a window the owner has chosen (window switcher, launcher, dock, Super+letter) and puts it in front of the floating ones.
-- Hyprland gives no window the keys while a screen of ours has them, and the one under the pointer when that screen goes: so it is
-- done again then.
local wanted

local function keys_taken()
  for _, layer in ipairs(hl.get_layers()) do if layer.mapped and layer.keyboard_interactivity == 1 then return true end end
end

local function covered(x, y, floats)
  for _, f in ipairs(floats) do if x >= f.at.x and x < f.at.x + f.size.x and y >= f.at.y and y < f.at.y + f.size.y then return true end end
end

local function floating(window)
  local floats = {}
  for _, w in ipairs(hl.get_windows({ mapped = true })) do
    if w.floating and w.workspace and (w.pinned or w.workspace.name == window.workspace.name) then floats[#floats + 1] = w end
  end
  return floats
end

-- A tiled window always lies below the floating ones. The pointer goes where it can be seen, or the next move of the mouse
-- would give the keys to the one on top.
local function point(window)
  local at, floats = hl.get_cursor_pos(), floating(window)
  if not at or not covered(at.x, at.y, floats) then return end
  for _, down in ipairs({ .5, .2, .8, .04, .96 }) do
    for _, right in ipairs({ .5, .2, .8, .03, .97 }) do
      local x, y = window.at.x + window.size.x * right, window.at.y + window.size.y * down
      if not covered(x, y, floats) then return hl.dispatch(hl.dsp.cursor.move({ x = x, y = y })) end
    end
  end
end

-- Hyprland puts the pointer into the middle of the window. Not when it is on the bar, the dock or the strip in the gap around the
-- window: that is where the click was, and the next one may be there too.
local function on_bar(at, window)
  local x, y, gap = at and at.x - window.at.x, at and at.y - window.at.y, 64
  if at and x >= -gap and x < window.size.x + gap and y >= -gap and y < window.size.y + gap and not (x >= 0 and x < window.size.x and y >= 0 and y < window.size.y) then return not covered(at.x, at.y, floating(window)) end
  for _, l in ipairs(at and hl.get_layers() or {}) do
    if l.mapped and (l.namespace == "aryshell-bar" or l.namespace == "aryshell-dock") and at.x >= l.x and at.x < l.x + l.w and at.y >= l.y and at.y < l.y + l.h then return true end
  end
end

local function land()
  local window = wanted and hl.get_window("address:" .. wanted)
  if not window then wanted = nil return end
  local at = hl.get_cursor_pos()
  local stays = on_bar(at, window)
  hl.dispatch(hl.dsp.focus({ window = "address:" .. wanted }))
  if stays then hl.dispatch(hl.dsp.cursor.move({ x = at.x, y = at.y })) end
  if keys_taken() then return end
  wanted = nil
  if window.floating then hl.dispatch(hl.dsp.window.bring_to_top()) elseif not stays and not hl.get_config("cursor.no_warps") then point(window) end
end

hl.on("layer.closed", function() if wanted then hl.timer(land, { timeout = 1, type = "oneshot" }) end end)

local go = {}
function go.to(address)
  wanted = address
  land()
  -- A screen that stays open: it must not jump there when that one goes much later.
  if wanted then hl.timer(function() if wanted == address then wanted = nil end end, { timeout = 1000, type = "oneshot" }) end
end
-- Keeps a window above the others and on every workspace; the same again lets it go. One that was tiled floats meanwhile: the
-- tag remembers it, a table here would be empty after a change of the theme.
function go.keep(address)
  local w = address and hl.get_window("address:" .. address) or not address and hl.get_active_window()
  if not w or (w.fullscreen or 0) > 0 then return end
  local me = "address:" .. w.address
  local function tag(sign) hl.dispatch(hl.dsp.window.tag({ tag = sign .. "aryshell-tiled", window = me })) end
  if not w.pinned then
    if not w.floating then
      tag("+")
      hl.dispatch(hl.dsp.window.float({ action = "on", window = me }))
      hl.dispatch(hl.dsp.window.center({ window = me }))
    end
    return hl.dispatch(hl.dsp.window.pin({ action = "on", window = me }))
  end
  hl.dispatch(hl.dsp.window.pin({ action = "off", window = me }))
  local tags = type(w.tags) == "table" and table.concat(w.tags, " ") or w.tags or ""
  if tags:find("aryshell-tiled", 1, true) then
    tag("-")
    hl.dispatch(hl.dsp.window.float({ action = "off", window = me }))
  end
end
-- The wheel: to the next workspace of this screen that has windows (1) or to the one before (-1), round and round.
function go.turn(by)
  local here = hl.get_active_workspace()
  if not here or not here.monitor then return end
  -- By number; those with a name have none and come by name.
  local function before(a, b)
    if by < 0 then a, b = b, a end
    if (a.id or 0) ~= (b.id or 0) then return (a.id or 0) < (b.id or 0) end
    return a.name < b.name
  end
  local first, next
  for _, w in ipairs(hl.get_workspaces()) do
    if not w.special and w.windows > 0 and w.monitor and w.monitor.name == here.monitor.name and w.name ~= here.name then
      if not first or before(w, first) then first = w end
      if before(here, w) and (not next or before(w, next)) then next = w end
    end
  end
  local to = next or first
  if to then hl.dispatch(hl.dsp.focus({ workspace = (to.id or 0) > 0 and to.id or "name:" .. to.name })) end
end
function go.waits() return wanted ~= nil end
return go
