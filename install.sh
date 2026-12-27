#!/usr/bin/env bash
# Sets up aryshell. It asks a few questions, shows everything it will do, and starts after one yes.
#
#   ./install.sh                        ask, show, do
#   ./install.sh --dry-run              ask and show, change nothing
#   ./install.sh --yes                  no questions: what is not named below is as in [brackets]
#   ./install.sh --uninstall            take back what it did and restore the backups
#   ./install.sh --login                the login screen looks like your theme too; --login-off brings back the old one
#
#   --themes menu,ink                   which themes; the first one is the one that is on [all]
#   --weather "Oslo"                    the town for the weather, or off [off]
#   --lyrics yes|no                   the words of the song that plays: lrclib.net gets its title and artist [no]
#   --wallpapers all|original|own       all that come with the themes, only the original ones, or none [all]
#   --switch-on yes|no                  switch the desktop over at the end
#                                       [yes in a running Hyprland with a Lua config, or when there is no config yet]
set -euo pipefail

repo=$(dirname "$(realpath "$0")")
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}/aryshell
state=${XDG_STATE_HOME:-$HOME/.local/state}/aryshell
lua=$config/hypr/hyprland.lua
installed=$state/installed      # what was done, a line each: kind, path, and what is needed to take it back
backup=$state/backup/$(date +%F_%H-%M-%S)

die() { echo "$*" >&2; exit 1; }
title() { printf '\n%s\n' "$1"; }
# A line that begins with a space is a command to copy, so it is not wrapped.
line() { if [[ $1 == ' '* ]]; then printf '  %s\n' "$1"; else printf '%s\n' "$*" | fold -s -w 110 | sed '1s/^/  /;2,$s/^/      /'; fi; }

# ---- the words after ./install.sh

case ${1:-} in --login | --login-off) exec "$repo/greeter/install.sh" "$@" ;; esac

themes='' weather='' lyrics='' wallpapers='' switch='' yes='' dry='' uninstall=''
while (($#)); do
  case $1 in
  --themes | --weather | --lyrics | --wallpapers | --switch-on)
    [[ ${2:-} && $2 != --* ]] || die "$1 needs a word after it; ./install.sh --help"
    case $1 in --themes) themes=$2 ;; --weather) weather=$2 ;; --lyrics) lyrics=$2 ;; --wallpapers) wallpapers=$2 ;; *) switch=$2 ;; esac
    shift
    ;;
  --yes) yes=1 ;;
  --dry-run) dry=1 ;;
  --uninstall) uninstall=1 ;;
  -h | --help) sed -n '2,/^set /{/^set /d;s/^# \{0,1\}//p}' "$0"; exit ;;
  *) die "$1 is not known; ./install.sh --help" ;;
  esac
  shift
done
[[ $wallpapers =~ ^(all|original|own|)$ ]] || die "--wallpapers all, original or own"
[[ $lyrics =~ ^(yes|no|)$ ]] || die "--lyrics yes or no"
[[ $switch =~ ^(yes|no|)$ ]] || die "--switch-on yes or no"
((EUID)) || die "Please run this as yourself, not as root. Only pacman needs the password, and sudo asks for it then."
ask=''
[[ ! -t 0 || $yes ]] || ask=1

# ---- doing, and noting how to take it back

# Every step runs twice. The first time `doing` is empty and it only says what it would do, so what is shown is what is done.
doing='' steps=0
tell() { steps=$((steps + 1)); line "$*"; }
note() { (IFS=$'\t'; printf '%s\n' "$*") >>"$installed"; }
sum() { sha256sum <"$1" | cut -d' ' -f1; }

# The folders above a file. New ones are noted.
folders() {
  local folder=${1%/*} new=()
  while [[ ! -d $folder ]]; do new=("$folder" "${new[@]}"); folder=${folder%/*}; done
  mkdir -p "${1%/*}"
  for folder in "${new[@]}"; do note folder "$folder"; done
}

link() { # <path> <target>
  local old there=''
  old=$(readlink "$1" || true)
  [[ $old != "$2" ]] || return 0
  [[ ! -e $1 && ! -L $1 ]] || there=1
  [[ $doing ]] || { tell "link  $1  to  $2${there:+  (what is there now goes to the backup)}"; return 0; }
  folders "$1"
  if [[ $old ]] && grep -Fxqs "link"$'\t'"$1"$'\t'"$old" "$installed"; then rm "$1"      # ours, from when this folder was somewhere else
  elif [[ $there ]]; then
    mkdir -p "$backup${1%/*}"
    mv "$1" "$backup$1"
    note moved "$1" "$backup$1"
  fi
  ln -s "$2" "$1"
  note link "$1" "$2"
}

# Runs a command that writes one file, after keeping the file as it was.
change() { # <path> <command...>
  local path=$1 copy=''
  shift
  folders "$path"
  if [[ -e $path ]]; then copy=$backup$path; mkdir -p "${copy%/*}"; cp -Lp "$path" "$copy"; fi
  "$@" || return 1
  if [[ ! $copy ]]; then note file "$path" "$(sum "$path")"
  elif ! cmp -s "$copy" "$path"; then note edited "$path" "$(sum "$path")" "$copy"; fi
}
write() { printf '%s\n' "$2" >"$1"; }

# ---- what is here

packages() { sed 's/ *#.*//;/^$/d' "$repo/packages/arch.txt"; }
version() { "$1" --version 2>/dev/null | grep -iE '^(hyprland|quickshell) ' | grep -oE '[0-9]+\.[0-9.]+' | head -1; }
older() { local have; have=$(version "$1") || return 1; [[ $(printf '%s\n' "$have" "$2" | sort -V | head -1) != "$2" ]]; }

arch=''
# shellcheck disable=SC1091
if (. /etc/os-release && [[ " ${ID:-} ${ID_LIKE:-} " == *" arch "* ]]) 2>/dev/null && command -v pacman >/dev/null; then arch=1; fi

missing=()
find_missing() {
  local i
  mapfile -t missing < <(packages | xargs pacman -T || true)
  ! older Hyprland 0.55 || missing+=(hyprland)
  ! older qs 0.3 || missing+=(quickshell)
  # This one cannot stand beside PulseAudio, and nobody loses their sound server here.
  if pacman -Qq pulseaudio >/dev/null 2>&1; then for i in "${!missing[@]}"; do [[ ${missing[i]} != pipewire-pulse ]] || unset "missing[i]"; done; fi
}
if [[ $arch ]]; then find_missing
else
  for c in Hyprland hyprctl qs jq python3 perl curl grim slurp hyprpicker gpu-screen-recorder tesseract wl-copy notify-send xdg-open \
    busctl gdbus gsettings systemd-inhibit flock setpriv pgrep kitty fastfetch; do command -v "$c" >/dev/null || missing+=("$c"); done
fi

# The order and names of the themes, from their own files. With sed, because jq may not be here yet.
word() { sed -n "s/.*\"$2\": \"\([^\"]*\)\".*/\1/p" "$repo/shell/themes/$1/theme.json" | head -1; }
mapfile -t all < <(for f in "$repo"/shell/themes/*/theme.json; do
  id=${f%/theme.json}
  echo "$(sed -n 's/.*"order": \([0-9]*\).*/\1/p' "$f" | head -1) ${id##*/}"
done | sort -n | cut -d' ' -f2)

place=$(cat "$state/place" 2>/dev/null || true)
lyrics_before=$(cat "$state/lyrics" 2>/dev/null || true)
mode=$(cat "$state/mode" 2>/dev/null || true)
theme_before=$(sed -n 's/.*"theme": *"\([a-z0-9-]*\)".*/\1/p' "$state/state.json" 2>/dev/null | head -1 || true)

# ---- the Hyprland config

# Hyprland reads the first hyprland.lua it finds. Up to 0.56 it read a hyprland.conf where there was none. Since 0.57 it does
# not read that any more, and writes a hyprland.lua of its own.
ours='require("aryshell.init")'
block="-- aryshell:begin
$ours
-- aryshell:end"
hypr=own by_hand=()
if [[ ${HYPRLAND_CONFIG:-} && $(realpath -m "$HYPRLAND_CONFIG") != "$(realpath -m "$lua")" ]]; then
  hypr=hand
  by_hand=("HYPRLAND_CONFIG names another file, $HYPRLAND_CONFIG, so no Hyprland config is changed. Put this line at the end of yours:"
    "    package.path = \"$config/hypr/?.lua;\" .. package.path; $ours")
elif [[ -L $lua && ! -e $lua ]]; then
  hypr=hand
  by_hand=("$lua is a link to a file that is not there, so it is left alone. Repair it, then run this again.")
elif [[ -e $lua ]]; then
  if grep -qE '^[[:space:]]*require *\(?["'\'']aryshell\.init' "$lua"; then hypr=right
  elif [[ ! -w $lua ]]; then
    hypr=hand
    by_hand=("$lua cannot be written, so it is left alone. Put this line at its end:" "    $ours")
  elif command -v luac >/dev/null && ! { cat "$lua"; printf '\n%s\n' "$block"; } | luac -p - 2>/dev/null; then
    hypr=hand
    by_hand=("$lua has an error in it, or ends with a return, so nothing can be added at its end. It is left alone. Put this line after your own settings:" "    $ours")
  fi
elif [[ -e $config/hypr/hyprland.conf || -L $config/hypr/hyprland.conf ]]; then
  hypr=old
  by_hand=("You have a hyprland.conf and no hyprland.lua. aryshell needs the Lua config. Nothing can translate yours safely, so it is left alone and no hyprland.lua is written."
    "Hyprland 0.57 and newer do not read hyprland.conf at all: they start with a config of their own. 0.55 and 0.56 read it only while there is no hyprland.lua."
    "Write your settings into $lua (https://wiki.hypr.land/configuring/), then run this again. Or begin with the small config from here, then run this again:"
    "    cp \"$repo/hypr/starter.lua\" \"$lua\"")
else
  hypr=fresh
  IFS=: read -ra system <<<"${XDG_CONFIG_DIRS:-/etc/xdg}"
  for folder in "${system[@]}"; do
    [[ -e $folder/hypr/hyprland.lua ]] || continue
    hypr=hand
    by_hand=("Your system brings a Hyprland config, $folder/hypr/hyprland.lua, and one in your home would hide it. Copy it, then run this again:"
      "    mkdir -p \"$config/hypr\" && cp \"$folder/hypr/hyprland.lua\" \"$lua\"")
    break
  done
fi

# ---- can the desktop be switched over?

stop=()
if ((${#by_hand[@]})); then stop+=("The Hyprland config needs your hand first, see above."); fi
[[ ! -e $config/quickshell/shell.qml ]] ||
  stop+=("While $config/quickshell/shell.qml is there, Quickshell sees no other config. Move it into a folder of its own, such as $config/quickshell/mine/, and start it with: qs -c mine")
live=''
[[ ! ${HYPRLAND_INSTANCE_SIGNATURE:-} || $(hyprctl eval 'local _' 2>/dev/null || true) != ok ]] || live=1
if [[ $live && $mode != on ]]; then
  pid=$(busctl --user status org.freedesktop.Notifications 2>/dev/null | sed -n 's/^PID=//p' || true)
  who=$(ps -o comm= -p "${pid:-0}" 2>/dev/null || true)
  [[ $who =~ ^(|noctalia|qs|quickshell)$ ]] || stop+=("$who shows the notifications now, and only one program can. Take it out of whatever starts it, and stop it.")
fi
[[ $switch != yes || ${#stop[@]} == 0 ]] || die "It cannot be switched on. ${stop[*]}${by_hand[*]:+ ${by_hand[*]}}"

# ---- the questions

reply=''
question() { # <text> <what enter means>
  read -rp "  $1 [$2]: " reply || die "Stopped, nothing was changed."
  reply=${reply:-$2}
}
pick() { # <numbers or names>: the themes, into `picked`
  local w id t
  picked=()
  [[ $1 != all ]] || { picked=("${all[@]}"); return; }
  for w in ${1//,/ }; do
    id=''
    if [[ $w =~ ^[1-9][0-9]?$ ]]; then id=${all[w - 1]:-}; else for t in "${all[@]}"; do [[ $t != "$w" ]] || id=$t; done; fi
    [[ $id ]] || { echo "There is no theme $w. There are: ${all[*]}" >&2; return 1; }
    [[ " ${picked[*]} " == *" $id "* ]] || picked+=("$id")
  done
  ((${#picked[@]}))
}

if [[ ! $uninstall ]]; then
  echo "aryshell: ${#all[@]} desktop themes for Hyprland. First what you want, then a list of everything that will be done, then one yes."
  first=''      # the theme to put on. One that is on already stays, unless themes were named this time.
  if [[ $themes ]]; then pick "$themes" || exit 1; first=${picked[0]}
  elif [[ $ask ]]; then
    title "Themes"
    for i in "${!all[@]}"; do printf '  %2d  %-10s %-14s %s\n' $((i + 1)) "${all[i]}" "$(word "${all[i]}" name)" "$(word "${all[i]}" line)"; done
    until question "Which ones? Numbers or names, and the first is the one that is on" all; pick "$reply"; do :; done
    [[ $reply == all && $theme_before ]] || first=${picked[0]}
  else
    picked=("${all[@]}")
    [[ $theme_before ]] || first=${picked[0]}
  fi

  if [[ ! $weather && $ask ]]; then
    title "Weather on the desktop"
    line "The name of your town goes to open-meteo.com once. After that they get the place, to about 11 km, whenever the weather is asked for."
    question "A town, or off" "$([[ $place ]] && echo "as it is" || echo off)"
    [[ $reply == "as it is" ]] || weather=$reply
  fi
  if [[ ! $lyrics ]]; then
    [[ $lyrics_before == on ]] && lyrics=yes || lyrics=no
    if [[ $ask ]]; then
      title "Words of the song that plays"
      line "For these the title and the artist of each song go to lrclib.net."
      until question "Show them, yes or no" "$lyrics"; [[ $reply =~ ^(yes|no|y|n)$ ]]; do :; done
      [[ $reply == y* ]] && lyrics=yes || lyrics=no
    fi
  fi
  if [[ ! $wallpapers && $ask ]]; then
    title "Wallpapers"
    line "all: every picture that comes with your themes"
    line "original: only those made for aryshell. The others are by other artists"
    line "own: none. You put your own into $data/<theme>/"
    until question "Which" all; [[ $reply =~ ^(all|original|own)$ ]]; do :; done
    wallpapers=$reply
  fi
  : "${wallpapers:=all}"
  if [[ $mode == on || ${#stop[@]} != 0 ]]; then switch=no
  elif [[ ! $switch ]]; then
    [[ $live || $hypr == fresh ]] && switch=yes || switch=no
    if [[ $ask ]]; then
      title "Switch it on"
      line "Bar, notifications, launcher and lock screen come from aryshell then, and terminal, files, editor and other programs take the look of the theme."
      if [[ $live ]]; then line "This happens at the end."; else line "You are not in a Hyprland with a Lua config now, so this happens at your next login to Hyprland."; fi
      until question "Switch it on, yes or no" "$switch"; [[ $reply =~ ^(yes|no|y|n)$ ]]; do :; done
      [[ $reply == y* ]] && switch=yes || switch=no
    fi
  fi
fi

# ---- the steps

# What `aryshell apps on` changes, see tools/apps.py. It keeps backups of its own, and `apps off` puts them back.
programs() {
  local f
  for f in kitty/kitty.conf fish/config.fish; do [[ ! -d $config/${f%/*} && $hypr/$f != fresh/kitty/kitty.conf ]] || line "- a block in  $config/$f"; done
  line "- a block in  $config/gtk-4.0/gtk.css"
  for f in "Code - OSS" VSCodium Code; do [[ ! -d $config/$f/User ]] || line "- a block in  $config/$f/User/settings.json, and an extension with the colours"; done
  for f in btop/btop.conf alacritty/alacritty.toml; do [[ ! -e $config/$f ]] || line "- the colours in  $config/$f"; done
  ! command -v qt6ct >/dev/null || line "- colours, icons and font in  $config/qt6ct/qt6ct.conf"
  ! command -v dolphin >/dev/null || line "- font, sizes and view in  $config/dolphinrc"
  line "- colours and icons in  $config/kdeglobals, the cursor in  $HOME/.icons/default/index.theme"
  line "- links named after aryshell in  ${data%/*}  (icons, themes, fonts, color-schemes), and  $config/fastfetch/config.jsonc  if you have none"
  line "- the GTK settings for theme, icons, cursor, font and light or dark"
}

# `apps off` leaves the folders it made. Those that are not there yet are noted, so that they go again when they are empty.
program_folders() {
  local folder share=${data%/*}
  for folder in "$config"/{gtk-4.0,qt6ct,btop/themes,fastfetch} "$HOME"/.icons{,/default} "$share" "$share"/{aryshell,icons,themes,fonts,color-schemes}; do
    [[ -d $folder ]] || note folder "$folder"
  done
}

# The switcher shows the preview of a theme that was never on, so those come for all themes. Null after each name.
wanted_pictures() {
  local theme set
  [[ $wallpapers != own && -d $repo/wallpapers ]] || return 0
  for theme in "${picked[@]}"; do
    for set in original others; do
      [[ $set == original || $wallpapers == all ]] && [[ -d $repo/wallpapers/$set/$theme ]] || continue
      find "$repo/wallpapers/$set/$theme" -type f ! -name 'preview.*' \( -name '*.png' -o -name '*.jpg' -o -name '*.jpeg' -o -name '*.webp' \) -print0 | sort -z
    done
  done
  [[ $wallpapers != all ]] || find "$repo/wallpapers/others" -mindepth 2 -maxdepth 2 -name preview.jpg -print0 | sort -z
}
pictures() {
  local from to theme previews=0
  local -A count=()
  while IFS= read -r -d '' from; do
    to=$data/${from#"$repo"/wallpapers/*/}
    [[ ! -e $to && ! -L $to ]] || continue      # never over a picture that is there
    if [[ $doing ]]; then change "$to" cp "$from" "$to"
    else
      theme=${to#"$data/"}
      theme=${theme%%/*}
      if [[ " ${picked[*]} " == *" $theme "* ]]; then count[$theme]=$((${count[$theme]:-0} + 1)); else previews=$((previews + 1)); fi
    fi
  done < <(wanted_pictures)
  for theme in "${picked[@]}"; do [[ ! ${count[$theme]:-} ]] || tell "copy  ${count[$theme]} picture$( ((count[$theme] == 1)) || echo s)  to  $data/$theme/"; done
  ((!previews)) || tell "copy  $previews previews of the other themes, for the theme switcher, to  $data/<theme>/preview.jpg"
}

put_theme() {
  local new
  [[ $first && $first != "$theme_before" ]] || return 0
  [[ $doing ]] || { tell "choose the theme \"$(word "$first" name)\"  in  $state/state.json"; return 0; }
  if [[ -s $state/state.json ]]; then
    new=$(jq --arg t "$first" '.theme = $t' "$state/state.json") || { echo "The theme could not be set. Later: aryshell theme $first" >&2; return 0; }
  else new="{ \"theme\": \"$first\" }"; fi
  change "$state/state.json" write "$state/state.json" "$new"
}

add_block() { [[ -z $(tail -c1 "$lua") ]] || echo >>"$lua"; printf '%s\n' "$block" >>"$lua"; }
starter() {      # with the keyboard of this machine, or the password would be typed on another one
  local layout variant
  layout=$(localectl status 2>/dev/null | sed -n 's/.*X11 Layout: \([a-z,]*\)$/\1/p' || true)
  variant=$(localectl status 2>/dev/null | sed -n 's/.*X11 Variant: \([A-Za-z0-9_,-]*\)$/\1/p' || true)
  sed "s/kb_layout = \"us\", kb_variant = \"\"/kb_layout = \"${layout:-us}\", kb_variant = \"$variant\"/" "$repo/hypr/starter.lua" >"$lua"
}
hyprland() {
  local l
  case $hypr in
  own)
    [[ $doing ]] || { tell "add at the end of  $lua:"; mapfile -t l <<<"$block"; printf '          %s\n' "${l[@]}"; return 0; }
    change "$lua" add_block
    ;;
  fresh)
    [[ $doing ]] || { tell "write  $lua, a small config, because there is none. Super+Return opens a terminal, Super+Q closes a window, Super+Shift+E logs out."; return 0; }
    change "$lua" starter
    ;;
  esac
}

town() {
  [[ $weather && $weather != off || $weather == off && $place ]] || return 0
  if [[ $weather == off ]]; then
    [[ $doing ]] || { tell "weather off: empty  $state/place"; return 0; }
    change "$state/place" write "$state/place" ''
  else
    [[ $doing ]] || { tell "ask open-meteo.com where \"$weather\" is, and keep the place in  $state/place"; return 0; }
    XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$UID} change "$state/place" "$repo/bin/aryshell" weather "$weather" ||
      echo "No weather for now. Later: aryshell weather <town>" >&2
  fi
}

# The shell asks for the words as long as this file does not say off.
words() {
  local want=off
  [[ $lyrics != yes ]] || want=on
  [[ $want != "$lyrics_before" ]] || return 0
  [[ $doing ]] || { tell "set the words of songs to $want: $([[ $want == on ]] && echo "title and artist go" || echo "nothing goes") to lrclib.net. The setting is in  $state/lyrics"; return 0; }
  XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$UID} change "$state/lyrics" "$repo/bin/aryshell" lyrics "$want" >/dev/null || die "$state/lyrics could not be written. Nothing was switched on."
}

at_next_login() {
  [[ $switch == yes && ! $live ]] || return 0
  [[ $doing ]] || { tell "switch it on for your next login to Hyprland, in  $state/mode  and  $state/apps.json. The programs change then too:"; programs; return 0; }
  program_folders
  echo on >"$state/mode"
  [[ -e $state/apps.json ]] || echo '{ "follow": true }' >"$state/apps.json"
  [[ $hypr != fresh ]] || folders "$config/kitty/kitty.conf"      # kitty makes this folder when it first runs, and that is after the login
}

steps() {
  link "$config/quickshell/aryshell" "$repo/shell"
  link "$config/hypr/aryshell" "$repo/hypr"
  link "$HOME/.local/bin/aryshell" "$repo/bin/aryshell"
  link "$config/systemd/user/aryshell-lock.service" "$repo/systemd/aryshell-lock.service"
  [[ ! $doing ]] || systemctl --user daemon-reload 2>/dev/null || true
  pictures
  put_theme
  town
  words
  at_next_login
  hyprland      # last: a running Hyprland reads it at once
}

# ---- taking it back

take_back() {
  local kind path want copy now i lines pictures=0
  local -A told=()
  mapfile -t lines <"$installed"
  for ((i = ${#lines[@]} - 1; i >= 0; i--)); do
    IFS=$'\t' read -r kind path want copy <<<"${lines[i]}"
    case $kind in
    link)
      [[ $(readlink "$path" || true) == "$want" ]] || continue
      if [[ $doing ]]; then rm "$path"; else tell "remove the link  $path"; fi
      ;;
    moved)
      [[ -e $want || -L $want ]] || continue
      if [[ ! $doing ]]; then tell "put back  $path"
      elif [[ -e $path || -L $path ]]; then echo "$path is something else now. Yours from before is $want" >&2
      else mv "$want" "$path"; fi
      ;;
    file | edited)
      [[ -e $path ]] || continue
      # A file that was changed twice is put back in two steps, and told once.
      [[ $doing || ! ${told[$path]:-} ]] || continue
      told[$path]=1
      now=$(sum "$path")
      if [[ $now == "$want" && $kind == file ]]; then
        if [[ $doing ]]; then rm "$path"
        elif [[ $path == "$data"/* ]]; then pictures=$((pictures + 1))
        elif [[ $path == "$lua" ]]; then tell "remove  $path. Without one, Hyprland writes its own at the next login"
        else tell "remove  $path"; fi
      elif [[ $now == "$want" ]]; then
        if [[ $doing ]]; then cat "$copy" >"$path"; touch -r "$copy" "$path"; rm "$copy"; else tell "put back  $path"; fi
      elif grep -qs -- '^-- aryshell:begin$' "$path"; then
        if [[ $doing ]]; then sed -i --follow-symlinks '/^-- aryshell:begin$/,/^-- aryshell:end$/d' "$path"
        else tell "take our lines out of  $path. The rest stays, because it was changed since"; fi
      elif [[ ! $doing ]]; then line "leave  $path, because it was changed since"; fi
      ;;
    esac
  done
  ((!pictures)) || tell "remove the $pictures pictures that were copied to  $data"
  # What the shell made while it ran.
  local editor=code
  # Text that was never saved in the editor exists only there.
  if grep -qs '"draft"' "$state"/code/folders/*.json; then
    editor=code/logs
    [[ $doing ]] || line "leave  $state/code/folders, because it holds text that was never saved"
  fi
  for path in "$data"/{gen,current,fetch,aryshell.fish,code} "$state"/{mode,apps.json,apps.lock,"$editor"} "${XDG_CACHE_HOME:-$HOME/.cache}/aryshell/code"; do
    [[ -e $path || -L $path ]] || continue
    if [[ $doing ]]; then rm -rf -- "${path:?}"; else tell "remove  $path"; fi
  done
  [[ $doing ]] || return 0
  rm "$installed"
  [[ ! -d $state/backup ]] || find "$state/backup" -depth -type d -empty -delete
  for ((i = ${#lines[@]} - 1; i >= 0; i--)); do
    IFS=$'\t' read -r kind path _ <<<"${lines[i]}"
    [[ $kind != folder ]] || rmdir "$path" 2>/dev/null || true      # one with something in it stays
  done
}

agree() { # the one yes
  [[ ! $dry ]] || { printf '\nThis was a dry run. Nothing was changed.\n'; exit; }
  [[ ! $yes ]] || return 0
  [[ $ask ]] || die "There is no terminal to ask in. Add --yes to do this."
  echo
  read -rp "$1 Type yes: " reply || reply=''
  [[ $reply =~ ^[Yy](es)?$ ]] || die "Stopped, nothing was changed."
}

if [[ $uninstall ]]; then
  [[ -f $installed ]] || die "There is nothing to take back: $installed is not there."
  running=''
  title "This will be done:"
  if [[ $mode =~ ^(on|beside)$ ]] || grep -qs '"on": true' "$state/apps.json"; then
    running=1
    tell "switch the shell off and give every program its own files back (aryshell apps off, aryshell shell off)"
  fi
  take_back
  mapfile -t packages < <(sed -n 's/^package\t//p' "$installed" | sort -u)
  title "This stays:"
  if ((${#packages[@]})); then line "the packages. To remove those that nothing else needs:"; line "    sudo pacman -Rsu ${packages[*]}"; fi
  line "this folder, $repo"
  [[ ! -e /usr/share/aryshell-login ]] || line "the login screen. To take it back:  ./install.sh --login-off"
  line "pictures of your own in $data, and your choices and copies of program files from before in $state, if there are any"
  agree "Take all of this back?"
  if [[ $running ]]; then
    export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$UID}
    if grep -qs '"on": true' "$state/apps.json"; then
      "$repo/bin/aryshell" apps off >/dev/null || die "The programs did not get their files back, so nothing else was taken away."
    fi
    "$repo/bin/aryshell" shell off >/dev/null 2>&1 || true
  fi
  doing=1
  take_back
  systemctl --user daemon-reload 2>/dev/null || true
  echo "Done, aryshell is gone from your desktop."
  exit
fi

# ---- the list, one yes, and then all of it

if [[ ! $arch ]]; then
  title "This is not an Arch system, so no packages are installed. You need:"
  line "Hyprland 0.55 or newer with its Lua config; 0.57.2 is tested. Here: $(version Hyprland || echo none)"
  line "Quickshell 0.3 or newer with its modules for Hyprland, PipeWire, PAM, Polkit, Bluetooth, networking, notifications, MPRIS, UPower and the system tray. Here: $(version qs || echo none)"
  line "Qt 6 with QtSvg, the fonts Noto Sans CJK JP and Noto Serif CJK JP, PipeWire with WirePlumber, systemd"
  if ((${#missing[@]})); then line "These programs are missing here: ${missing[*]}"; else line "All programs it calls are here."; fi
  line "packages/arch.txt says what each one is for."
elif ((${#missing[@]})); then
  command -v sudo >/dev/null || die "Packages are missing, and sudo is not here. As root:  pacman -Syu --needed ${missing[*]}   Then run this again."
  title "First, with your password. sudo asks for it right after your yes:"
  tell "update the whole system, because Arch does not support installing without that, and install these packages:"
  line "${missing[*]}"
  if [[ $hypr == old ]] && older Hyprland 0.57; then line "CAREFUL: this brings a Hyprland that does not read your hyprland.conf any more, see below."; fi
fi

title "In your home, without a password:"
before=$steps
steps
if [[ $switch == yes && $live ]]; then
  tell "switch this desktop over (aryshell shell on, aryshell apps on). The programs:"
  programs
fi
((steps > before)) || line "nothing, everything is in place"

[[ $hypr != own || ! -e $config/hypr/hyprland.conf ]] || line "Your hyprland.conf stays as it is. Hyprland does not read it while hyprland.lua is there."
[[ -d $repo/wallpapers ]] || line "This copy has no wallpapers folder, so there are no pictures to copy. The themes draw something of their own instead."
if ((${#by_hand[@]})); then title "This needs your hand:"; for l in "${by_hand[@]}"; do line "$l"; done; fi
if ((${#stop[@]})) && [[ $mode != on ]]; then title "It is not switched on now:"; for l in "${stop[@]}"; do line "$l"; done; fi

if ((!steps)); then
  [[ ! $dry ]] || agree
  exit 0
fi
title "Good to know"
line "Files that are replaced go to  $backup  first. ./install.sh --uninstall takes everything back."
line "Keep this folder: your desktop reads the shell from it."
line "While it is on, aryshell uses these keys: Super with Tab, Space, the comma, the key left of 1, or A B C E G H I K L M N O R T V X, and Super+Shift with A B N R T X or 1 to 9. If you have something else on one of them, or on Super+W, that does not work until you switch it off."
if [[ $lyrics == yes ]]; then line "For the words of the song that plays, its title and artist go to lrclib.net. To stop that:  aryshell lyrics off"; fi
line "If you have a bar of your own, such as waybar, it keeps running beside aryshell until you take it out of your config."
systemctl is-active -q NetworkManager 2>/dev/null || line "NetworkManager does not run here, so the bar will say that there is no connection."
agree "Do all of this?"
echo

wanted=()
if [[ $arch ]] && ((${#missing[@]})); then
  wanted=("${missing[@]}")
  sudo pacman -Syu --needed --noconfirm "${wanted[@]}" || die "pacman did not finish, see above. Nothing else was changed. Run this again when that is solved."
  find_missing
  ((!${#missing[@]})) || die "Still missing or too old after the update: ${missing[*]}. Nothing else was changed."
fi
doing=1
folders "$installed"
for p in "${wanted[@]}"; do note package "$p"; done
steps
echo "Everything is in place."
[[ ! ${wanted[*]} || -d /usr/lib/modules/$(uname -r) ]] || echo "The update brought a new kernel, so restart the computer before you go on."

aryshell=$HOME/.local/bin/aryshell
[[ ":$PATH:" != *":${aryshell%/*}:"* ]] || aryshell=aryshell
if [[ $switch == yes && $live ]]; then
  program_folders
  if ! { "$repo/bin/aryshell" shell on && "$repo/bin/aryshell" apps on; }; then die "The files are in place, but it did not switch on, see above. To try again:  $aryshell shell on"; fi
elif [[ $switch == yes ]]; then
  echo "It comes on with your next login to Hyprland. From a text console that is:  start-hyprland"
elif [[ $mode == on ]]; then
  echo "A picture that is new shows when its theme comes on. For the theme that is on now:  $aryshell shell on"
else
  how="To switch it on, in a terminal inside Hyprland:"
  if ((${#by_hand[@]})); then how="It is not on yet. First do what the list says under \"This needs your hand\". After that, in a terminal inside Hyprland:"
  elif ((${#stop[@]})); then how="It is not on yet. First do what the list says under \"It is not switched on now\". After that, in a terminal inside Hyprland:"; fi
  printf '%s\n' "$how" "  $aryshell shell on" "  $aryshell apps on"
fi
echo "When it is on: Super+Space finds everything, Super and the key left of 1 changes the theme, Super+Ctrl+Alt+Backspace is the way back."
