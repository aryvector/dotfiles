#!/usr/bin/env bash
# A second Hyprland to test in. It has its own runtime, config and state folders, its own session and system bus and its
# own sound server without devices, so nothing here reaches the real session. NEST=<name>: a second one beside the first.
#   nest.sh up [WxH@Hz]   start it on an invisible screen of that size (default 2560x1440@144)
#                         NEST_CONFIG=<folder>: use the hyprland.lua in there (leave out its monitor and autostart parts)
#                         NEST_HOME=<folder>: the home folder of everything inside
#   nest.sh six           open six windows on two workspaces, terminals that pretend to be these apps
#   nest.sh in <command>  run a command inside it
#   nest.sh shot <file>   screenshot
#   nest.sh second [WxH@Hz] [scale]   a second screen at the right of the first; the same again changes it, "off" takes it away
#   nest.sh down          stop it
set -euo pipefail
repo=$(realpath "$(dirname "$0")/..")
nest=$XDG_RUNTIME_DIR/${NEST:-nest}   # short on purpose: a socket path may be 107 characters long
# A check may bring a data folder of its own. The real one stays out, and a login names that one too.
data=$(realpath -m "${XDG_DATA_HOME:-$nest/data}")
[[ $data != $(realpath -m "$(getent passwd "$UID" | cut -d: -f6)/.local/share") ]] || data=$nest/data
[[ -z ${NEST_HOME:-} ]] || data=$NEST_HOME/.local/share
[[ -z ${NEST_HOME:-} ]] || export HOME=$NEST_HOME XDG_DATA_HOME=$NEST_HOME/.local/share

buses=("DBUS_SESSION_BUS_ADDRESS=unix:path=$nest/bus" "DBUS_SYSTEM_BUS_ADDRESS=unix:path=$nest/system-bus")

inside() {
  env -u HYPRLAND_CMD -u DISPLAY "${buses[@]}" PATH="$nest/bin:$PATH" XDG_RUNTIME_DIR="$nest" WAYLAND_DISPLAY="$(cd "$nest" && ls wayland-? | head -1)" \
    HYPRLAND_INSTANCE_SIGNATURE="$(ls "$nest/hypr" | head -1)" \
    XDG_CONFIG_HOME="$nest/config" XDG_STATE_HOME="$nest/state" XDG_CACHE_HOME="$nest/cache" XDG_DATA_HOME="$data" "$@"
}

case ${1:-} in
up)
  [[ -e $nest ]] && { echo "already up: $nest"; exit 1; }
  mkdir -m 700 "$nest"; mkdir -p "$nest"/{bin,config/{hypr,quickshell},state,cache,data}
  for bus in bus system-bus; do
    env "${buses[@]}" XDG_RUNTIME_DIR="$nest" XDG_CONFIG_HOME="$nest/config" setsid dbus-daemon --session --nofork --nopidfile --address="unix:path=$nest/$bus" >/dev/null 2>&1 &
  done
  # Network, Bluetooth and power profiles on the invented system bus.
  for _ in $(seq 20); do [[ -S $nest/system-bus ]] && break; sleep 0.1; done
  env "${buses[@]}" XDG_RUNTIME_DIR="$nest" setsid python3 "$repo/tools/stand-in.py" system >"$nest/system.log" 2>&1 &
  # Sound: a speaker, a headset and a microphone that do not exist. WirePlumber must not look for real ones.
  mkdir -p "$nest"/config/{pipewire/pipewire.conf.d,wireplumber/wireplumber.conf.d}
  node() { echo "{ factory = adapter, args = { factory.name = support.null-audio-sink, node.name = $1, node.description = $1, media.class = $2, audio.position = [ FL FR ] } }"; }
  echo "context.objects = [ $(node test-speaker Audio/Sink) $(node test-headset Audio/Sink) $(node test-microphone Audio/Source) ]" >"$nest/config/pipewire/pipewire.conf.d/test.conf"
  echo 'wireplumber.profiles = { main = { hardware.audio = disabled, hardware.bluetooth = disabled, hardware.video-capture = disabled } }' >"$nest/config/wireplumber/wireplumber.conf.d/test.conf"
  for _ in $(seq 20); do [[ -S $nest/bus && -S $nest/system-bus ]] && break; sleep 0.1; done
  for p in pipewire wireplumber; do
    env "${buses[@]}" XDG_RUNTIME_DIR="$nest" XDG_CONFIG_HOME="$nest/config" XDG_STATE_HOME="$nest/state" setsid $p >"$nest/$p.log" 2>&1 &
    sleep 0.3
  done
  # The VPN client, the monitor, sleep and power reach the real machine, whatever the bus.
  for c in mullvad mullvad-vpn ddcutil checkupdates systemd-inhibit powerprofilesctl nmcli bluetoothctl sudo pacman gsettings noctalia curl tesseract; do cp "$repo/tools/stand-in.sh" "$nest/bin/$c"; done
  cp "$repo/tools/stand-in-recorder.py" "$nest/bin/gpu-screen-recorder"
  # The password helper of polkit counts wrong passwords against the real account. Here "right" is the password.
  printf '%s\n' '#!/bin/sh' 'read -r cookie; echo "PAM_PROMPT_ECHO_OFF Password: "' 'read -r word; [ "$word" = right ] && echo SUCCESS || echo FAILURE' >"$nest/bin/helper"
  printf '%s\n' '#!/bin/sh' "exec bwrap --argv0 qs --dev-bind / / --bind '$nest/bin/helper' /usr/lib/polkit-1/polkit-agent-helper-1 --tmpfs /run/polkit /usr/bin/qs \"\$@\"" >"$nest/bin/qs"
  # Nothing in here may switch off the real machine or end the real session: these only write down what was asked.
  # systemctl --user goes on: in here it only reaches the service manager that check-lock.py starts.
  for c in systemctl loginctl; do printf '%s\n' '#!/bin/sh' "[ \"\$1\" = --user ] && exec /usr/bin/$c \"\$@\"" "echo $c \"\$@\" >>'$nest/power'" >"$nest/bin/$c"; done
  printf '%s\n' '#!/bin/sh' '[ "$1" = app ] && shift 2 && exec "$@"' "echo uwsm \"\$@\" >>'$nest/power'" >"$nest/bin/uwsm"
  # In here they would reach the programs of the real desktop too: only the environment is another one.
  for c in pkill killall; do printf '%s\n' '#!/bin/sh' "echo '$c reaches the real desktop from in here: close the window, or kill a process id you started' >&2; exit 1" >"$nest/bin/$c"; done
  chmod +x "$nest"/bin/*
  mkdir "$nest/state/aryshell"; echo on >"$nest/state/aryshell/mode"
  cp "$repo/tools/nest.lua" "$nest/config/hypr/hyprland.lua"
  [[ -n ${NEST_CONFIG:-} ]] && cp -r "$NEST_CONFIG"/. "$nest/config/hypr/"
  ln -s "$repo/hypr" "$nest/config/hypr/aryshell"
  ln -s "$repo/shell" "$nest/config/quickshell/aryshell"
  # The window Hyprland opens on the real desktop: small, never focused, on a hidden workspace.
  hyprctl -q eval 'hl.window_rule({ match = { class = "^aquamarine$" }, float = true, no_initial_focus = true, no_focus = true, workspace = "special:nests silent", size = { 480, 270 }, move = { "monitor_w-500", "monitor_h-290" } })'
  # X11 sockets of its own: all desktops share /tmp, and one that took the display of the real one left every new X11 program there hanging.
  mkdir -m 1777 "$nest/x11"
  env -u HYPRLAND_INSTANCE_SIGNATURE -u HYPRLAND_CMD -u DISPLAY "${buses[@]}" PATH="$nest/bin:$PATH" WAYLAND_DISPLAY="$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" XDG_RUNTIME_DIR="$nest" \
    XDG_CONFIG_HOME="$nest/config" XDG_STATE_HOME="$nest/state" XDG_CACHE_HOME="$nest/cache" XDG_DATA_HOME="$data" \
    ARYSHELL_BENCH=1 HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_TARGET=1 \
    setsid bwrap --dev-bind / / --bind "$nest/x11" /tmp/.X11-unix Hyprland -c "$nest/config/hypr/hyprland.lua" >"$nest/hyprland.log" 2>&1 &
  echo $! >"$nest/pid"
  for _ in $(seq 50); do sleep 0.1; inside hyprctl monitors -j 2>/dev/null | jq -e length >/dev/null 2>&1 && break; done
  pgrep -P "$(cat "$nest/pid")" >"$nest/pid.new" && mv "$nest/pid.new" "$nest/pid"    # Hyprland itself, bwrap is around it
  inside hyprctl -q output create headless nest
  # In the file, so that a reload keeps it.
  echo "hl.monitor({ output = 'nest', mode = '${2:-2560x1440@144}', position = '0x0', scale = '1' }); hl.monitor({ output = 'WAYLAND-1', disabled = true })" >>"$nest/config/hypr/hyprland.lua"
  inside hyprctl -q reload
  sleep 0.5; inside hyprctl -q dispatch 'hl.dsp.focus({ workspace = 1 })'
  # Start the shell again: Qt times its animations by the screen it saw first, and that was the 60 Hz window.
  inside "$repo/bin/aryshell" shell on
  inside hyprctl monitors -j | jq -c '.[] | [.name, .width, .height, .refreshRate]'
  ;;
six)
  # check-party.py counts on two workspaces and an empty third, also with NEST_CONFIG.
  inside hyprctl -q eval 'for i = 1, 3 do hl.workspace_rule({ workspace = tostring(i), persistent = true }) end; hl.window_rule({ match = { class = "^(mpv|notes|Bitwarden)$" }, workspace = "2 silent" })'
  for t in ${2:-brave-browser code kitty mpv notes Bitwarden}; do
    inside setsid kitty --config NONE -o font_size=22 -o confirm_os_window_close=0 --class "$t" --title "$t" \
      bash -c "i=0; while :; do i=\$((i+1)); printf '\033[H\033[1;32m%s\033[0m\n\n   %s\n' '$t' \$i; sleep 0.1; done" >/dev/null 2>&1 &
    sleep 0.4
  done
  ;;
in) shift; inside "$@" ;;
second)
  [[ ${2:-} == off ]] && { inside hyprctl -q output remove nest2; exit; }
  # The first one ends where its own size and scale say.
  at=$(inside hyprctl monitors -j | jq '.[] | select(.name == "nest") | .width / .scale | floor')
  # In the file, so that a reload keeps it.
  sed -i '/-- second$/d' "$nest/config/hypr/hyprland.lua"
  echo "hl.monitor({ output = 'nest2', mode = '${2:-1920x1080@60}', position = '${at}x0', scale = '${3:-1}' }) -- second" >>"$nest/config/hypr/hyprland.lua"
  inside hyprctl -q reload
  inside hyprctl monitors -j | grep -q '"nest2"' || inside hyprctl -q output create headless nest2
  sleep 0.5; inside hyprctl monitors -j | jq -c '.[] | [.name, .width, .height, .x, .scale]'
  ;;
shot) inside grim "$2" ;;
down)
  kill "$(cat "$nest/pid")" 2>/dev/null || true
  for _ in $(seq 20); do kill -0 "$(cat "$nest/pid")" 2>/dev/null || break; sleep 0.1; done
  kill -9 "$(cat "$nest/pid")" 2>/dev/null || true
  # Programs that outlive their compositor, known by the runtime folder they were started with.
  for p in $(grep -lsxz "XDG_RUNTIME_DIR=$nest" /proc/[0-9]*/environ | cut -d/ -f3); do kill -9 "$p" 2>/dev/null || true; done
  # The document portal mounts a folder in there, and what is just ending may still write into it.
  for _ in 1 2 3 4 5; do fusermount3 -uz "$nest/doc" 2>/dev/null || true; rm -rf "$nest" 2>/dev/null || true; [[ -e $nest ]] || break; sleep 0.2; done
  ;;
*) sed -n '2,11s/^# *//p' "$0"; exit 1 ;;
esac
