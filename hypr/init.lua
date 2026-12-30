-- aryshell, the Hyprland side. Required at the end of hyprland.lua, so it wins over the binds above it.
local state = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state .. "/aryshell/mode")
local mode = file and file:read("l") or "off"
if file then file:close() end

-- In every mode: the shell may go off while the screen is locked, and a lock that crashed after that must still get in.
-- A crashed lock screen may come back and ask again. Without the 0 the windows are on the screen for 25 ms before it
-- is back: Hyprland draws them until a new lock has its picture, or until this delay is over.
-- A key or the mouse wakes a dark screen, also when the shell that made it dark is gone.
hl.config({ misc = { allow_session_lock_restore = true, lockdead_screen_delay = 0, key_press_enables_dpms = true, mouse_move_enables_dpms = true } })
-- How many programs share a screen. In a file, because this config is loaded again while they do. Counted in every mode:
-- a share may begin or end while the shell is off.
local WINDOW_SHARE = 2
local shares_file = os.getenv("XDG_RUNTIME_DIR") .. "/aryshell/shares-" .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "")
local file = io.open(shares_file)
local shares = file and tonumber(file:read("l")) or 0
if file then file:close() end
local tell_busy
-- Previews are window shares too, so those do not count.
hl.on("screenshare.state", function(on, kind)
  if kind ~= WINDOW_SHARE then
    shares = math.max(0, shares + (on and 1 or -1))
    local out = io.open(shares_file, "w")
    if out then out:write(shares, "\n") out:close() end
  end
  if tell_busy then tell_busy() end
end)

if mode == "off" then
  -- A shell that crashed for the second time is switched off. Party select may have been open, and nothing below gives the keys back then.
  if hl.get_current_submap() == "party" then hl.dispatch(hl.dsp.submap("reset")) end
  return
end

-- In quotes: a shell reads it, and there may be a space in the path.
local bin = "'" .. (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/../bin/aryshell'"
hl.on("hyprland.start", function() hl.exec_cmd(bin .. " shell " .. mode) end)
hl.layer_rule({ match = { namespace = "^aryshell-.*" }, no_anim = true })
require("aryshell.rules")
require("aryshell.summon")
-- The plugin hyprbars, as hyprpm has built it for this very Hyprland, draws the strips of floating windows. `aryshell strips off`: without.
-- It comes with the login and not into a session that is already full of windows: should it ever fail, it takes them with it. A
-- file beside the socket says that it may come, `aryshell strips on` writes the same.
local sign = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""
local may = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr/" .. sign .. "/aryshell-bars"
if os.time() - (tonumber(sign:match("_(%d+)_")) or 0) < 60 then local file = io.open(may, "w") if file then file:close() end end
if mode == "on" and io.open(may) and not io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/no-strips") then
  local built = "/var/cache/hyprpm/" .. (os.getenv("USER") or "") .. "/"
  local file = io.open(built .. "state.toml")
  local hash = file and file:read("a"):match("hash%s*=%s*['\"]([%w_.]+)")
  if file then file:close() end
  local bars = io.open(built .. "hyprland-plugins/hyprbars.so")
  if bars then bars:close() end
  -- The same Hyprland, built again with a newer library, does not take it either, and says so on the screen at every login.
  local asked = bars and hash and sign:find(hash:match("^%x*") .. "_", 1, true) == 1 and io.popen("Hyprland --version")
  local wants = asked and (asked:read("a"):match("ABI string: (%S+)") or hash)
  if asked then asked:close() end
  if asked and wants == hash then hl.plugin.load(built .. "hyprland-plugins/hyprbars.so") end
end
if mode == "on" then require("aryshell.themes") require("aryshell.floats") end

if mode == "on" then
  hl.unbind("SUPER + L")
  hl.bind("SUPER + L", hl.dsp.exec_cmd(bin .. " lock"), { description = "lock the screen" })
  hl.unbind("SUPER + SHIFT + A")
  hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd(bin .. " awake toggle"), { description = "stay awake: no lock, no screen off, no sleep" })
end

-- Party select. While Super+Tab is held Hyprland is in the submap "party": the keys below go to the shell as events
-- on Hyprland's own socket, so no key waits for the screen to be mapped and the window behind never loses focus.
local SCREEN = "aryshell-switcher"
local pointer
local presses = 0
local was_busy

local function tell(message) return hl.dsp.event("aryshell " .. message) end
local function held() return hl.get_current_submap() == "party" end
-- Nothing of ours goes on top of a fullscreen window, a game or a shared screen: the keys still work, unseen.
local function busy()
  local space, window = hl.get_active_workspace(), hl.get_active_window()
  local full = space and space.fullscreen_window
  return shares > 0 or full and full.fullscreen == 2 or window and window.content_type == "game"
end
-- The shell is told which: 1 is a fullscreen window or a game, 2 a shared screen. When it starts it asks, see Busy.qml.
function tell_busy(asked)
  local now = not busy() and 0 or shares > 0 and 2 or 1
  if now == was_busy and asked ~= true then return end
  was_busy = now
  hl.dispatch(tell("busy " .. now))
end
function aryshell_busy() tell_busy(true) end
for _, event in ipairs({ "window.active", "window.fullscreen", "window.close", "window.update_rules", "workspace.active", "monitor.focused" }) do
  hl.on(event, function() tell_busy() end)
end
local function close(message)
  hl.dispatch(hl.dsp.submap("reset"))
  hl.dispatch(tell(message))
end

hl.unbind("SUPER + Tab")
hl.bind("SUPER + Tab", function()
  pointer = nil
  presses = presses + 1
  hl.dispatch(hl.dsp.submap("party"))
  hl.dispatch(tell(busy() and "quiet" or "open"))
end, { description = "window switcher: hold, pick, release" })

hl.define_submap("party", function()
  hl.bind("SUPER + Tab", tell("next"))
  for i, key in ipairs({ "J", "K", "L", "M", "U", "I", "O", "P" }) do
    hl.bind("SUPER + " .. key, tell("slot " .. i - 1))
  end
  hl.bind("SUPER + code:47", tell("slot 3")) -- the key right of L, which is M on AZERTY
  hl.bind("SUPER + Up", tell("team -1"))
  hl.bind("SUPER + Down", tell("team 1"))
  for i = 1, 9 do
    hl.bind("SUPER + code:" .. 9 + i, function()
      hl.dispatch(hl.dsp.focus({ workspace = i }))
      close("leave")
    end)
  end
  hl.bind("SUPER + Escape", function()
    if pointer then hl.dispatch(hl.dsp.cursor.move(pointer)) end
    close("leave")
  end)
end)

-- A release bind on Super is skipped when Super is let go before Tab, so listen to the key itself (left and right Super).
hl.on("input.keyboard.key", function(code, _, down)
  if down == 0 and (code == 66 or code == 77) then hl.dispatch(tell("locks")) end -- caps lock and num lock, for services/News.qml
  if down == 0 and (code == 133 or code == 134) and held() then close("go") end
end)

-- The shell now moves the mouse to its diamond; Esc brings it back.
hl.on("layer.opened", function(layer)
  if layer.namespace == SCREEN and held() then pointer = hl.get_cursor_pos() end
end)

-- A crashed shell must not leave the keyboard in the submap. A new Super+Tab since then is left alone: its screen comes 100 ms later.
local function recover()
  local before = presses
  hl.timer(function()
    if held() and presses == before and #hl.get_layers({ namespace = SCREEN }) == 0 then hl.dispatch(hl.dsp.submap("reset")) end
  end, { timeout = 200, type = "oneshot" })
end
hl.on("layer.closed", function(layer) if layer.namespace == SCREEN then recover() end end)
-- A shell that starts again loads this config again, and that ends a timer that still ran.
if held() and not busy() then recover() end

if mode == "on" then
  hl.unbind("SUPER + A")
  hl.bind("SUPER + A", tell("notices"), { description = "notifications" })
  hl.unbind("SUPER + Space")
  hl.bind("SUPER + Space", tell("command"), { description = "launcher: apps, windows, files, games, sums, emoji, timers, settings" })
  hl.unbind("SUPER + V")
  hl.bind("SUPER + V", tell("command clipboard"), { description = "clipboard" })
  hl.unbind("SUPER + period")
  hl.bind("SUPER + period", tell("command emoji"), { description = "emoji: type a word, enter copies the sign" })
  hl.unbind("SUPER + X")
  hl.bind("SUPER + X", tell("config"), { description = "config: sound, switches, calendar, focus, updates, power" })
  hl.unbind("SUPER + comma")
  hl.bind("SUPER + comma", tell("settings"), { description = "settings: clock, weather, programs, sounds, timer, shortcuts" })
  hl.bind("SUPER + SHIFT + X", tell("dashboard"), { description = "dashboard: overview, media, performance, workspaces" })
  hl.bind("SUPER + SHIFT + P", function() require("aryshell.go").keep() end, { description = "keep the window on top, on every workspace; the same again lets it go" })
  hl.unbind("SUPER + SHIFT + N")
  hl.bind("SUPER + SHIFT + N", hl.dsp.window.move({ workspace = "emptynm" }), { description = "take the window along to a new workspace" })
  local function take(keys, i, follow)
    hl.unbind(keys .. " + code:" .. 9 + i)
    hl.bind(keys .. " + code:" .. 9 + i, hl.dsp.window.move({ workspace = i, follow = follow }), { description = (follow and "take" or "send") .. " the window to workspace " .. i })
  end
  for i = 1, 9 do take("SUPER + SHIFT", i, true) end
  -- The owner's own keys for these two end at workspace 3.
  for i = 4, 9 do take("SUPER + SHIFT + CONTROL", i, true) take("SUPER + SHIFT + ALT", i, false) end
  -- The keys Windows has for these.
  for _, keys in ipairs({ "Print", "SUPER + SHIFT + S", "SUPER + Print" }) do
    local all = keys == "SUPER + Print"
    hl.unbind(keys)
    hl.bind(keys, hl.dsp.exec_cmd(bin .. " screenshot" .. (all and " all" or "")), { description = all and "screenshot of the whole screen" or "screenshot: an area, a window or the screen" })
  end
  hl.unbind("SUPER + SHIFT + R")
  hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(bin .. " record"), { description = "record the screen: draw a box or click, the same again stops it" })
  hl.unbind("SUPER + SHIFT + T")
  hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(bin .. " text"), { description = "copy the words or the qr code in a part of the screen, japanese too" })
  hl.unbind("SUPER + P")
  hl.bind("SUPER + P", hl.dsp.exec_cmd(bin .. " colour"), { description = "copy the colour of a point of the screen" })
  -- The windows of Noctalia that are still on the keys of its own config.
  local noctalia = io.open((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/noctalia/config.toml")
  if noctalia then
    noctalia:close()
    hl.unbind("SUPER + Z")
    hl.bind("SUPER + Z", tell("settings"), { description = "settings" })
    hl.unbind("SUPER + SHIFT + W")
    hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd(bin .. " wallpaper"), { description = "wallpaper" })
    hl.unbind("SUPER + ALT + C")
    hl.bind("SUPER + ALT + C", tell("config"), { description = "config: sound, switches, power" })
  end
  -- By Hyprland alone, so it works when the shell hangs.
  hl.bind("SUPER + CTRL + ALT + BackSpace", hl.dsp.exec_cmd(bin .. " shell off"), { description = "back to the shell from before" })
end
