#!/usr/bin/env bash
# ./install.sh --login [--yes] [--dry-run]   the login screen after a restart looks like the lock screen of your theme
# ./install.sh --login-off                   the login screen from before
# Run --login again after an update of this folder: what greetd starts is a copy, because nobody but root may change it.
set -euo pipefail
repo=$(dirname "$(dirname "$(realpath "$0")")")
state=${XDG_STATE_HOME:-$HOME/.local/state}/aryshell
pictures=${XDG_DATA_HOME:-$HOME/.local/share}/aryshell
USER=$(id -un)
here=/usr/share/aryshell-login data=/var/lib/aryshell-login
die() { echo "$*" >&2; exit 1; }
line() { printf '%s\n' "$*" | fold -s -w 110 | sed '1s/^/  /;2,$s/^/      /'; }
((EUID)) || die "Please run this as yourself, not as root. sudo asks for your password then."

# The files as they will be in /usr/share, into a folder. tools/check-login.py uses it too.
stage() {
  local new=$1 lock id set file name
  mkdir -p "$new/shell/services" "$new/pictures/aryshell"
  cp "$repo"/greeter/{start,screen,sessions,off,hyprland.lua} "$new/"
  cp "$repo"/shell/{greeter,LockScreen}.qml "$repo/shell/flood.js" "$new/shell/"
  cp "$repo/shell/services/when.js" "$new/shell/services/"      # every Lock.qml writes its time with it
  cp -r "$repo/shell/themes" "$new/shell/"
  find "$new/shell/themes" -depth -type d \( -name preview -o -name 'cursor*' -o -name fetch \) -exec rm -r {} +
  # Of the pictures in this folder those that a lock screen shows, and only if you have them: not everybody took all of them.
  for lock in "$repo"/shell/themes/*/Lock.qml; do
    id=$(basename "$(dirname "$lock")")
    for set in original others; do
      [[ -d $repo/wallpapers/$set/$id ]] || continue
      while IFS= read -r file; do
        [[ $file == */* ]] && name=${file%%/*}/ || name=$file
        grep -qF -- "$name" "$lock" && [[ -e $pictures/$id/$file ]] || continue
        mkdir -p "$(dirname "$new/pictures/aryshell/$id/$file")"
        cp "$repo/wallpapers/$set/$id/$file" "$new/pictures/aryshell/$id/$file"
      done < <(cd "$repo/wallpapers/$set/$id" && find . -type f \( -name '*.png' -o -name '*.jpg' -o -name '*.webp' \) -printf '%P\n')
    done
  done
  chmod -R u=rwX,go=rX "$new"
}

what=$1
shift
if [[ $what != --login-off ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "${tmp:?}"' EXIT
  new=$tmp/new
fi
case $what in
stage) stage "$1"; exit ;;
same) stage "$new"; diff -rq "$new" $here; exit ;;      # for aryshell doctor
esac
yes='' dry=''
for word; do case $word in --yes) yes=1 ;; --dry-run) dry=1 ;; *) die "$word does not go with $what; ./install.sh --help" ;; esac; done
agree() {
  [[ ! $dry ]] || { printf '\nThis was a dry run. Nothing was changed.\n'; exit; }
  [[ ! $yes ]] || return 0
  [[ -t 0 ]] || die "There is no terminal to ask in. Add --yes to do this."
  echo
  read -rp "$1 Type yes: " reply || reply=''
  [[ $reply =~ ^[Yy](es)?$ ]] || die "Stopped, nothing was changed."
}

if [[ $what == --login-off ]]; then
  [[ -x $here/off ]] || die "The login screen of aryshell is not installed."
  echo "This will be done, with your password:"
  line "put back  /etc/greetd  as it was before, from  $data/before"
  [[ ! -e $data/enabled ]] || line "switch greetd off, because it was not on before"
  line "remove  $here,  $data  and  /etc/systemd/system/greetd.service.d/aryshell.conf"
  agree "Take the login screen back?"
  sudo "$here/off"
  [[ ! -L $state/login ]] || rm "$state/login"
  exit
fi

# ---- can it be done?

command -v systemctl >/dev/null || die "This needs systemd."
for c in Hyprland qs; do command -v $c >/dev/null || die "$c is not here. Run ./install.sh first, without --login."; done
[[ -d $state ]] || die "aryshell is not installed for you yet. Run ./install.sh first, without --login."
[[ $USER =~ ^[a-z_][a-z0-9_-]*$ ]] || die "Your user name has a character that the login screen does not know: $USER"
manager=''
[[ ! -e /etc/systemd/system/display-manager.service ]] || manager=$(basename "$(realpath /etc/systemd/system/display-manager.service)" .service)
for other in sddm gdm lightdm ly lxdm cosmic-greeter plasmalogin; do
  [[ $manager && $manager != greetd ]] || ! systemctl is-enabled -q "$other" 2>/dev/null || manager=$other
done
[[ ! $manager || $manager == greetd ]] ||
  die "Your login screen is $manager, and there can only be one. It is not touched from here. If you want this one instead, switch yours off first, then run this again:

    sudo systemctl disable $manager

Until then nothing changes. To have it back:  ./install.sh --login-off  and  sudo systemctl enable $manager"
missing=()
if command -v pacman >/dev/null; then mapfile -t missing < <(pacman -T greetd greetd-agreety || true)
else for c in greetd agreety; do command -v $c >/dev/null || die "$c is not here. Install greetd with its text login, agreety, then run this again."; done; fi

stage "$new"
if diff -rq "$new" $here >/dev/null 2>&1 && grep -qs $here/start /etc/greetd/config.toml && [[ -e $data/choice/$USER && -L $state/login ]]; then
  echo "The login screen is installed, and it is the one of this folder. Nothing to do."
  exit
fi

# ---- the list, one yes, and then all of it

keyboard=$(localectl status 2>/dev/null | sed -n 's/^ *\(X11 Layout\|VC Keymap\): *//p' | grep -v unset | tail -1 || true)
echo "The login screen after a restart will look like the lock screen of the theme that was on last."
echo "This will be done, with your password:"
if ((${#missing[@]})); then line "update the whole system, because Arch does not support installing without that, and install:  ${missing[*]}"; fi
line "copy the login screen and the themes ($(du -sh "$new" | cut -f1)) to  $here.  Only root can change them there"
line "make  $data:  the login screen notes there who logged in last, and $here/off finds the old files there"
grep -qs $here/start /etc/greetd/config.toml || line "keep  /etc/greetd  as it is now in  $data/before"
line "let greetd start  $here/start,  in  /etc/greetd/config.toml"
line "let the console ask for the password when greetd fails, in  /etc/systemd/system/greetd.service.d/aryshell.conf"
[[ $manager ]] || line "switch greetd on. You have no login screen now, so far the text console asks for your name"
echo "And without it:"
line "link  $state/login  to  $data/choice/$USER.  Your desktop writes two words there, the theme and dark or light"
echo "Good to know:"
line "Nothing happens before the next restart, and the session you are in goes on."
line "The keyboard there is that of the system: ${keyboard:-us}. To change it:  localectl set-x11-keymap <layout>"
line "It is a copy. After an update of this folder, run  ./install.sh --login  again."
line "If the screen does not come, a text login does, after half a minute at most. If the screen stays black all the same: Ctrl+Alt+F2, log in, and"
printf '\n    sudo %s/off\n    sudo reboot\n' $here
agree "Do all of this?"
echo

if ((${#missing[@]})); then sudo pacman -Syu --needed --noconfirm "${missing[@]}" || die "pacman did not finish, see above. Nothing else was changed."; fi
session=hyprland
[[ ! ${UWSM_WAIT_VARNAMES-} ]] || session=hyprland-uwsm
sudo sh "$repo/greeter/root" "$new" "$USER" "$session" || die "It did not finish, see above. What greetd starts was changed only if  /etc/greetd/config.toml  names aryshell."
theme=$(sed -n 's/.*"theme": *"\([a-z0-9-]*\)".*/\1/p' "$state/state.json" 2>/dev/null | head -1 || true)
look=$(sed -n 's/.*"look": *"\(dark\|light\)".*/\1/p' "$state/state.json" 2>/dev/null | head -1 || true)
echo "${theme:-menu} ${look:-dark}" >"$data/choice/$USER"
ln -sfn "$data/choice/$USER" "$state/login"
echo "Everything is in place. You see it after the next restart."
echo "The way back:  ./install.sh --login-off   or, from a text console:  sudo $here/off"
