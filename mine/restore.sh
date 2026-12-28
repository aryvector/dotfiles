#!/usr/bin/env bash
# Brings back the whole desktop of the owner of this repository on a fresh CachyOS or Arch: programs, settings, the
# extensions of the editor, aryshell and its themes. If you only want the themes, use install.sh in the folder above.
#
#   mine/restore.sh --dry-run   show what it would do
#   mine/restore.sh             do it, after one yes
#
# A file that is replaced goes to ~/.local/state/aryshell/backup first. It can run again.
set -euo pipefail
mine=$(dirname "$(realpath "$0")")
repo=$(dirname "$mine")
config=${XDG_CONFIG_HOME:-$HOME/.config}
share=${XDG_DATA_HOME:-$HOME/.local/share}
state=${XDG_STATE_HOME:-$HOME/.local/state}
backup=$state/aryshell/backup/$(date +%F_%H-%M-%S)-mine
die() { echo "$*" >&2; exit 1; }
case ${1:-} in '') dry='' ;; --dry-run) dry=1 ;; *) sed -n '2,/^set /{/^set /d;s/^# \{0,1\}//p}' "$0"; exit ;; esac
((EUID)) || die "Please run this as yourself, not as root. sudo asks for the password."
command -v pacman >/dev/null || die "This needs pacman, so CachyOS or Arch."

# What is replaced is kept.
aside() { [[ ! -e $1 && ! -L $1 ]] || { mkdir -p "$backup$(dirname "$1")"; mv "$1" "$backup$1"; }; }
link() { # <target> <path>
  [[ $(readlink "$2" || true) != "$1" ]] || return 0
  aside "$2"
  mkdir -p "$(dirname "$2")"
  ln -s "$1" "$2"
}
# A file as it belongs on this computer.
right() { sed "s|@HOME@|$HOME|g" "$1"; }

mapfile -t missing < <(xargs pacman -T <"$mine/packages.txt" || true)
mapfile -t get < <(comm -12 <(printf '%s\n' "${missing[@]}" | sort) <(pacman -Slq | sort -u))
mapfile -t gone < <(comm -23 <(printf '%s\n' "${missing[@]}" | sed '/^$/d' | sort) <(pacman -Slq | sort -u))
files=()
# Once aryshell is on, it writes into some of these files itself, and a second run would take that out again.
on=$(grep -xs on "$state/aryshell/mode" || true)
while IFS= read -r -d '' f; do
  [[ $on ]] || cmp -s <(right "$mine/config/$f") "$config/$f" || files+=("$f")
done < <(find "$mine/config" -type f -printf '%P\0' | sort -z)

echo "Packages to install: ${#get[@]}"
((!${#get[@]})) || printf '%s ' "${get[@]}" | fold -s -w 110 | sed 's/^/  /'
((!${#gone[@]})) || { echo; echo "Not in the sources of this pacman, so left out: ${gone[*]}"; }
echo; echo "Settings to write in $config: ${#files[@]}"
((!${#files[@]})) || printf '  %s\n' "${files[@]}"
[[ ! $on ]] || echo "  aryshell is on already, so your settings stay as they are. To write them, first: aryshell apps off, aryshell shell off"
echo "Then: $(wc -l <"$mine/extensions.txt") extensions for the editor, Neovim, fish as the shell, and aryshell with your choices."
[[ ! $dry ]] || { echo; echo "This was a dry run. Nothing was changed."; exit; }
read -rp "Do all of this? Type yes: " reply || reply=''
[[ $reply =~ ^[Yy](es)?$ ]] || die "Stopped, nothing was changed."

((!${#get[@]})) || sudo pacman -Syu --needed "${get[@]}" || die "pacman did not finish, see above. Nothing else was changed. Run this again when that is solved."

for f in "${files[@]}"; do
  aside "$config/$f"
  mkdir -p "$(dirname "$config/$f")"
  right "$mine/config/$f" >"$config/$f"
done
mkdir -p "$state/aryshell"
[[ -s $state/aryshell/state.json ]] || cp "$mine/state.json" "$state/aryshell/state.json"

"$repo/install.sh" --yes --wallpapers all --switch-on yes

link "$repo/apps/nvim" "$config/nvim"
mkdir -p "$share/aryshell/code" "$state/aryshell/code"
link aryshell/code "$share/nvim"
link aryshell/code "$state/nvim"

have=$(code --list-extensions 2>/dev/null || true)
while read -r e; do
  grep -qixF "$e" <<<"$have" || code --install-extension "$e" >/dev/null </dev/null || echo "The extension $e did not install." >&2
done <"$mine/extensions.txt"

for s in NetworkManager bluetooth ufw mullvad-daemon; do
  systemctl is-enabled -q "$s" 2>/dev/null || sudo systemctl enable "$s" || true
done
[[ $(getent passwd "$(id -un)" | cut -d: -f7) == */fish ]] || chsh -s /usr/bin/fish || true

cat <<END

Done. What was replaced is in $backup, if there was anything. By hand, because these ask you something:
  $repo/install.sh --login     the login screen in the look of the theme
  the strips above floating windows: see "strips" in $repo/README.md
  your logins, keys and documents. They are not in here.
Then restart the computer.
END
