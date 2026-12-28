#!/usr/bin/env bash
# Runs install.sh in a home folder that is made for it, with stand-ins for everything that reaches the machine. The real
# home, the real session and the network are not there while it runs. Needs bubblewrap, fontconfig, jq, python and lua.
# shellcheck disable=SC2012,SC2016,SC2329
set -uo pipefail
repo=$(realpath "$(dirname "$0")/..")

if [[ ${1:-} != inside ]]; then
  box=$(mktemp -d) || exit 1
  trap 'rm -rf "${box:?}"' EXIT
  mkdir "$box/arch" "$box/other"
  printf 'NAME="Some Arch"\nID=somearch\nID_LIKE="arch"\n' >"$box/arch.release"
  printf 'NAME="Fedora Linux"\nID=fedora\n' >"$box/other.release"
  bad=0
  for system in arch other; do
    bwrap --dev-bind / / --tmpfs /home --tmpfs /run/user --ro-bind "$repo" /home/repo --bind "$box/$system" /home/box \
      --ro-bind "$box/$system.release" "$(realpath /etc/os-release)" --unshare-net --unshare-pid --proc /proc --die-with-parent --chdir / \
      env -i PATH="/home/box/bin:/usr/bin" LANG=C.UTF-8 TERM=dumb /home/repo/tools/check-install.sh inside "$system" || bad=1
  done
  exit $bad
fi

box=/home/box failed=0 count=0
log=$box/log
mkdir "$box/bin" || exit 1
stand_in() { printf '#!/bin/bash\nbox=%s\necho "%s $*" >>$box/log\n%s\n' "$box" "$1" "$2" >"$box/bin/$1"; chmod +x "$box/bin/$1"; }
stand_in pacman 'case $1 in -T) shift; [[ -e $box/has ]] || { printf "%s\n" "$@"; exit 127; } ;; -Syu) touch $box/has ;; -Slq) grep -vx steam /home/repo/mine/packages.txt ;; *) exit 1 ;; esac'
stand_in sudo '[[ ! -e $box/no-password ]] && exec "$@"'
stand_in Hyprland 'echo "Hyprland $(cat $box/version 2>/dev/null || echo 0.57.2) built from branch v0"'
# In front of its answer stands a warning, unless the locale is UTF-8.
stand_in qs '[[ ${LC_ALL:-${LANG:-}} == *UTF-8 ]] || echo "  WARN: Detected locale \"C\""; case "$*" in --version) echo "Quickshell 0.3.2, distributed by nobody" ;; *list*) [[ -e $box/shell ]] && echo "[{\"pid\":77}]" ;; *kill*) rm -f $box/shell ;; *) [[ -e $box/shell ]] && echo true ;; esac'
stand_in busctl '[[ -e $box/notifier ]] && echo "PID=$(cat $box/notifier)"; [[ -e $box/shell ]] && echo PID=77'
stand_in hyprctl 'case "$*" in eval*) echo ok ;; *" keep"*) touch $box/shell ;; esac'
stand_in curl 'echo "{\"results\":[{\"name\":\"Oslo\",\"country\":\"Norway\",\"latitude\":59.913,\"longitude\":10.738}]}"'
stand_in localectl 'echo "   X11 Layout: de"; echo "  X11 Variant: nodeadkeys"'
stand_in gsettings ''
stand_in code ''
stand_in chsh ''
stand_in systemctl ''

new_home() { # <name>
  export HOME=$box/$1 XDG_RUNTIME_DIR=$box/run-$1
  mkdir "$HOME" "$XDG_RUNTIME_DIR"
  chmod 700 "$XDG_RUNTIME_DIR"
  rm -f "${box:?}/has" "${box:?}/shell" "${box:?}/notifier" "${box:?}/no-password" "${box:?}/version" "${log:?}"
}
install() { /home/repo/install.sh "$@" >"$box/out" 2>&1 </dev/null; }
said() { grep -qF -- "$1" "$box/out"; }
called() { grep -qF -- "$1" "$log"; }
# Everything in the home: kind, rights, time, checksum, target of a link.
tree() { (cd "$HOME" && find . \( -type f -printf 'f %m %t ' -exec sha256sum {} \; \) -o -printf '%y %m %p %l\n' | sort); }
is() { # <what> <command...>
  local what=$1
  shift
  count=$((count + 1))
  "$@" && return
  failed=$((failed + 1))
  echo "FAILED  $what"
  tail -15 "$box/out" | sed 's/^/        | /'
}
not() { ! "$@"; }
same() { [[ $1 == "$2" ]] || { diff <(echo "$1") <(echo "$2") | head -20; false; }; }

if [[ $2 == other ]]; then
  new_home other; before=$(tree)
  is "other system: it goes through" install --yes --themes torn
  is "other system: says what it needs" said "Hyprland 0.55 or newer"
  is "other system: links are there" test -e "$HOME/.config/quickshell/aryshell/shell.qml"
  is "other system: no package was asked for" not called sudo
  is "other system: uninstall" install --uninstall --yes
  is "other system: the home is as it was" same "$before" "$(tree)"
  echo "other system: $((count - failed)) of $count"
  exit $((failed > 0))
fi

# ---- nothing there yet
new_home fresh; before=$(tree)
is "dry run" install --dry-run --yes --weather Oslo
is "dry run: changes nothing" same "$before" "$(tree)"
is "dry run: no password, no network" not grep -qE '^(sudo|curl)' "$log"
is "without a terminal it wants --yes" not install --themes inari
is "without --yes: changes nothing" same "$before" "$(tree)"
touch "$box/no-password"
is "wrong password: it fails" not install --yes
is "wrong password: changes nothing" same "$before" "$(tree)"
rm "${box:?}/no-password"
is "fresh" install --yes --themes closedown,menu --weather Oslo
is "fresh: packages in one step" called "sudo pacman -Syu --needed --noconfirm hyprland quickshell"
is "fresh: a config that Lua can read" luac -p "$HOME/.config/hypr/hyprland.lua"
is "fresh: it loads the shell" grep -qx 'require("aryshell.init")' "$HOME/.config/hypr/hyprland.lua"
is "fresh: the keyboard of the machine" grep -q 'kb_layout = "de", kb_variant = "nodeadkeys"' "$HOME/.config/hypr/hyprland.lua"
is "fresh: on at the next login" grep -qx on "$HOME/.local/state/aryshell/mode"
is "fresh: the first theme is on" same closedown "$(jq -r .theme "$HOME/.local/state/aryshell/state.json")"
is "fresh: no song goes anywhere unasked" same off "$(cat "$HOME/.local/state/aryshell/lyrics")"
is "fresh: the place" same $'59.9 10.7\nOslo' "$(cat "$HOME/.local/state/aryshell/place")"
share=$HOME/.local/share/aryshell
is "fresh: a picture in a folder" cmp "$share/menu/previews/makima.jpg" /home/repo/wallpapers/others/menu/previews/makima.jpg
is "fresh: the pictures of a theme" same "" "$(cd /home/repo/wallpapers/others/closedown && find . -type f ! -name '*.md' ! -exec test -e "$share/closedown/{}" \; -print)"
is "fresh: only the preview of a theme that was not chosen" same preview.jpg "$(ls "$share/inari")"
is "fresh: all previews" same "$(ls -d /home/repo/shell/themes/*/ | wc -l)" "$(ls "$share"/*/preview.jpg | wc -l)"
is "fresh: no README among them" same "" "$(find "$share" -name '*.md')"
after=$(tree)
is "again" install --yes --themes closedown,menu
is "again: changes nothing" same "$after" "$(tree)"
is "again, another theme, no weather, and the words of songs" install --yes --themes torn --wallpapers own --weather off --lyrics yes
is "again: the words are on" same on "$(cat "$HOME/.local/state/aryshell/lyrics")"
is "again: says who gets the title" said lrclib.net
is "again: that theme is on" same torn "$(jq -r .theme "$HOME/.local/state/aryshell/state.json")"
after=$(tree)
is "uninstall, dry" install --uninstall --dry-run
is "uninstall, dry: changes nothing" same "$after" "$(tree)"
is "uninstall" install --uninstall --yes
is "uninstall: the home is as it was" same "$before" "$(tree)"

# ---- a config of their own, other things in the way, and a space in the path
new_home "my home"; touch "$box/has"
mkdir -p "$HOME"/{.config/{hypr,quickshell/aryshell,kitty},dots,.local/share/aryshell/inari}
printf 'hl.config({ general = { border_size = 7 } })\n-- no newline at the end' >"$HOME/dots/hyprland.lua"
chmod 640 "$HOME/dots/hyprland.lua"
ln -s ../../dots/hyprland.lua "$HOME/.config/hypr/hyprland.lua"
ln -s /nowhere "$HOME/.config/hypr/aryshell"
echo theirs >"$HOME/.config/quickshell/aryshell/shell.qml"
echo mine >"$HOME/.local/share/aryshell/inari/inari.jpg"
echo 'font_size 12' >"$HOME/.config/kitty/kitty.conf"
before=$(tree)
is "own config" install --yes --themes inari --switch-on no
is "own config: no packages needed, no password" not called sudo
is "own config: it stays a link" test -L "$HOME/.config/hypr/hyprland.lua"
is "own config: their part is untouched" grep -q "border_size = 7" "$HOME/dots/hyprland.lua"
is "own config: Lua can read it" luac -p "$HOME/dots/hyprland.lua"
is "own config: ours comes last" same "-- aryshell:end" "$(tail -1 "$HOME/dots/hyprland.lua")"
is "own config: their folder is in the backup" grep -rqx theirs "$HOME/.local/state/aryshell/backup"
is "own config: a picture of theirs stays" same mine "$(cat "$HOME/.local/share/aryshell/inari/inari.jpg")"
is "own config: not switched on" not test -e "$HOME/.local/state/aryshell/mode"
is "own config: says how" said "shell on"
cat >"$box/commands.lua" <<'END'
-- Loads hypr/init.lua without Hyprland and prints each command of ours that it would start.
local function any() return setmetatable({}, { __index = function() return any() end, __call = function() return any() end }) end
local function show(command) if command:find("bin/aryshell", 1, true) then print(command) end return any() end
hl = setmetatable({}, { __index = function() return any() end })
hl.exec_cmd, hl.dsp = show, setmetatable({ exec_cmd = show }, { __index = function() return any() end })
hl.on = function(event, run) if event == "hyprland.start" then run() end end
hl.get_current_submap = function() return "" end
hl.get_windows, hl.get_workspaces = function() return {} end, function() return {} end
package.path = os.getenv("HOME") .. "/.config/hypr/?.lua;" .. package.path
require("aryshell.init")
END
echo on >"$HOME/.local/state/aryshell/mode"
is "a space in the path: Hyprland gets its commands" same 10 "$(lua "$box/commands.lua" 2>"$box/out" | wc -l)"
is "a space in the path: a shell finds aryshell in each" same "" "$(lua "$box/commands.lua" | while read -r command; do (eval "set -- $command"; [[ -x $1 && $# -ge 2 ]]) || echo "$command"; done)"
rm "$HOME/.local/state/aryshell/mode"
after=$(tree)
is "own config, again" install --yes --themes inari
is "own config, again: changes nothing" same "$after" "$(tree)"
is "own config, uninstall" install --uninstall --yes
is "own config, uninstall: the home is as it was" same "$before" "$(tree)"
install --yes --themes inari --switch-on no
echo 'hl.config({ misc = { vrr = 1 } })' >>"$HOME/dots/hyprland.lua"
mkdir -p "$HOME"/.local/state/aryshell/code/{folders,logs}; echo '{"files":[{"draft":{"lines":["not saved"]}}]}' >"$HOME/.local/state/aryshell/code/folders/a.json"
is "changed since, uninstall" install --uninstall --yes
is "the editor: what was never saved stays, the rest goes" same "folders a.json" "$(cd "$HOME/.local/state/aryshell/code" && echo $(ls) $(ls folders))"
is "changed since: only our lines go" same "$(printf 'hl.config({ general = { border_size = 7 } })\n-- no newline at the end\nhl.config({ misc = { vrr = 1 } })')" "$(cat "$HOME/dots/hyprland.lua")"

# ---- in a running Hyprland, with a space in the path and a locale that is not UTF-8
new_home "live home"; export LANG=C; touch "$box/has"; export HYPRLAND_INSTANCE_SIGNATURE=stand-in
mkdir -p "$HOME"/.config/{hypr,kitty,fish}
echo 'hl.config({})' >"$HOME/.config/hypr/hyprland.lua"
echo 'font_size 12' >"$HOME/.config/kitty/kitty.conf"
before=$(tree)
sleep 300 & other=$!
echo $other >"$box/notifier"
is "live: not beside another notification program" not install --yes --switch-on yes
is "live: says which one" said "sleep shows the notifications now"
is "live: changes nothing" same "$before" "$(tree)"
kill $other; rm "${box:?}/notifier"
is "live" install --yes --themes manga --wallpapers own
is "live: the shell is on" test -e "$box/shell"
is "live: the terminal follows" grep -q aryshell:begin "$HOME/.config/kitty/kitty.conf"
is "live: the prompt too, from a file that is there" test -f "$(eval "set -- $(grep ^source "$HOME/.config/fish/config.fish")"; echo "$2")"
# fontconfig sees changes of a folder by the second: a program that looks between off and on must not hide the fonts for good.
aryshell=$HOME/.local/bin/aryshell hidden=0
export XDG_CACHE_HOME=$box/cache
for _ in 1 2 3 4; do
  "$aryshell" apps off >/dev/null; fc-match x >/dev/null; "$aryshell" apps on >/dev/null
  [[ $(fc-match -f '%{family}' 'Menu Lean') == 'Menu Lean' ]] || hidden=$((hidden + 1))
done
is "live: the fonts of the themes are found each time they come back" same 0 $hidden
unset XDG_CACHE_HOME
is "live: own wallpapers, so none are copied" not test -e "$HOME/.local/share/aryshell/manga"
is "live, uninstall" install --uninstall --yes
is "live, uninstall: the shell is off" not test -e "$box/shell"
# The shell keeps the choices in its state folder; the rest is as before.
is "live, uninstall: the home is as it was" same "$(grep -v ' \./\.local' <<<"$before")" "$(tree | grep -v ' \./\.local')"
is "live, uninstall: nothing of ours in the data folder" same "" "$(find "$HOME" -path '*/share/*aryshell*')"
unset HYPRLAND_INSTANCE_SIGNATURE; export LANG=C.UTF-8

# ---- an old config
new_home old; echo 0.56.1 >"$box/version"
mkdir -p "$HOME/.config/hypr"; echo 'bind = SUPER, Q, exec, kitty' >"$HOME/.config/hypr/hyprland.conf"
before=$(tree)
is "old config: cannot be switched on" not install --yes --switch-on yes
is "old config: changes nothing then" same "$before" "$(tree)"
is "old config" install --yes --themes obi --wallpapers own
is "old config: warns before the update" said CAREFUL
is "old config: no hyprland.lua that would hide it" not test -e "$HOME/.config/hypr/hyprland.lua"
is "old config: the end says what comes first" said '"This needs your hand"'
is "old config: not switched on" not test -e "$HOME/.local/state/aryshell/mode"
is "old config: no pictures, and no previews" not test -e "$HOME/.local/share/aryshell"
is "old config, uninstall" install --uninstall --yes
is "old config, uninstall: the home is as it was" same "$before" "$(tree)"

# ---- a config that ends with a return
new_home return; touch "$box/has"; mkdir -p "$HOME/.config/hypr"; echo 'return {}' >"$HOME/.config/hypr/hyprland.lua"
is "ends with return" install --yes --themes obi
is "ends with return: left alone" same "return {}" "$(cat "$HOME/.config/hypr/hyprland.lua")"

# ---- somebody at the keyboard: two tries for the themes, a town, no words of songs, no pictures, no switch, yes
new_home asked; touch "$box/has"
printf '%s\n' nonsense '7 menu' Oslo '' own no yes | script -qec /home/repo/install.sh /dev/null >"$box/out" 2>&1
is "asked: the first one named is on" same inari "$(jq -r .theme "$HOME/.local/state/aryshell/state.json")"
is "asked: the town" test -s "$HOME/.local/state/aryshell/place"
is "asked: enter means no words of songs" same off "$(cat "$HOME/.local/state/aryshell/lyrics")"
is "asked: no switch" not test -e "$HOME/.local/state/aryshell/mode"
before=$(tree)
printf '%s\n' '' '' '' '' no | script -qec "/home/repo/install.sh --themes menu" /dev/null >"$box/out" 2>&1
is "asked, no: says so" said "Stopped, nothing was changed."
is "asked, no: changes nothing" same "$before" "$(tree)"

# ---- mine/restore.sh: the whole desktop of the owner
new_home mine; mkdir -p "$HOME/.config/hypr"; echo '-- from before' >"$HOME/.config/hypr/hyprland.lua"; before=$(tree)
mine() { /home/repo/mine/restore.sh "$@" >"$box/out" 2>&1; }
is "mine, dry run" mine --dry-run
is "mine, dry run: changes nothing" same "$before" "$(tree)"
is "mine, no: stops" not mine <<<no
is "mine, no: changes nothing" same "$before" "$(tree)"
is "mine: it goes through" mine <<<yes
is "mine: a package that pacman does not know is named" said "left out: steam"
is "mine: and not asked for" not grep -q 'pacman -Syu.* steam' "$log"
is "mine: the others are" grep -q 'pacman -Syu.* bitwarden' "$log"
is "mine: the settings are there" grep -q 'MONITOR1' "$HOME/.config/hypr/config/monitors.lua"
is "mine: with aryshell in it, once" same 1 "$(grep -c "aryshell\.init" "$HOME/.config/hypr/hyprland.lua")"
is "mine: the file from before is kept" grep -rqx -- '-- from before' "$HOME/.local/state/aryshell/backup"
is "mine: no mark is left" not grep -rq '@HOME@' "$HOME/.config"
is "mine: the theme" same "$(jq -c '[.theme, .mix]' /home/repo/mine/state.json)" "$(jq -c '[.theme, .mix]' "$HOME/.local/state/aryshell/state.json")"
is "mine: on at the next login" same on "$(cat "$HOME/.local/state/aryshell/mode")"
is "mine: Neovim" test -e "$HOME/.config/nvim/init.lua"
is "mine: every extension" same "$(wc -l </home/repo/mine/extensions.txt)" "$(grep -c 'code --install-extension' "$log")"
before=$(tree)
is "mine, again" mine <<<yes
is "mine, again: changes nothing" same "$before" "$(tree)"

echo "arch: $((count - failed)) of $count"
exit $((failed > 0))
