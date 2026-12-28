-- Tells the shell where the tiled windows are: "aryshell frames <monitor> <address,x,y,w,h;...>". A theme that draws around them in the
-- gaps (Frames.qml) calls this with the width of the border that counts as part of the window.
return function(edge)
  local last, waiting = {}, false
  local function look(again)
    for _, space in ipairs(hl.get_workspaces()) do
      if space.visible and not space.special and space.monitor then
        local list, full = {}, space.fullscreen_window
        for _, w in ipairs(space.fullscreen_mode == 2 and {} or full and { full } or hl.get_workspace_windows(space)) do
          if not w.floating and not w.hidden and w.mapped and w.content_type ~= "game" then
            list[#list + 1] = ("%s,%d,%d,%d,%d"):format(w.address:gsub("^0x", ""), w.at.x // 1 - edge, w.at.y // 1 - edge, w.size.x // 1 + 2 * edge, w.size.y // 1 + 2 * edge)
          end
        end
        local now = table.concat(list, ";")
        if again or last[space.monitor.name] ~= now then
          last[space.monitor.name] = now
          hl.dispatch(hl.dsp.event("aryshell frames " .. space.monitor.name .. " " .. now))
        end
      end
    end
  end
  -- A moment later: a window that closes is still in its place when the event comes.
  local function soon()
    if waiting then return end
    waiting = true
    hl.timer(function() waiting = false; look() end, { timeout = 30, type = "oneshot" })
  end
  for _, event in ipairs({ "window.open", "window.close", "window.fullscreen", "window.move_to_workspace", "window.update_state", "window.active", "workspace.active", "config.reloaded" }) do hl.on(event, soon) end
  -- With another theme the windows may get their new gaps only after that first look.
  hl.on("config.reloaded", function() hl.timer(function() look() end, { timeout = 400, type = "oneshot" }) end)
  hl.on("layer.opened", function(layer) if layer.namespace == "aryshell-desktop" then look(true) end end)
  -- Hyprland does not say that a tiled window has another size or place. It gets one by a key with Super, or by the mouse.
  local super, watch = false, nil
  hl.on("input.keyboard.key", function(code, _, down)
    if code == 133 or code == 134 then super = down == 1 end
    if down == 0 and (super or code == 133 or code == 134) then soon() end
  end)
  for _, button in ipairs({ "mouse:272", "mouse:273" }) do
    hl.bind(button, function() watch = watch or hl.timer(soon, { timeout = 50, type = "repeat" }) end, { ignore_mods = true, non_consuming = true })
    hl.bind(button, function() if watch then watch:set_enabled(false) watch = nil end soon() end, { ignore_mods = true, non_consuming = true, release = true })
  end
end
