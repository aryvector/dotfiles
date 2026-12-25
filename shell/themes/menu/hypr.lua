-- The frames of the main menu. Tiled windows have a straight border; Desktop.qml draws the plates in the gaps around them.
-- Floating windows lie on a flat blue block and, with the plugin hyprbars, have a title strip.
local home = os.getenv("HOME")
local file = io.open((os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local ACC, INK, DEEP = "rgb(c6ff00)", "rgb(0e0e0e)", "rgb(3122e0)"
-- focus and rest: the border of tiled windows. edge: of floating ones. strip: the title of one without the focus.
local c = light and { focus = "rgb(1a1a1a)", rest = "rgb(b9b5a3)", edge = "rgb(1a1a1a)", strip = "rgb(e9e6db)" }
  or { focus = ACC, rest = "rgb(2a2a2a)", edge = "rgb(e8e6df)", strip = "rgb(e8e6df)" }

hl.config({
  general = {
    border_size = 3, col = { active_border = c.focus, inactive_border = c.rest },
    -- 12 as in the design, and above a window 16 more for its name plate.
    gaps_in = { top = 22, right = 6, bottom = 6, left = 6 }, gaps_out = { top = 28, right = 12, bottom = 12, left = 12 },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 1, render_power = 1, scale = 1, offset = { -16, 16 }, color = DEEP, color_inactive = DEEP },
  },
  group = { col = { border_active = c.focus, border_inactive = c.rest, border_locked_active = c.focus, border_locked_inactive = c.rest } },
})
local pip = { float = true, title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$" }
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_color = c.edge .. " " .. c.edge })
-- Without a strip the frame itself says which one has the focus: its upper left corner is lit.
if not (hl.plugin and hl.plugin.hyprbars) then
  hl.window_rule({ match = { float = true, focus = true }, border_color = ACC .. " " .. ACC .. (" " .. c.edge):rep(8) .. " 45deg" })
end
hl.window_rule({ match = pip, border_size = 1, no_shadow = true })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true })

-- ---- the title strip of floating windows
local bars = hl.plugin and hl.plugin.hyprbars
if bars then
  -- The emblems, Anton and the signs of the buttons are characters of fonts/MenuFrame.otf, see frame.py. `aryshell apps on`
  -- installs it. Hyprland reads the list of fonts once, when it starts: one that is newer would show as empty boxes.
  local link = (os.getenv("XDG_DATA_HOME") or home .. "/.local/share") .. "/fonts/aryshell-menu"
  local font, dressed = io.open(link .. "/MenuFrame.otf"), false
  if font then
    font:close()
    local made = io.popen("stat -c %Y '" .. link:gsub("'", "'\\''") .. "'")
    local since, started = made and made:read("n"), tonumber((os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""):match("_(%d+)_"))
    if made then made:close() end
    dressed = since and started and since < started
  end

  hl.config({ plugin = { hyprbars = {
    bar_height = 40, bar_color = c.strip, col = { text = INK }, bar_text_font = "JetBrains Mono, Menu Frame", bar_text_size = 14, bar_text_align = "left",
    bar_padding = 10, bar_button_padding = 6, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  -- From right to left.
  for _, b in ipairs({
    { "\u{10E082}", "×", "hl.dsp.window.close()" },
    { "\u{10E081}", "□", 'hl.dsp.window.fullscreen({ mode = "maximized" })' },
    { "\u{10E080}", "◧", 'hl.dsp.window.float({ action = "disable" })' },
  }) do
    bars.add_button({ bg_color = "rgba(00000000)", fg_color = INK, size = 24, icon = dressed and b[1] or b[2], action = "hyprctl -q dispatch '" .. b[3] .. "'" })
  end
  for _, match in ipairs({ { float = false }, pip, { content = "game" } }) do hl.window_rule({ match = match, ["hyprbars:no_bar"] = true }) end
  hl.window_rule({ match = { float = true, focus = true }, ["hyprbars:bar_color"] = ACC })

  -- What services/Apps.qml calls an app. The number is the place of its emblem in the font.
  local known = {
    { "^brave", 2, "brave" }, { "^kitty$", 8, "kitty" }, { "^code", 4, "code" }, { "^vscod", 4, "code" }, { "dolphin$", 5, "files" },
    { "texteditor$", 6, "notes" }, { "gedit", 6, "notes" }, { "^notes$", 6, "notes" }, { "^steam$", 15, "steam" }, { "heroic", 7, "heroic" },
    { "lutris", 9, "lutris" }, { "blender", 1, "blender" }, { "^obs$", 12, "obs" }, { "obsproject", 12, "obs" }, { "^mpv$", 10, "mpv" },
    { "bitwarden", 0, "bitwarden" }, { "mullvad", 11, "mullvad" }, { "qbittorrent", 13, "torrents" }, { "claude", 3, "claude" },
  }
  local strip = dofile((os.getenv("XDG_CONFIG_HOME") or home .. "/.config") .. "/hypr/aryshell/strip.lua")
  local function title(w)
    if not w.mapped then return end
    local class, emblem, name = w.class:lower(), nil, nil
    for _, app in ipairs(known) do
      if class:match(app[1]) then emblem, name = app[2], app[3] break end
    end
    name = (name or class:match("([^.]*)$"):gsub("[-_]", " ")):upper()
    if name == "" then name = "WINDOW" end
    local _, text = strip.says(w)
    if dressed then
      local first = name:match("^[A-Z0-9]") or "?"
      name = utf8.char(emblem and 0x10E000 + emblem or 0x10E300 + first:byte(), 0x10E0F0)
        .. name:gsub("[ -~]", function(char) return utf8.char(0x10E100 + char:byte()) end) .. "\u{10E0F0}"
    else
      name = name .. "  "
    end
    pcall(bars.set_title, w, name .. text)
  end
  for _, event in ipairs({ "window.open", "window.title", "window.class" }) do hl.on(event, title) end
  for _, w in ipairs(hl.get_windows()) do title(w) end
  hl.on("config.unload", function() for _, w in ipairs(hl.get_windows()) do pcall(bars.set_title, w) end end)
end

-- ---- where the tiled windows are, for the plates
local last, waiting = {}, false
local function look(again)
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible and not space.special and space.monitor then
      local list, full = {}, space.fullscreen_window
      for _, w in ipairs(space.fullscreen_mode == 2 and {} or full and { full } or hl.get_workspace_windows(space)) do
        if not w.floating and not w.hidden and w.mapped and w.content_type ~= "game" then
          list[#list + 1] = ("%s,%d,%d,%d,%d"):format(w.address:gsub("^0x", ""), w.at.x // 1 - 3, w.at.y // 1 - 3, w.size.x // 1 + 6, w.size.y // 1 + 6)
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
