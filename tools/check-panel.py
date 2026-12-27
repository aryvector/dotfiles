#!/usr/bin/env python3
"""Checks the panel, the dashboard, the lists under the bar and the edge sliders in the test session: nest.sh up, then
this. Network, Bluetooth, power profiles, VPN, monitor and power are stand-ins (stand-in.py, stand-in.sh): what they were
told is the proof. The last checks compare the real machine before and after."""
import json, os, re, subprocess, sys, time
from pathlib import Path
import nestlib
from nestlib import active, check, hypr, inside, keys, nest, tools

told, system, power, log = nest / 'told', nest / 'system.log', nest / 'power', nest / 'aryshell/log'
# Places on a 2560x1440 screen, with no program playing.
ETHERNET, WIFI, BLUETOOTH, VPN = 'at:1990,418', 'at:2290,418', 'at:1990,486', 'at:2290,486'
QUIET, NIGHT, LIGHT, AWAKE = 'at:1990,554', 'at:2290,554', 'at:1990,622', 'at:2290,622'
MORE_WIFI, MORE_BLUETOOTH, SOUND, UPDATES = 'at:2435,418', 'at:2133,486', 'at:2410,186', 'at:2430,1158'
SAVER, BALANCED, FAST = 'at:1970,714', 'at:2167,714', 'at:2367,714'
SUSPEND, REBOOT, OFF, NO, YES = 'at:2094,1272', 'at:2243,1272', 'at:2390,1272', 'at:1843,977', 'at:2014,977'
AWAY, GEAR, CLOCK, NET, BT, POWER, TITLE = 'at:900,1420', 'at:2406,22', 'at:2504,22', 'at:2114,22', 'at:2240,22', 'at:2015,22', 'at:450,22'
BAR_VPN = 'at:2198,22'
CONFIG, DASHBOARD = ('+super', 'x', '-super', 'wait:300'), ('+super', '+shift', 'x', '-shift', '-super', 'wait:300')

def real():
    """The state of the real machine, as a checksum each: names of networks and devices stay out of every log."""
    asks = {'network': 'nmcli radio; nmcli -t -f DEVICE,STATE,CONNECTION dev | sort', 'bluetooth': "bluetoothctl show | grep -E 'Powered|Discoverable:|Discovering'; bluetoothctl devices Connected",
            'vpn': "mullvad status | head -1", 'profile': 'powerprofilesctl get', 'gsettings': 'gsettings list-recursively org.gnome.desktop.interface', 'awake': 'systemd-inhibit --list --no-legend | cut -c1-40 | sort'}
    return {name: hash(subprocess.run(['bash', '-c', ask], capture_output=True, text=True).stdout) for name, ask in asks.items()}
def wait(test, seconds=4):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def ipc(*words): return inside('qs', '-c', 'aryshell', 'ipc', 'call', 'switches', *words)
def look(): return json.loads((nest / 'state/aryshell/state.json').read_text())['look']
def on(name): return {s['name']: s['on'] for s in json.loads(ipc('list'))}.get(name)
def becomes(name, want): return wait(lambda: on(name) == want)
def layer(name): return 'namespace: aryshell-' + name in inside('hyprctl', 'layers')
def lines(file): return file.read_text().splitlines() if file.exists() else []
def since(file, start, word=''): return [line for line in lines(file)[start:] if word in line]
def workspace(n): inside('hyprctl', 'dispatch', f'hl.dsp.focus({{ workspace = {n} }})'); time.sleep(.4)
def start(*cmd): return subprocess.Popen([tools / 'nest.sh', 'in', *map(str, cmd)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

before = real()
inside('gsettings', 'set', 'org.gnome.desktop.interface', 'gtk-theme', 'adw-gtk3-dark')   # of the test session: GTK 3 has a light and a dark one
(nest / 'data/aryshell').mkdir(parents=True, exist_ok=True)
workspace(1); subprocess.run([tools / 'nest.sh', 'six', 'code kitty']); time.sleep(.5); keys(AWAY)

# ---- opening and closing
front = active()
check('Noctalia is asked nothing before config opens', since(told, 0, 'config-get'), [])
keys(*CONFIG); check('Super+X opens the panel', layer('panel'), True)
keys('esc'); check('Esc closes it and the window has the focus back', (layer('panel'), active()), (False, front))
keys(GEAR, 'click'); check('the gear opens it', layer('panel'), True); keys('click'); check('and closes it', layer('panel'), False)
keys(*CONFIG, 'at:500,700', 'click'); check('a click elsewhere closes it', layer('panel'), False)
keys(AWAY, *CONFIG, *DASHBOARD); check('one at a time', (layer('panel'), layer('dashboard')), (False, True))
keys('esc'); keys(CLOCK, 'click'); check('the clock opens the dashboard', layer('dashboard'), True); keys('esc', AWAY)

# ---- the switches: each changes the real thing and back, and says so
def flip(name, place, label, first, late=0):
    mark = len(lines(told)), len(lines(system))
    keys(place, 'click'); check(f'{label}: one press', (becomes(name, not first), ipc('said')), (True, f'{label} is {"off" if first else "on"}'))
    keys('click'); check(f'{label}: and back', (becomes(name, first), ipc('said')), (True, f'{label} is {"on" if first else "off"}'))
    time.sleep(late); return since(told, mark[0]) + since(system, mark[1])
keys(*CONFIG); wait(lambda: since(told, 0, 'config-get'))
check('all eight are there', [s['name'] for s in json.loads(ipc('list'))], ['ethernet', 'wifi', 'bluetooth', 'vpn', 'quiet', 'night', 'light', 'awake'])
did = flip('ethernet', ETHERNET, 'ethernet', True); check('the cable was let go and taken again', [d for d in did if d.split()[0] in ('disconnect', 'activate')], ['disconnect 1', 'activate 1 1'])
did = flip('wifi', WIFI, 'wi-fi', True); check('the radio was told', [d for d in did if 'WirelessEnabled' in d], ['set WirelessEnabled 0', 'set WirelessEnabled 1'])
did = flip('bluetooth', BLUETOOTH, 'bluetooth', True); check('Bluetooth was told', [d for d in did if 'Powered' in d], ['set Powered 0', 'set Powered 1'])
flip('quiet', QUIET, 'do not disturb', False)
did = flip('night', NIGHT, 'night light', False); check('Noctalia was told', [d.split()[-1] for d in did if 'nightlight.enabled' in d], ['true', 'false'])
did = flip('light', LIGHT, 'light theme', False, 1)
check('light theme: the programs were told', [d.split()[-1] for d in did if 'gsettings set' in d], ['prefer-light', 'adw-gtk3', 'prefer-dark', 'adw-gtk3-dark'])
check('and the choice is kept', look(), 'dark')
inside(tools.parent / 'bin/aryshell', 'light'); check('aryshell light: the switch follows', becomes('light', True), True); keys(LIGHT, 'click'); becomes('light', False)
did = flip('awake', AWAKE, 'stay awake', False)
check('stay awake holds sleep back', any('systemd-inhibit --what=idle:sleep --mode=block' in d for d in did), True)
for word in 'on', 'off': inside(tools.parent / 'bin/aryshell', 'awake', word); check(f'aryshell awake {word}, from its key: the switch follows', becomes('awake', word == 'on'), True)
keys(LIGHT, 'click', 'click', 'click'); time.sleep(1.5); check('three presses in a row: the last one counts', (look(), on('light')), ('light', True))
if on('light'): keys(LIGHT, 'click'); becomes('light', False)

# ---- a program that starts to play does not move the switches
play = start('pw-cat', '-p', '--raw', '/dev/zero'); time.sleep(1)
check('a sound starts: it is there', 'pw-cat' in inside('wpctl', 'status'), True)
keys(WIFI, 'click'); check('and the switches stay where they are', becomes('wifi', False), True); keys('click'); becomes('wifi', True)
play.terminate()

# ---- the VPN: only a second yes ends it
mark = len(lines(told))
keys(VPN, 'click', 'wait:200'); check('vpn: a click asks', (on('vpn'), since(told, mark, 'mullvad')), (True, []))
keys('esc'); check('Esc keeps it, and the panel', (on('vpn'), layer('panel')), (True, True))
keys(VPN, 'click', 'click', 'wait:200', 'click', 'wait:200', 'enter', 'space'); check('a double click, enter and space do not answer', (on('vpn'), since(told, mark, 'mullvad')), (True, [])); keys('esc')
keys(VPN, 'click', 'wait:200', NO, 'click'); check('no keeps it', (on('vpn'), ipc('said')), (True, 'the vpn stays on'))
check('a script cannot switch it off either', (ipc('press', 'vpn'), on('vpn'), since(told, mark, 'mullvad')), ('waiting for your answer', True, [])); keys('esc')
keys(VPN, 'click', 'wait:200', YES, 'click'); check('yes switches it off', (becomes('vpn', False), since(told, mark, 'mullvad'), ipc('said')), (True, ['mullvad disconnect'], 'vpn is off'))
keys(VPN, 'click'); check('one press switches it on', (becomes('vpn', True), ipc('said')), (True, 'vpn is on'))

# ---- power
# The lock itself is checked by check-lock.py. Here it only says whether it locked: the real one would ask for the real password.
(nest / 'bin/qs').rename(nest / 'bin/qs-real')
(nest / 'bin/qs').write_text(f'#!/bin/sh\ncase "$*" in *lock.qml*secure) cat "{nest}/locked" ;; *lock.qml*) echo lock >>"{power}" ;; *) exec "{nest}/bin/qs-real" "$@" ;; esac\n'); (nest / 'bin/qs').chmod(0o755)
(nest / 'locked').write_text('false')
for place, name in (SUSPEND, 'suspend'), (REBOOT, 'reboot'), (OFF, 'poweroff'):
    keys(place, 'click', 'wait:200', 'click', 'wait:200'); check(f'{name}: asks, and a click beside the answers is a no', (lines(power), ipc('said')), ([], 'cancelled'))
keys(OFF, 'click', 'wait:200', YES, 'click', 'wait:200'); check('yes does it', lines(power), ['systemctl poweroff'])
keys(SUSPEND, 'click', 'wait:200', 'y'); check('no lock, no sleep, and it says so', (wait(lambda: 'could not go to sleep' in ipc('said'), 14), lines(power)[1:]), (True, ['lock']))
(nest / 'locked').write_text('true'); keys(SUSPEND, 'click', 'wait:200', 'y'); wait(lambda: 'systemctl suspend' in lines(power)); check('locked first, then it sleeps', lines(power)[-1], 'systemctl suspend')

# ---- power profile, sound, brightness, focus, updates
if not layer('panel'): keys(*CONFIG)
for place, name in (SAVER, 'saver'), (FAST, 'fast'), (BALANCED, 'balanced'): keys(place, 'click', 'wait:100'); check('power profile: ' + name, ipc('profile'), name)
keys('at:2150,222', 'click'); level = inside('wpctl', 'get-volume', '@DEFAULT_AUDIO_SINK@'); check('a click on the segments sets the volume', 0.4 < float(level.split()[1]) < 0.6, True)
keys('at:1880,222', 'click'); check('a click on its name mutes', 'MUTED' in inside('wpctl', 'get-volume', '@DEFAULT_AUDIO_SINK@'), True); keys('click')
keys('at:2150,256', 'click'); check('the microphone too', 0.4 < float(inside('wpctl', 'get-volume', '@DEFAULT_AUDIO_SOURCE@').split()[1]) < 0.6, True)
keys('at:2150,290', 'drag:100', 'wait:300'); check('the monitor follows a drag', wait(lambda: 60 < int((nest / 'bright').read_text()) < 80), True)
(nest / 'bin/ddcutil').rename(nest / 'bin/ddcutil-on'); (nest / 'bin/ddcutil').write_text('#!/bin/sh\necho "No displays implementing DDC/CI found"; exit 1\n'); (nest / 'bin/ddcutil').chmod(0o755)
keys('esc'); keys(*CONFIG); check('a monitor that is off: no number', ipc('brightness'), 'no answer from the monitor'); inside('grim', nest / 'off.png')
(nest / 'bin/ddcutil-on').rename(nest / 'bin/ddcutil'); keys('esc'); keys(*CONFIG); check('and on again', ipc('brightness').isdigit(), True)
keys('space', 'wait:1200'); keys('esc'); keys(*CONFIG); check('the focus timer runs on', layer('panel'), True); keys('space', 'r')
mark = len(lines(told)); keys('u', 'wait:1500'); check('update opens a terminal and closes the panel', (since(told, mark, 'pacman'), layer('panel')), (['sudo pacman -Syu'], False))
keys('enter'); check('nothing installed before that', [line for line in lines(told)[:mark] if 'pacman' in line], [])

# ---- what is behind a line
keys(AWAY, *CONFIG, MORE_WIFI, 'click', 'wait:500'); check('the networks are searched only while they show', bool(since(system, 0, 'scan')), True); keys('esc', 'esc')
mark = len(lines(system)); keys(NET, 'click', 'wait:400'); check('net: the list opens under the bar', layer('popout'), True)
keys('at:2110,371', 'click', 'wait:300'); check('a known network connects', since(system, mark, 'activate'), ['activate 2 2']); keys('esc')
mark = len(lines(system)); keys(BT, 'click', 'wait:400', 'at:2278,311', 'click', 'wait:200'); check('bt: a device connects', since(system, mark, 'connect'), ['connect gamepad'])
keys('click', 'wait:200'); check('and lets go', since(system, mark, 'let go'), ['let go gamepad']); keys('esc')
# The profile stands in the bar while it is not the usual one.
keys(*CONFIG, FAST, 'click', 'wait:200', 'esc', AWAY, POWER, 'click', 'wait:400', 'at:1995,135', 'click', 'wait:200'); check('pwr: a click sets the profile', ipc('profile'), 'saver'); keys('at:1995,191', 'click', 'wait:200', 'esc')
check('and the usual one again', ipc('profile'), 'balanced')
keys(TITLE, 'click', 'wait:400'); check('the title shows the window in front', layer('popout'), True); keys('esc', AWAY)
mark = len(lines(told)); keys(AWAY, BAR_VPN, 'click', 'wait:400'); check('vpn: a click in the bar asks under it', (layer('popout'), layer('panel'), on('vpn')), (True, False, True))
keys('at:2043,287', 'click', 'wait:200'); check('no keeps it and closes the question', (layer('popout'), on('vpn'), since(told, mark, 'mullvad')), (False, True, []))
keys(BAR_VPN, 'click', 'wait:400', 'at:2182,287', 'click'); check('yes switches it off', (becomes('vpn', False), layer('popout')), (True, False)); keys(BAR_VPN, 'click'); check('and one click on again', becomes('vpn', True), True); keys(AWAY)

# ---- the dashboard
player = start('python3', tools / 'stand-in.py', 'player', 'tunes'); time.sleep(.5)
keys(*DASHBOARD, 'space', 'wait:200'); keys('space', 'esc'); check('dashboard: opens and closes', layer('dashboard'), False)
quiet = on('quiet'); keys(*DASHBOARD, '4', 'wait:300'); check('dashboard: 4 is the fourth switch', (becomes('quiet', not quiet), layer('dashboard')), (True, True))
keys('4', 'wait:300', 'esc'); check('and back', becomes('quiet', quiet), True)
player.terminate(); keys(AWAY)

# ---- the edges, only on an empty desktop
check('with windows there is no edge', layer('edge'), False)
workspace(3); check('on an empty desktop there is', wait(lambda: layer('edge')), True)
keys('at:2559,720', 'wait:500', 'at:2370,900', 'click', 'wait:200'); check('the right edge sets the volume', float(inside('wpctl', 'get-volume', '@DEFAULT_AUDIO_SINK@').split()[1]) < .4, True)
keys(AWAY, 'wait:600', 'at:0,720', 'wait:900', 'at:110,900', 'click'); check('the left one the monitor', wait(lambda: int((nest / 'bright').read_text()) < 40), True)
keys(AWAY); workspace(1)

# ---- work comes first
inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.5)
keys(*CONFIG); keys(*DASHBOARD); check('over a fullscreen window nothing opens', (layer('panel'), layer('dashboard')), (False, False))
inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.5)
keys(*CONFIG); inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.8); check('and what is open goes', layer('panel'), False)
inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.5)

# ---- a window kept on top, on every workspace
workspace(1); kept = active(); state = lambda: next((w['pinned'], w['floating'], w['workspace']['id']) for w in hypr('clients') if w['class'] == kept); top = ('+super', '+shift', 'p', '-shift', '-super', 'wait:400')
keys(*top); check('Super+Shift+P: it floats on top', state(), (True, True, 1)); workspace(3); check('and comes along', state()[2], 3)
inside('hyprctl', 'dispatch', f'hl.dsp.focus({{ window = "class:^({kept})$" }})'); keys(*top); check('the same again: it is a tile again', state()[:2], (False, False)); inside('hyprctl', 'dispatch', 'hl.dsp.window.move({ workspace = 1 })'); workspace(1)

firsts = [int(ms) for ms in re.findall(r'first frame (\d+) ms', log.read_text())]
print('     first frame in ms:', sorted(firsts)); check('every opening within 60 ms', max(firsts) <= 60, True)
known = 'Qt 6.1', 'UPower', 'polkit', 'InterfaceFlags', 'qt.svg', 'host portal', 'hero.png', 'panel.png'   # pictures that need not be there
check('no warning in the log', [line for line in lines(log) if ('WARN' in line or 'ERROR' in line) and not any(k in line for k in known)], [])
after = real(); check('the real machine is as it was', [name for name in before if before[name] != after[name]], [])
sys.exit(nestlib.failed > 0)
