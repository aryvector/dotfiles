-- What Hyprland draws for sticker. A tiled window lies on a label of cream paper: only its place is kept free here, Desktop.qml
-- draws the label into the gap. A floating one is a loose label in blue: its border and its strip with the sticker, the bar code
-- and the buttons are both by Hyprland, so nothing lies on what the window shows.
local home = os.getenv("HOME")
local file = io.open((os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/aryshell/state.json")
local light = file and file:read("a"):match('"look"%s*:%s*"light"')
if file then file:close() end
local ground, float, cream = light and "f5481a" or "232a5c", "2f3a86", "f3ecdd"
local function rgb(hex) return "rgb(" .. hex .. ")" end
local bars = hl.plugin and hl.plugin.hyprbars

hl.config({
  general = {
    -- Around a tiled window: 6 of its label, above it also the strip of 40 and 4 of paper. Then 12 to the next one.
    gaps_in = { top = 58, right = 12, bottom = 12, left = 12 }, gaps_out = { top = 66, right = 16, bottom = 16, left = 16 },
    border_size = 0, col = { active_border = rgb(float), inactive_border = rgb(float) },
  },
  decoration = {
    rounding = 0, active_opacity = 1, inactive_opacity = 1, dim_inactive = false, blur = { enabled = false },
    shadow = { enabled = true, range = 26, render_power = 3, offset = { 0, 14 }, color = "rgba(14183a99)", color_inactive = "rgba(14183a77)" },
  },
  group = { col = { border_active = rgb(float), border_inactive = rgb(float), border_locked_active = rgb(float), border_locked_inactive = rgb(float) } },
  misc = { background_color = rgb(ground) },
})
local pip = { float = true, title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$" }
hl.window_rule({ match = { float = false }, no_shadow = true })
hl.window_rule({ match = { float = true }, border_size = 10, border_color = rgb(float) })
hl.window_rule({ match = pip, border_size = 8, border_color = rgb(cream) })
hl.window_rule({ match = { content = "game" }, border_size = 0, no_shadow = true })
-- The labels lie where their windows will be, so a window that slides there would come after its label.
for _, leaf in ipairs({ "windows", "workspaces", "border" }) do hl.animation({ leaf = leaf, enabled = false }) end

if bars then
  -- The stickers, the bar code, the tape and the buttons are characters in colour, see frame.py. `aryshell apps on` installs their
  -- fonts. Hyprland reads the list of fonts once, when it starts: one that is newer would show as empty boxes.
  local link = (os.getenv("XDG_DATA_HOME") or home .. "/.local/share") .. "/fonts/aryshell-sticker"
  local font, dressed = io.open(link .. "/StickerSlaps.ttf"), false
  if font then
    font:close()
    local made = io.popen("stat -c %Y '" .. link:gsub("'", "'\\''") .. "'")
    local since, started = made and made:read("n"), tonumber((os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""):match("_(%d+)_"))
    if made then made:close() end
    dressed = since and started and since < started
  end
  hl.config({ plugin = { hyprbars = {
    bar_height = 62, bar_color = rgb(float), col = { text = rgb(cream) }, inactive_button_color = 0,
    bar_text_font = dressed and "Unbounded, Sticker Frame, Sticker Slaps" or "sans-serif", bar_text_weight = "heavy", bar_text_size = 22, bar_text_align = "left",
    bar_padding = 10, bar_button_padding = dressed and 0 or 6, bar_part_of_window = true, bar_precedence_over_border = true, bar_blur = false,
  } } })
  local function button(size, icon, action) bars.add_button({ bg_color = dressed and "rgba(00000000)" or rgb(cream), fg_color = rgb("14183a"), size = size, icon = icon, action = action }) end
  local function dispatch(what) return "hyprctl -q dispatch '" .. what .. "'" end
  -- From right to left.
  button(dressed and 40 or 34, dressed and utf8.char(0x10F100) or "×", dispatch("hl.dsp.window.close()"))
  button(dressed and 40 or 34, dressed and utf8.char(0x10F101) or "□", dispatch('hl.dsp.window.fullscreen({ mode = "maximized" })'))
  button(dressed and 40 or 34, dressed and utf8.char(0x10F102) or "◫", dispatch('hl.dsp.window.float({ action = "disable" })'))
  if dressed then
    button(12, " ", "true")
    for n = 3, 0, -1 do button(40, utf8.char(0x10F110 + n), "true") end
    button(36, " ", "true")
    button(170, utf8.char(0x10F120), "true")
  end
  for _, match in ipairs({ { float = false }, pip, { content = "game" } }) do hl.window_rule({ match = match, ["hyprbars:no_bar"] = true }) end
  local slaps = { "bitwarden", "blender", "brave", "claude", "code", "files", "notes", "heroic", "kitty", "lutris", "mpv", "mullvad", "obs", "torrents", "settings", "steam" }
  dofile((os.getenv("XDG_CONFIG_HOME") or home .. "/.config") .. "/hypr/aryshell/strip.lua").words(function(name, title)
    local slap = ""
    for i, one in ipairs(slaps) do if dressed and name:find(one, 1, true) == 1 then slap = utf8.char(0x10EFFF + i) .. " " end end
    return slap .. (title ~= "" and title or name)
  end)
end

-- Hyprland tells nobody that a window was resized or dragged into another place. So: look ten times a second, and with
-- every frame while something moves. This costs one short loop over the windows on the screen.
local last, calm = {}, 0
local function places()
  local all = {}
  for _, space in ipairs(hl.get_workspaces()) do
    if space.visible then
      local screen, full, own = space.monitor and space.monitor.name or "", space.fullscreen_window, {}
      for _, w in ipairs(hl.get_workspace_windows(space)) do
        if not w.floating and not w.hidden and w.mapped and w.content_type ~= "game" and (not full or full.address == w.address and space.fullscreen_mode ~= 2) then
          own[#own + 1] = table.concat({ w.address:gsub("^0x", ""), math.floor(w.at.x), math.floor(w.at.y), math.floor(w.size.x), math.floor(w.size.y) }, ",")
        end
      end
      -- The scratchpad lies over another workspace of the same screen.
      local line, before = table.concat(own, ";"), all[screen] or ""
      all[screen] = before .. (before ~= "" and line ~= "" and ";" or "") .. line
    end
  end
  return all
end
local timer
local function tick()
  calm = calm + 1
  for screen, line in pairs(places()) do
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
