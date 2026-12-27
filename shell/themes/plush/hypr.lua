-- What Hyprland draws for plush. A tiled window has a line around it and hangs in a collar that Desktop.qml sews into the gap
-- above it. A floating one is a shark: its body is the border, its face and its buttons are the title strip, both by
-- Hyprland, so nothing lies on what the window shows. The tail and the fins look out from behind, Desktop.qml draws them.
local home = os.getenv("HOME")
local file = io.open((os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local c = light and { line = "3b3048", fur = "a5c9da", top = "c2dcea", low = "83adc3", ground = "ff93a9", drop = "a53c5a55", ink = "2f2740", white = "fdfbff", pink = "ff93a9" }
  or { line = "1f1530", fur = "6f93b6", top = "8fb0cc", low = "5b80a6", ground = "4a3157", drop = "1c0f2a66", ink = "140c22", white = "ffeedd", pink = "f08aa4" }
local function rgb(hex) return "rgb(" .. hex .. ")" end
local bars = hl.plugin and hl.plugin.hyprbars

hl.config({
  general = {
    -- Above a window: 52 of its collar, the line and the foam of the bar.
    gaps_in = { top = 45, right = 5, bottom = 7, left = 5 }, gaps_out = { top = 40, right = 10, bottom = 14, left = 10 },
    border_size = 6, col = { active_border = rgb(c.line), inactive_border = rgb(c.line) },
  },
  decoration = {
    rounding = 30, rounding_power = 2.4, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    -- Under a floating window: the dark line around the body, and nothing else.
    shadow = { enabled = true, sharp = true, range = 6, render_power = 4, offset = { 0, 0 }, color = rgb(c.line), color_inactive = rgb(c.line) },
  },
  group = { col = { border_active = rgb(c.line), border_inactive = rgb(c.line), border_locked_active = rgb(c.line), border_locked_inactive = rgb(c.line) } },
  misc = { background_color = rgb(c.ground) },
})
local pip = { float = true, title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$" }
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 16, rounding = 40, border_color = rgb(c.fur) .. " " .. rgb(c.low) .. " 90deg " .. rgb(c.fur) .. " " .. rgb(c.low) .. " 90deg" })
hl.window_rule({ match = pip, border_size = 6, rounding = 24, border_color = rgb(c.fur) })
hl.window_rule({ match = { content = "game" }, border_size = 0, rounding = 0, no_shadow = true })
-- The collars stand where their windows will be, so a window that slides there would come after its collar.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

if bars then
  -- The face and the buttons are characters in colour of fonts/PlushFrame.ttf, see frame.py. `aryshell apps on` installs it.
  -- Hyprland reads the list of fonts once, when it starts: one that is newer would show as empty boxes.
  local link = (os.getenv("XDG_DATA_HOME") or home .. "/.local/share") .. "/fonts/aryshell-plush"
  local font, dressed = io.open(link .. "/PlushFrame.ttf"), false
  if font then
    font:close()
    local made = io.popen("stat -c %Y '" .. link:gsub("'", "'\\''") .. "'")
    local since, started = made and made:read("n"), tonumber((os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""):match("_(%d+)_"))
    if made then made:close() end
    dressed = since and started and since < started
  end
  local look = light and 0 or 0x80
  hl.config({ plugin = { hyprbars = {
    bar_height = 58, bar_color = rgb(c.fur), col = { text = rgb(c.ink) }, inactive_button_color = 0,
    bar_text_font = dressed and "Cherry Bomb One, Plush Frame" or "Fredoka, sans-serif", bar_text_size = dressed and 27 or 24, bar_text_align = "left",
    bar_padding = 26, bar_button_padding = 4, bar_part_of_window = true, bar_precedence_over_border = true, bar_blur = false,
  } } })
  -- From right to left.
  for _, b in ipairs({
    { 0x10F010, "×", "hl.dsp.window.close()", c.pink },
    { 0x10F011, "□", 'hl.dsp.window.fullscreen({ mode = "maximized" })', c.white },
    { 0x10F012, "◫", 'hl.dsp.window.float({ action = "disable" })', c.white },
  }) do
    bars.add_button({ bg_color = dressed and "rgba(00000000)" or rgb(b[4]), fg_color = rgb(light and c.line or "140c22"), size = 46, icon = dressed and utf8.char(b[1] + look) or b[2], action = "hyprctl -q dispatch '" .. b[3] .. "'" })
  end
  for _, match in ipairs({ { float = false }, pip, { content = "game" } }) do hl.window_rule({ match = match, ["hyprbars:no_bar"] = true }) end
  local face = dressed and utf8.char(0x10F000 + look) .. "  " or ""
  dofile((os.getenv("XDG_CONFIG_HOME") or home .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return face .. (title ~= "" and title or name) end)
end

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm = {}, 0
local function places()
  local tiled, floating = {}, {}
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible then
      local screen, full = space.monitor and space.monitor.name or "", space.fullscreen_window
      local lists = { [false] = {}, [true] = {} }
      for _, w in ipairs(hl.get_workspace_windows(space)) do
        if not w.hidden and w.mapped and w.content_type ~= "game" and (not full or full.address == w.address and space.fullscreen_mode ~= 2) then
          local list = lists[w.floating]
          list[#list + 1] = table.concat({ w.address:gsub("^0x", ""), math.floor(w.at.x), math.floor(w.at.y), math.floor(w.size.x), math.floor(w.size.y) }, ",")
        end
      end
      -- The scratchpad lies over another workspace of the same screen.
      for all, list in pairs({ [tiled] = lists[false], [floating] = lists[true] }) do
        local own = table.concat(list, ";")
        all[screen] = (all[screen] or "") .. ((all[screen] or "") ~= "" and own ~= "" and ";" or "") .. own
      end
    end
  end
  return { frames = tiled, floats = floating }
end
local timer
local function tick()
  calm = calm + 1
  for kind, screens in pairs(places()) do
    for screen, line in pairs(screens) do
      if last[kind .. screen] ~= line then
        last[kind .. screen], calm = line, 0
        hl.dispatch(hl.dsp.event("aryshell " .. kind .. " " .. screen .. " " .. line))
      end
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
