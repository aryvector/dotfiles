-- What Hyprland draws for jam, and where the shell draws the frames around the tiled windows.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
-- crumb and crust: a floating window is a slice of toast.
local c = light and { line = "3a1a14", crumb = "dd9f56", crust = "7c3f1e", text = "3a1a14", button = "fff3df", ink = "3a1a14", jam = "b3221c" }
  or { line = "1d0a07", crumb = "6d3a1e", crust = "1d0a07", text = "ffeed8", button = "ffe3bd", ink = "3a1a14", jam = "c4261f" }
local function rgb(hex) return "rgb(" .. hex .. ")" end

hl.config({
  general = {
    -- Around a window lie 12 of frame and 44 above it for the title, which Desktop.qml draws. Around a frame there are 8.
    gaps_in = { top = 48, right = 16, bottom = 16, left = 16 }, gaps_out = { top = 54, right = 20, bottom = 20, left = 20 },
    border_size = 4, col = { active_border = rgb(c.line), inactive_border = rgb(c.line) },
  },
  decoration = {
    rounding = 18, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 14, render_power = 1, offset = { 0, 5 }, color = rgb(c.crust), color_inactive = rgb(c.crust) },
  },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 20, rounding = 34, border_color = rgb(c.crumb) .. " " .. rgb(c.crumb) })
-- A frame stands where its window will be, so a window that slides there would come after it.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

-- With the plugin hyprbars a floating window has its name on the toast and three round buttons: tile it, make it as large as
-- the screen, close it.
if hl.plugin and hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = {
    enabled = true, bar_height = 60, bar_color = rgb(c.crumb), ["col.text"] = rgb(c.text),
    bar_text_font = "Potta One", bar_text_weight = "normal", bar_text_size = 26, bar_text_align = "left", bar_padding = 20, bar_button_padding = 12,
    bar_part_of_window = true, bar_precedence_over_border = true, bar_blur = false,
  } } })
  local function button(color, ink, icon, action) hl.plugin.hyprbars.add_button({ bg_color = rgb(color), fg_color = rgb(ink), size = 38, icon = icon, action = "hyprctl -q dispatch '" .. action .. "'" }) end
  button(c.jam, "fff8ec", "✕", "hl.dsp.window.close()")
  button(c.button, c.ink, "□", "hl.dsp.window.fullscreen({ mode = 1 })")
  button(c.button, c.ink, "◧", 'hl.dsp.window.float({ action = "disable" })')
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title) return title ~= "" and title or name end)
end

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm, timer = {}, 0, nil
local function look()
  local spaces = {}
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible then
      local line, full = {}, space.fullscreen_window
      for n, w in ipairs(hl.get_workspace_windows(space)) do
        if not w.floating and not w.hidden and (not full or full.address == w.address) then
          line[#line + 1] = table.concat({ n, w.address:gsub("^0x", ""), math.floor(w.at.x), math.floor(w.at.y), math.floor(w.size.x), math.floor(w.size.y) }, ",")
        end
      end
      -- The scratchpad lies over another workspace of the same screen.
      local screen, own = space.monitor and space.monitor.name or "", table.concat(line, ";")
      spaces[screen] = (spaces[screen] or "") .. ((spaces[screen] or "") ~= "" and own ~= "" and ";" or "") .. own
    end
  end
  return spaces
end
timer = hl.timer(function()
  calm = calm + 1
  for screen, line in pairs(look()) do
    if last[screen] ~= line then
      last[screen], calm = line, 0
      hl.dispatch(hl.dsp.event("aryshell frames " .. screen .. " " .. line))
    end
  end
  timer:set_timeout(calm < 20 and 8 or 100)
end, { timeout = 50, type = "repeat" })
for _, event in ipairs({ "window.open", "window.close", "window.active", "window.fullscreen", "window.move_to_workspace", "window.update_state", "workspace.active" }) do
  hl.on(event, function() calm = 0; timer:set_timeout(8) end)
end
-- A desktop that has just come does not know them yet.
hl.on("layer.opened", function(layer) if layer.namespace == "aryshell-desktop" then last = {} end end)

-- The switcher goes to an app by the letter that Super opens it with. J K L M U I O P are there already.
hl.define_submap("party", function()
  for letter in ("BTECNGHR"):gmatch(".") do hl.bind("SUPER + " .. letter, hl.dsp.event("aryshell letter " .. letter:lower())) end
end)
