-- A small Hyprland config to start with. install.sh puts it at ~/.config/hypr/hyprland.lua when there is none.
-- It is yours: change what you like. Everything it can do: https://wiki.hypr.land/configuring/
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.config({
  input = { kb_layout = "us", kb_variant = "" },
  misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
  ecosystem = { no_update_news = true },   -- or its first window stands in front of the empty desktop
})

-- These work without the shell too.
hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty"), { description = "terminal" })
hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "close the window" })
hl.bind("SUPER + SHIFT + E", hl.dsp.exit(), { description = "log out" })
hl.bind("SUPER + F", hl.dsp.window.fullscreen(), { description = "fullscreen" })
hl.bind("SUPER + SHIFT + F", hl.dsp.window.float({ action = "toggle" }), { description = "float or tile" })
for _, side in ipairs({ "left", "right", "up", "down" }) do
  hl.bind("SUPER + " .. side, hl.dsp.focus({ direction = side }))
  hl.bind("SUPER + SHIFT + " .. side, hl.dsp.window.move({ direction = side }))
end
-- code:10 to code:18 are the keys 1 to 9 on every keyboard.
for i = 1, 9 do
  hl.bind("SUPER + code:" .. 9 + i, hl.dsp.focus({ workspace = i }))
  hl.bind("SUPER + SHIFT + code:" .. 9 + i, hl.dsp.window.move({ workspace = i }))
end
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
-- These two programs come with install.sh. Without one of them its keys say so.
local function with(tool, words)
  return hl.dsp.exec_cmd(("command -v %s >/dev/null && exec %s %s; hyprctl -q notify 1 4000 0 '%s is not installed'"):format(tool, tool, words, tool))
end
hl.bind("XF86AudioPlay", with("playerctl", "play-pause"), { locked = true, description = "play or pause" })
hl.bind("XF86AudioPause", with("playerctl", "play-pause"), { locked = true, description = "play or pause" })
hl.bind("XF86AudioNext", with("playerctl", "next"), { locked = true, description = "the next song" })
hl.bind("XF86AudioPrev", with("playerctl", "previous"), { locked = true, description = "the song before" })
hl.bind("XF86MonBrightnessUp", with("brightnessctl", "-q set 5%+"), { locked = true, repeating = true, description = "brighter" })
hl.bind("XF86MonBrightnessDown", with("brightnessctl", "-q -n2 set 5%-"), { locked = true, repeating = true, description = "darker" })
-- Print, or Super+Shift+S as on Windows: a part of the screen, or all of it with a click.
local screenshot = "'" .. (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/../bin/aryshell' screenshot"
hl.bind("Print", hl.dsp.exec_cmd(screenshot), { description = "screenshot: an area, a window or the screen" })
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(screenshot), { description = "screenshot: an area, a window or the screen" })

-- aryshell:begin
require("aryshell.init")
-- aryshell:end
