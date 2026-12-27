#!/bin/sh
# What nest.sh puts in place of the commands that reach the real machine whatever the bus: the monitor, sleep, power, the
# VPN, the internet. Each writes down what it was told and answers like the real one. $nest/bin/<name> is a copy of this file.
nest=${0%/bin/*}
echo "${0##*/} $*" >>"$nest/told"
case "${0##*/} $1 $2" in
"ddcutil --brief getvcp") echo "VCP 10 C $(cat "$nest/bright" 2>/dev/null || echo 40) 100" ;;
"ddcutil --noverify setvcp") echo "$4" >"$nest/bright" ;;
"checkupdates --nocolor ") printf '%s\n' "linux-cachyos 6.1-1 -> 6.2-1" "mesa 1-1 -> 2-1" "hyprland 1-1 -> 2-1" "kitty 1-1 -> 1-2" ;;
"curl -q -fsS")
  # Three versions of one song: only the second is as long as the one that stand-in.py plays.
  case "$*" in *lrclib*) exec cat "${0%/bin/*}/words" ;;
  *name=nowhere*) echo '{}'; exit ;; *name=offline*) exit 6 ;;
  *geocoding*) echo '{"results":[{"name":"London","admin1":"England","country":"United Kingdom","latitude":51.5085,"longitude":-0.1257},{"name":"London","admin1":"Ontario","country":"Canada","latitude":42.9834,"longitude":-81.233}]}'; exit ;; esac
  one=$(date +%F) two=$(date -d tomorrow +%F) three=$(date -d '2 days' +%F) hours= warm= sky= wet=
  for day in $one $two; do for h in 00 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23; do
    hours="$hours,\"${day}T$h:00\"" wet="$wet,$([ "$h" = "$(cat "$nest/rain" 2>/dev/null)" ] && echo 1.2 || echo 0)" warm="$warm,$((${h#0} % 5 - 1)).4" sky="$sky,$((${h#0} % 4))"
  done; done
  more=",\"hourly\":{\"time\":[${hours#,}],\"temperature_2m\":[${warm#,}],\"weather_code\":[${sky#,}],\"precipitation\":[${wet#,}]}"
  days=",\"time\":[\"$one\",\"$two\",\"$three\"],\"weather_code\":[1,61,71],\"temperature_2m_max\":[4.1,6.2,3.3]"
  feels=',"apparent_temperature":1.4'
  [ -e "$nest/oldweather" ] && more= days= feels=      # an answer from before these were asked for
  printf '{"current":{"time":"%s","temperature_2m":3.2,"weather_code":1,"wind_speed_10m":12%s},"daily":{"sunrise":["%sT08:41","%sT08:42"],"sunset":["%sT15:54","%sT15:55"]%s}%s}' $(date +%FT%H:%M) "$feels" $one $two $one $two "$days" "$more" ;;
"tesseract "*) [ -s "$1" ] && printf '  今 日 は 良 い\nSettings を 開 く\n\n\n\nnew  line\f' ;;
"gsettings "*) exec /usr/bin/gsettings "$@" ;;     # the real one, on the bus and in the config folder of the test session
"noctalia msg config-set") echo "${3#nightlight.} = $4" >"$nest/night-${3#nightlight.}" ;;
"noctalia msg config-get") cat "$nest"/night-* 2>/dev/null || echo "enabled = false" ;;
"systemd-inhibit --what="*) exec cat ;;     # holds as long as its input is open
"mullvad connect ") echo '{"state":"connected","details":{"location":{"hostname":"se-got-wg-001"}}}' >>"$nest/vpn" ;;
"mullvad disconnect ") echo '{"state":"disconnected"}' >>"$nest/vpn" ;;
"mullvad status -j") [ -e "$nest/vpn" ] || "$0" connect; exec tail -n 1 -f "$nest/vpn" ;;
esac
