#!/usr/bin/env bash
# Writes the setup of this computer into this folder, so that restore.sh can bring it back. Run it after you changed
# something, look at `git diff`, and commit. It takes only what is named below: no logins, keys, history or calendar.
set -euo pipefail
mine=$(dirname "$(realpath "$0")")
config=${XDG_CONFIG_HOME:-$HOME/.config}
files=(
  hypr/hyprland.lua hypr/xdph.conf hypr/config/{animations,autostart,binds,colors,decorations,environment,inputs,misc,monitors,variables,windowrules,workspaces}.lua
  uwsm/env fish/{config.fish,fish_variables} kitty/kitty.conf alacritty/alacritty.toml btop/btop.conf micro/settings.json
  gtk-3.0/settings.ini qt6ct/qt6ct.conf dolphinrc mimeapps.list user-dirs.dirs noctalia/config.toml
  "Code - OSS/User/settings.json" "Code - OSS/User/keybindings.json"
)

new=$(mktemp -d)
trap 'rm -rf "${new:?}"' EXIT
for f in "${files[@]}"; do
  [[ -f $config/$f ]] || { echo "not here, left out: $f" >&2; continue; }
  mkdir -p "$new/config/$(dirname "$f")"
  # The lines between the marks are written by aryshell itself. The home folder has another name on another computer.
  sed "/aryshell:begin/,/aryshell:end/d; s|$HOME|@HOME@|g" "$config/$f" >"$new/config/$f"
done
jq '{theme, look, sun, wallpaper, mix, hidden, off, motion, face, rotate, work, rest, sounds, hours, week, dates, terminal}
  | with_entries(select(.value != null))' "${XDG_STATE_HOME:-$HOME/.local/state}/aryshell/state.json" >"$new/state.json"
pacman -Qqen >"$new/packages.txt"
code --list-extensions | grep -v '^aryshell\.' >"$new/extensions.txt"

# A name, a mail address or a key does not belong in a public folder.
if grep -rnIE "\b$(id -un)\b|\b$(uname -n)\b|[[:alnum:]._-]+@[[:alnum:]-]+\.[a-z]{2,}|BEGIN [A-Z ]*PRIVATE KEY|(token|password|secret|api_?key)[\"' ]*[:=]" "$new"; then
  echo "These lines look private, so nothing was written." >&2
  exit 1
fi
rm -rf "${mine:?}/config"
cp -r "$new"/. "$mine/"
echo "Written to $mine. Look at it with: git diff"
