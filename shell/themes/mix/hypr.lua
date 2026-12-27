-- Windows of the old computer. Tiled ones have a thin edge, lit on the one in use, and Frames.qml draws their title strips and
-- the glow in the gaps. Floating ones have a hard shadow and, with the plugin hyprbars, a strip of their own. Both looks are
-- the same dark room, so there is one set of colours.
local LIT, INK, LINE, DEEP = "rgb(cfe0e8)", "rgb(03090d)", "rgb(2f7392)", "rgb(133f54)"

hl.config({
  general = {
    border_size = 2, col = { active_border = LIT, inactive_border = LINE },
    -- 10 beside a window, and above it 38 more for its strip.
    gaps_in = { top = 48, right = 10, bottom = 10, left = 10 }, gaps_out = { top = 54, right = 22, bottom = 22, left = 22 },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 0, scale = 1, offset = { 10, 10 }, color = "rgb(1f5a78)", color_inactive = DEEP },
  },
  group = { col = { border_active = LIT, border_inactive = LINE, border_locked_active = LIT, border_locked_inactive = LINE } },
  misc = { background_color = INK },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_color = LIT .. " " .. LINE })
hl.window_rule({ match = { title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$", float = true }, no_shadow = true })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true })

-- The strip of a floating window. The names of the plugin are errors while it is not loaded.
if hl.plugin and hl.plugin.hyprbars then
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  hl.config({ plugin = { hyprbars = {
    bar_height = 34, bar_color = LIT, col = { text = INK }, bar_text_font = "JetBrains Mono", bar_text_size = 14,
    bar_text_align = "left", bar_padding = 10, bar_button_padding = 8, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return (title ~= "" and title .. "  " or "") .. name end)
  for _, b in ipairs({ { "×", "hl.dsp.window.close()" }, { "□", 'hl.dsp.window.fullscreen({ mode = "maximized" })' }, { "▬", 'hl.dsp.window.float({ action = "disable" })' } }) do
    hl.plugin.hyprbars.add_button({ bg_color = DEEP, fg_color = LIT, size = 22, icon = b[1], action = "hyprctl -q dispatch '" .. b[2] .. "'" })
  end
end

-- ---- where the tiled windows are, for the strips of Frames.qml
local last, waiting = {}, false
local function look(again)
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible and not space.special and space.monitor then
      local list, full = {}, space.fullscreen_window
      for _, w in ipairs(space.fullscreen_mode == 2 and {} or full and { full } or hl.get_workspace_windows(space)) do
        if not w.floating and not w.hidden and w.mapped and w.content_type ~= "game" then
          list[#list + 1] = ("%s,%d,%d,%d,%d"):format(w.address:gsub("^0x", ""), w.at.x // 1 - 2, w.at.y // 1 - 2, w.size.x // 1 + 4, w.size.y // 1 + 4)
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
