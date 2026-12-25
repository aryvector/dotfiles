-- What Hyprland draws for closedown, and where the shell draws the strips above the tiled windows.
local file = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local wedge = { "f1f4e4", "cfd5c2", "aab3a0", "868f7e", "646c5e", "474d43", "2f332c", "151712" }
if light then for i = 1, 4 do wedge[i], wedge[9 - i] = wedge[9 - i], wedge[i] end end
-- edge and shade: border and hard shadow of a floating window that rests. strip and text: its title strip.
local c = light and { bg = "dde1ce", edge = "646c5e", shade = "868f7e", rest = "a4ab98", strip = "cdd2bf", text = "3a4036", mark = "dde1ce" }
  or { bg = "040504", edge = "868f7e", shade = "868f7e", rest = "474d43", strip = "1c1f19", text = "c9cfbd", mark = "0a0a08" }
local function rgb(hex) return "rgb(" .. hex .. ")" end
local function run(from, to)
  local out = {}
  for i = from, to do out[#out + 1] = rgb(wedge[i]) end
  return table.concat(out, " ") .. " 0deg"
end
local bars = hl.plugin and hl.plugin.hyprbars

hl.config({
  general = {
    -- 35 above a window: 32 for its strip, which Desktop.qml draws there, and 3 of air.
    gaps_in = { top = 35, right = 3, bottom = 3, left = 3 }, gaps_out = { top = 39, right = 9, bottom = 9, left = 9 },
    border_size = 3, col = { active_border = rgb(wedge[1]), inactive_border = rgb(light and "aab3a0" or "474d43") },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, sharp = true, range = 1, render_power = 1, offset = { 12, 12 }, color = rgb(c.shade), color_inactive = rgb(c.rest) },
  },
  misc = { background_color = rgb(c.bg) },
})
hl.window_rule({ match = { float = false }, no_shadow = true })
-- Television cuts. A strip stands where its window will be, so a window that slides there would come after it.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

-- Every window has the number of its place on the workspace: the tiled ones from left to right and down, then the
-- floating ones in the order they came. layout.js counts the same way.
local function numbered(space)
  local all = hl.get_workspace_windows(space)
  table.sort(all, function(a, b)
    if a.floating ~= b.floating then return b.floating end
    if a.floating then return a.stable_id < b.stable_id end
    if a.at.x ~= b.at.x then return a.at.x < b.at.x end
    return a.at.y < b.at.y
  end)
  return all
end

if bars then
  -- The plugin draws the strip of a floating window: one colour, a line of text, and buttons. These buttons do nothing.
  -- They are the wedge, broken up like a grating, which is what says that a window floats.
  hl.config({ plugin = { hyprbars = {
    bar_height = 32, bar_color = rgb(c.strip), col = { text = rgb(c.text) }, inactive_button_color = 0,
    bar_text_font = "JetBrains Mono, Noto Sans Mono", bar_text_size = 17, bar_text_weight = "bold", bar_text_align = "left",
    bar_padding = 0, bar_button_padding = -10, bar_part_of_window = true, bar_precedence_over_border = true,
  } } })
  for i = 8, 2, -1 do bars.add_button({ bg_color = "rgba(00000000)", fg_color = rgb(wedge[i]), size = 38, icon = "▌▌", action = "true" }) end
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  hl.window_rule({ match = { float = true }, border_color = rgb(wedge[1]) .. " " .. rgb(c.edge) })
  hl.window_rule({ match = { float = true, focus = true }, ["hyprbars:bar_color"] = rgb(wedge[1]), ["hyprbars:title_color"] = rgb(c.mark) })
  hl.window_rule({ match = { modal = true, focus = true }, ["hyprbars:bar_color"] = rgb("c9a227"), ["hyprbars:title_color"] = rgb("0a0a08") })
else
  -- Without it the border is the wedge.
  hl.window_rule({ match = { float = true }, border_size = 6, border_color = run(1, 7) .. " " .. run(4, 7) })
end

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm = {}, 0
local strip = bars and dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/strip.lua")
local function names(w, n)
  local app, title = strip.says(w)
  return " " .. n .. "  " .. app:upper() .. (title ~= "" and "  " .. title or "")
end
local function look()
  local spaces, titles = {}, {}
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible then
      local line, full = {}, space.fullscreen_window
      for n, w in ipairs(numbered(space)) do
        if w.floating then
          if bars then titles[w] = names(w, n) end
        elseif not w.hidden and (not full or full.address == w.address) then
          line[#line + 1] = table.concat({ n, w.address:gsub("^0x", ""), math.floor(w.at.x), math.floor(w.at.y), math.floor(w.size.x), math.floor(w.size.y) }, ",")
        end
      end
      -- The scratchpad lies over another workspace of the same screen.
      local screen, own = space.monitor and space.monitor.name or "", table.concat(line, ";")
      spaces[screen] = (spaces[screen] or "") .. ((spaces[screen] or "") ~= "" and own ~= "" and ";" or "") .. own
    end
  end
  return spaces, titles
end
local titled = {}
local timer
local function tick()
  local spaces, titles = look()
  calm = calm + 1
  for screen, line in pairs(spaces) do
    if last[screen] ~= line then
      last[screen], calm = line, 0
      hl.dispatch(hl.dsp.event("aryshell frames " .. screen .. " " .. line))
    end
  end
  for w, title in pairs(titles) do
    if titled[w.address] ~= title and pcall(bars.set_title, w, title) then titled[w.address] = title end
  end
  timer:set_timeout(calm < 20 and 8 or 100)
end
timer = hl.timer(tick, { timeout = 50, type = "repeat" })
for _, event in ipairs({ "window.open", "window.close", "window.active", "window.fullscreen", "window.move_to_workspace", "window.update_state", "workspace.active" }) do
  hl.on(event, function() calm = 0; timer:set_timeout(8) end)
end
-- A desktop that has just come does not know them yet.
hl.on("layer.opened", function(layer) if layer.namespace == "aryshell-desktop" then last = {} end end)
hl.on("config.unload", function() if bars then for _, w in ipairs(hl.get_windows()) do pcall(bars.set_title, w) end end end)

-- The switcher goes to an app by the letter that Super opens it with. J K L M U I O P are there already.
hl.define_submap("party", function()
  for letter in ("BTECNGHR"):gmatch(".") do hl.bind("SUPER + " .. letter, hl.dsp.event("aryshell letter " .. letter)) end
  hl.bind("SUPER + SHIFT + Tab", hl.dsp.event("aryshell back"))
end)
