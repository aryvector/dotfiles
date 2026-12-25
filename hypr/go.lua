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

-- A tiled window always lies below the floating ones. The pointer goes where it can be seen, or the next move of the mouse
-- would give the keys to the one on top.
local function point(window)
  local at, floats = hl.get_cursor_pos(), {}
  for _, w in ipairs(hl.get_windows({ mapped = true })) do
    if w.floating and w.workspace and (w.pinned or w.workspace.name == window.workspace.name) then floats[#floats + 1] = w end
  end
  if not at or not covered(at.x, at.y, floats) then return end
  for _, down in ipairs({ .5, .2, .8, .04, .96 }) do
    for _, right in ipairs({ .5, .2, .8, .03, .97 }) do
      local x, y = window.at.x + window.size.x * right, window.at.y + window.size.y * down
      if not covered(x, y, floats) then return hl.dispatch(hl.dsp.cursor.move({ x = x, y = y })) end
    end
  end
end

local function land()
  local window = wanted and hl.get_window("address:" .. wanted)
  if not window then wanted = nil return end
  hl.dispatch(hl.dsp.focus({ window = "address:" .. wanted }))
  if keys_taken() then return end
  wanted = nil
  if window.floating then hl.dispatch(hl.dsp.window.bring_to_top()) elseif not hl.get_config("cursor.no_warps") then point(window) end
end

hl.on("layer.closed", function() if wanted then hl.timer(land, { timeout = 1, type = "oneshot" }) end end)

local go = {}
function go.to(address)
  wanted = address
  land()
  -- A screen that stays open: it must not jump there when that one goes much later.
  if wanted then hl.timer(function() if wanted == address then wanted = nil end end, { timeout = 1000, type = "oneshot" }) end
end
function go.waits() return wanted ~= nil end
return go
