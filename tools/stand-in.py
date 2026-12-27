#!/usr/bin/env python3
"""Programs the test session of nest.sh lacks. check-bar.py and check-panel.py start them there.

  stand-in.py tray <title> [pixels]   a tray icon with a menu, by the name of an icon nobody has or as a white square of pixels;
                             each line on its input is its new status (Passive, Active, NeedsAttention) or paints the square: black, white
  stand-in.py polkit         a polkit service; each line on its input is a message to ask the password for
  stand-in.py system         network, Bluetooth and power profiles, with invented devices
  stand-in.py player <name>  a music player; "brave" is a browser with a video; each line on its input is another song, as JSON: what changes in
                             the metadata, and "name" for that of the player
  stand-in.py battery        the battery of a laptop; each line on its input is "<percent> <charging, discharging or full> <minutes>"
What happens to them goes to the output.
"""
import json, os, sys
import dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

assert os.environ['DBUS_SYSTEM_BUS_ADDRESS'].startswith('unix:path=' + os.environ['XDG_RUNTIME_DIR']), 'only inside nest.sh'
DBusGMainLoop(set_as_default=True)
say = lambda *words: print(*words, flush=True)
values = lambda **k: dbus.Dictionary(k, signature='sv')
ITEM, MENU, PROPS = 'org.kde.StatusNotifierItem', 'com.canonical.dbusmenu', 'org.freedesktop.DBus.Properties'

class Props(dbus.service.Object):
    @dbus.service.method(PROPS, in_signature='ss', out_signature='v')
    def Get(self, _, name): return self.props[name]
    @dbus.service.method(PROPS, in_signature='s', out_signature='a{sv}')
    def GetAll(self, _): return self.props

class Item(Props):
    @dbus.service.method(ITEM, in_signature='ii')
    def Activate(self, x, y): say('activate')
    @dbus.service.method(ITEM, in_signature='ii')
    def SecondaryActivate(self, x, y): say('secondary')
    @dbus.service.method(ITEM, in_signature='is')
    def Scroll(self, by, way): say('scroll', int(by), way)
    @dbus.service.signal(ITEM, signature='s')
    def NewStatus(self, status): pass
    @dbus.service.signal(ITEM)
    def NewIcon(self): pass

ENTRIES = {   # id: its properties, its children
    0: ({'children-display': 'submenu'}, [1, 2, 3, 4, 5]), 1: ({'label': '_Open vault'}, []), 2: ({'label': 'Lock now', 'enabled': False}, []),
    3: ({'type': 'separator'}, []), 4: ({'label': 'Start with the session', 'toggle-type': 'checkmark', 'toggle-state': dbus.Int32(1)}, []),
    5: ({'label': 'More', 'children-display': 'submenu'}, [6, 7]), 6: ({'label': 'About <b>this</b>'}, []), 7: ({'label': 'Quit'}, [])}
def tree(i):
    props, children = ENTRIES[i]
    return dbus.Struct((dbus.Int32(i), dbus.Dictionary(props, signature='sv'), dbus.Array(map(tree, children), signature='v')), signature='ia{sv}av', variant_level=1)

class Menu(Props):
    @dbus.service.method(MENU, in_signature='iias', out_signature='u(ia{sv}av)')
    def GetLayout(self, parent, depth, names): return dbus.UInt32(1), tree(int(parent))
    @dbus.service.method(MENU, in_signature='i', out_signature='b')
    def AboutToShow(self, i): return False
    @dbus.service.method(MENU, in_signature='isvu')
    def Event(self, i, event, data, time): say('menu', int(i), event)

POLKIT = 'org.freedesktop.PolicyKit1.Authority'
class Polkit(Props):
    agent = None
    @dbus.service.method(POLKIT, in_signature='(sa{sv})ssa{sv}', sender_keyword='sender')
    def RegisterAuthenticationAgentWithOptions(self, subject, locale, path, options, sender): self.agent = sender, path; say('registered')
    @dbus.service.method(POLKIT, in_signature='(sa{sv})ss', sender_keyword='sender')
    def RegisterAuthenticationAgent(self, subject, locale, path, sender): self.agent = sender, path; say('registered')
    @dbus.service.method(POLKIT, in_signature='(sa{sv})s')
    def UnregisterAuthenticationAgent(self, subject, path): self.agent = None; say('unregistered')
    def ask(self, message):
        who = dbus.Struct(('unix-user', values(uid=dbus.UInt32(os.getuid()))), signature='sa{sv}')
        self.bus.get_object(*self.agent).BeginAuthentication(
            'org.aryshell.test', message, '', dbus.Dictionary({}, signature='ss'), 'cookie', dbus.Array([who], signature='(sa{sv})'),
            dbus_interface='org.freedesktop.PolicyKit1.AuthenticationAgent', timeout=60,
            reply_handler=lambda: say('answered'), error_handler=lambda e: say('refused'))

class Live(dbus.service.Object):
    """Something with properties that change. `sets` says what else happens when one is set from outside."""
    def __init__(self, bus, path, props, sets=lambda name, value: None):
        super().__init__(bus, path); self.path, self.props, self.sets = path, props, sets
    @dbus.service.method(PROPS, in_signature='ss', out_signature='v')
    def Get(self, face, name): return self.props[face][name]
    @dbus.service.method(PROPS, in_signature='s', out_signature='a{sv}')
    def GetAll(self, face): return values(**self.props.get(face, {}))
    @dbus.service.method(PROPS, in_signature='ssv')
    def Set(self, face, name, value): say('set', name, value); self.put(face, **{name: value}); self.sets(name, value)
    @dbus.service.signal(PROPS, signature='sa{sv}as')
    def PropertiesChanged(self, face, changed, gone): pass
    def put(self, face, **new): self.props[face].update(new); self.PropertiesChanged(face, values(**new), [])

u, o, objects = dbus.UInt32, dbus.ObjectPath, lambda *paths: dbus.Array(paths, signature='o')
NM, HOME = 'org.freedesktop.NetworkManager', '/org/freedesktop/NetworkManager'
class Network(Live):
    links = 0
    @dbus.service.method(NM, out_signature='ao')
    def GetAllDevices(self): return objects(*[d.path for d in self.devices])
    @dbus.service.method(NM, in_signature='ooo', out_signature='o')
    def ActivateConnection(self, connection, device, spot): say('activate', connection[-1], device[-1]); return o(self.link(device, connection, spot).path)
    @dbus.service.method(NM, in_signature='a{sa{sv}}oo', out_signature='oo')
    def AddAndActivateConnection(self, settings, device, spot):
        say('add', 'with a password' if '802-11-wireless-security' in settings else 'open')
        card, name = next(d for d in self.devices if d.path == device), next(s for s in self.spots if s.path == spot).props[NM + '.AccessPoint']['Ssid']
        new = Saved(self.bus, f'{HOME}/Settings/{len(self.saved) + 1}', {NM + '.Settings.Connection': dict(Unsaved=False, Flags=u(0), Filename='')}); self.saved.append(new)
        # What was left out is filled in from the network. It stays, also when the password turns out to be wrong.
        new.settings = dbus.Dictionary({'connection': values(id=bytes(name).decode(), uuid=new.path[-1], type='802-11-wireless'), '802-11-wireless': values(ssid=name)}, signature='sa{sv}'); new.take(settings)
        card.put(NM + '.Device', AvailableConnections=objects(*card.props[NM + '.Device']['AvailableConnections'], new.path))
        return o(new.path), o(self.link(device, new.path, spot).path)
    def link(self, device, connection, spot='/'):
        state = 1 if next(s for s in self.saved if s.path == connection).psk not in (None, 'right password') else 2
        d = next(d for d in self.devices if d.path == device)
        self.links += 1     # a new one each time, as NetworkManager does it
        active = Active(self.bus, f'{HOME}/ActiveConnection/{self.links}', {NM + '.Connection.Active': dict(Connection=o(connection), SpecificObject=o(spot), Id='x', Uuid='1', Type='802-3-ethernet', Devices=objects(device), State=u(state), StateFlags=u(0))})
        d.put(NM + '.Device', State=u(100 if state == 2 else 60), ActiveConnection=o(active.path))
        if NM + '.Device.Wireless' in d.props: d.put(NM + '.Device.Wireless', ActiveAccessPoint=o(spot))
        # It tries, then says that there are no secrets.
        if state == 1: GLib.timeout_add(500, lambda: d.fail(active))
        elif connection[-1] > '2': say('joined')
        return active
class Active(Live):
    @dbus.service.signal(NM + '.Connection.Active', signature='uu')
    def StateChanged(self, state, reason): pass
class Card(Live):
    @dbus.service.method(NM + '.Device')
    def Disconnect(self): say('disconnect', self.path[-1]); self.put(NM + '.Device', State=u(30), ActiveConnection=o('/')); NM + '.Device.Wireless' in self.props and self.put(NM + '.Device.Wireless', ActiveAccessPoint=o('/'))
    @dbus.service.signal(NM + '.Device', signature='uuu')
    def StateChanged(self, new, old, reason): pass
    def fail(self, active):
        self.put(NM + '.Device', State=u(120), StateReason=dbus.Struct((u(120), u(7)), signature='uu')); self.StateChanged(120, 60, 7)
        active.StateChanged(4, 3); active.put(NM + '.Connection.Active', State=u(4))
        GLib.timeout_add(200, self.Disconnect)
    @dbus.service.method(NM + '.Device.Wireless', out_signature='ao')
    def GetAllAccessPoints(self): return self.props[NM + '.Device.Wireless']['AccessPoints']
    @dbus.service.method(NM + '.Device.Wireless', in_signature='a{sv}')
    def RequestScan(self, options): say('scan')
class Saved(Live):
    @dbus.service.method(NM + '.Settings.Connection', out_signature='a{sa{sv}}')
    def GetSettings(self): return self.settings     # never with the password
    @dbus.service.method(NM + '.Settings.Connection', in_signature='a{sa{sv}}')
    def Update(self, settings): say('update'); self.take(settings)
    psk = None
    def take(self, settings):
        safe = settings.get('802-11-wireless-security', {}); self.psk = safe.get('psk', self.psk)
        if safe: self.settings['802-11-wireless-security'] = values(**{k: v for k, v in safe.items() if k != 'psk'})

BT = 'org.bluez.'
class Managed(dbus.service.Object):
    @dbus.service.method('org.freedesktop.DBus.ObjectManager', out_signature='a{oa{sa{sv}}}')
    def GetManagedObjects(self): return dbus.Dictionary({o(x.path): dbus.Dictionary({f: values(**p) for f, p in x.props.items()}, signature='sa{sv}') for x in self.all}, signature='oa{sa{sv}}')
class Adapter(Live):
    @dbus.service.method(BT + 'Adapter1')
    def StartDiscovery(self): say('discover on'); self.put(BT + 'Adapter1', Discovering=True)
    @dbus.service.method(BT + 'Adapter1')
    def StopDiscovery(self): say('discover off'); self.put(BT + 'Adapter1', Discovering=False)
class Gadget(Live):
    @dbus.service.method(BT + 'Device1')
    def Connect(self): say('connect', self.props[BT + 'Device1']['Name']); self.put(BT + 'Device1', Connected=True)
    @dbus.service.method(BT + 'Device1')
    def Disconnect(self): say('let go', self.props[BT + 'Device1']['Name']); self.put(BT + 'Device1', Connected=False)
    @dbus.service.method(BT + 'Device1')
    def Pair(self): say('pair', self.props[BT + 'Device1']['Name']); self.put(BT + 'Device1', Paired=True, Bonded=True)

PLAYER = 'org.mpris.MediaPlayer2'
class Player(Live):
    def now(self): return self.props[PLAYER + '.Player']
    @dbus.service.method(PLAYER + '.Player')
    def PlayPause(self): say('playpause'); self.put(PLAYER + '.Player', PlaybackStatus='Paused' if self.now()['PlaybackStatus'] == 'Playing' else 'Playing')
    @dbus.service.method(PLAYER + '.Player')
    def Play(self): self.PlayPause()
    @dbus.service.method(PLAYER + '.Player')
    def Pause(self): self.PlayPause()
    @dbus.service.method(PLAYER + '.Player')
    def Next(self): say('next')
    @dbus.service.method(PLAYER + '.Player')
    def Previous(self): say('previous')
    @dbus.service.method(PLAYER + '.Player', in_signature='ox')
    def SetPosition(self, track, to): say('position', int(to) // 1000000); self.now()['Position'] = dbus.Int64(to); self.Seeked(to)
    @dbus.service.signal(PLAYER + '.Player', signature='x')
    def Seeked(self, to): pass

if sys.argv[1] == 'system':
    with open(os.environ['XDG_RUNTIME_DIR'] + '/system.pid', 'w') as file: file.write(str(os.getpid()))     # a check may put another machine in its place
    bus, names = dbus.SystemBus(), []
    def card(n, kind, name, **more): return Card(bus, f'{HOME}/Devices/{n}', {NM + '.Device': dict(
        Interface=name, DeviceType=u(kind), HwAddress='02:00:00:00:00:0' + str(n), State=u(30), StateReason=dbus.Struct((u(30), u(0)), signature='uu'), Managed=True,
        Autoconnect=True, InterfaceFlags=u(0x10003), AvailableConnections=objects(f'{HOME}/Settings/{n}'), ActiveConnection=o('/')), **more})
    spots = [Live(bus, f'{HOME}/AccessPoint/{i}', {NM + '.AccessPoint': dict(Flags=u(1 if safe else 0), WpaFlags=u(0), RsnFlags=u(0x188 if safe else 0), Ssid=dbus.ByteArray(name.encode()),
                  Frequency=u(5180), HwAddress=f'02:00:00:00:01:0{i}', Mode=u(2), MaxBitrate=u(540000), Strength=dbus.Byte(s), LastSeen=dbus.Int32(1))})
             for i, (name, s, safe) in enumerate([('attic', 82, True), ('garden <b>shed</b>', 64, True), ('cafe', 38, False)], 1)]
    net = Network(bus, HOME, {NM: dict(WirelessEnabled=True, WirelessHardwareEnabled=True, NetworkingEnabled=True, Connectivity=u(4), ConnectivityCheckAvailable=False, ConnectivityCheckEnabled=False)})
    net.devices = [card(1, 1, 'eth9', **{NM + '.Device.Wired': dict(Speed=u(1000), Carrier=True, HwAddress='02:00:00:00:00:01', PermHwAddress='02:00:00:00:00:01')}),
                   card(2, 2, 'wlan9', **{NM + '.Device.Wireless': dict(AccessPoints=objects(*[s.path for s in spots]), ActiveAccessPoint=o('/'), LastScan=dbus.Int64(1), Mode=u(2), WirelessCapabilities=u(0x3f), HwAddress='02:00:00:00:00:02')})]
    saved = [Saved(bus, f'{HOME}/Settings/{n}', {NM + '.Settings.Connection': dict(Unsaved=False, Flags=u(0), Filename='')}) for n in (1, 2)]
    text = lambda **k: dbus.Dictionary(k, signature='sv')
    saved[0].settings = dbus.Dictionary({'connection': text(id='cable', uuid='1', type='802-3-ethernet')}, signature='sa{sv}')
    saved[1].settings = dbus.Dictionary({'connection': text(id='attic', uuid='2', type='802-11-wireless'), '802-11-wireless': text(ssid=dbus.ByteArray(b'attic')),
                                         '802-11-wireless-security': text(**{'key-mgmt': 'wpa-psk'})}, signature='sa{sv}')
    net.bus, net.saved, net.spots = bus, saved, spots
    net.link(net.devices[0].path, saved[0].path)
    names.append(dbus.service.BusName(NM, bus))

    adapter = Adapter(bus, '/org/bluez/hci0', {BT + 'Adapter1': dict(Address='02:00:00:00:02:00', Name='test', Alias='test', Powered=True, PowerState='on', Discoverable=False, DiscoverableTimeout=u(0),
                      Pairable=True, PairableTimeout=u(0), Discovering=False)}, lambda name, value: name == 'Powered' and adapter.put(BT + 'Adapter1', PowerState='on' if value else 'off'))
    def gadget(i, name, paired, battery=None): return Gadget(bus, f'/org/bluez/hci0/dev_{i}', {BT + 'Device1': dict(Address=f'02:00:00:00:02:0{i}', Name=name, Alias=name, Icon='audio-headset',
        Paired=paired, Bonded=paired, Trusted=paired, Blocked=False, Connected=i == 1, WakeAllowed=False, Adapter=o('/org/bluez/hci0')), **({BT + 'Battery1': dict(Percentage=dbus.Byte(battery))} if battery else {})})
    root = Managed(bus, '/'); root.all = [adapter, gadget(1, 'headphones', True, 70), gadget(2, 'gamepad', True), gadget(3, 'speaker <b>x</b>', False)]
    names.append(dbus.service.BusName('org.bluez', bus))

    POWER = 'org.freedesktop.UPower.PowerProfiles'
    power = Live(bus, '/org/freedesktop/UPower/PowerProfiles', {POWER: dict(ActiveProfile='balanced', PerformanceDegraded='', Profiles=dbus.Array([values(Profile=p) for p in ('power-saver', 'balanced', 'performance')], signature='a{sv}'),
                 ActiveProfileHolds=dbus.Array([], signature='a{sv}'))})
    names.append(dbus.service.BusName(POWER, bus)); say('ready')
elif sys.argv[1] == 'battery':
    bus, POWER = dbus.SystemBus(), 'org.freedesktop.UPower'
    class Batteries(Live):
        @dbus.service.method(POWER, out_signature='ao')
        def EnumerateDevices(self): return objects(cell.path)
        @dbus.service.method(POWER, out_signature='o')
        def GetDisplayDevice(self): return o(cell.path)
    STATES = {'charging': u(1), 'discharging': u(2), 'full': u(4)}
    cell = Live(bus, '/org/freedesktop/UPower/devices/DisplayDevice', {POWER + '.Device': dict(NativePath='', Type=u(2), PowerSupply=True, IsPresent=True, IsRechargeable=True, Percentage=60.0, State=u(2),
                TimeToEmpty=dbus.Int64(7800), TimeToFull=dbus.Int64(0), Energy=30.0, EnergyFull=50.0, EnergyFullDesign=50.0, EnergyRate=10.0, Capacity=100.0, IconName='battery', Model='', Vendor='', Serial='', WarningLevel=u(1))})
    top = Batteries(bus, '/org/freedesktop/UPower', {POWER: dict(OnBattery=True, LidIsPresent=True, LidIsClosed=False, DaemonVersion='1')})
    name = dbus.service.BusName(POWER, bus); say('ready')
    def line(*_):
        words = sys.stdin.readline().split()
        if not words: return False
        level, state, minutes = words
        cell.put(POWER + '.Device', Percentage=float(level), State=STATES[state], TimeToEmpty=dbus.Int64(60 * int(minutes) if state == 'discharging' else 0), TimeToFull=dbus.Int64(60 * int(minutes) if state == 'charging' else 0))
        top.put(POWER, OnBattery=state == 'discharging'); say(level, state)
        return True
    GLib.io_add_watch(0, GLib.IO_IN, line)
elif sys.argv[1] == 'player':
    bus = dbus.SessionBus(); name = dbus.service.BusName(f'{PLAYER}.{sys.argv[2]}', bus)
    song = dbus.Dictionary({'mpris:trackid': o('/song/1'), 'mpris:length': dbus.Int64(276000000), 'xesam:title': 'Last train, empty platform', 'xesam:artist': dbus.Array(['The Night Shift'], signature='s'),
                            'xesam:album': '' if sys.argv[2] == 'brave' else 'Timetables', 'mpris:artUrl': sys.argv[3] if len(sys.argv) > 3 else ''}, signature='sv')
    player = Player(bus, '/org/mpris/MediaPlayer2', {PLAYER: dict(Identity=sys.argv[2], CanQuit=False, CanRaise=False, HasTrackList=False, DesktopEntry='', SupportedUriSchemes=dbus.Array([], signature='s'), SupportedMimeTypes=dbus.Array([], signature='s')),
        PLAYER + '.Player': dict(PlaybackStatus='Playing', Rate=1.0, MinimumRate=1.0, MaximumRate=1.0, Metadata=song, Volume=1.0, Position=dbus.Int64(112000000), CanGoNext=True, CanGoPrevious=True, CanPlay=True, CanPause=True, CanSeek=True, CanControl=True)})
    def other(*_):
        line = sys.stdin.readline()
        if not line: return False
        new = json.loads(line); player.put(PLAYER, Identity=new.pop('name', sys.argv[2])); song.update(new); player.put(PLAYER + '.Player', Metadata=song)
        return True
    GLib.io_add_watch(0, GLib.IO_IN, other)
elif sys.argv[1] == 'tray':
    bus = dbus.SessionBus()
    name = dbus.service.BusName(f'{ITEM}-{os.getpid()}-1', bus)
    item, menu = Item(bus, '/StatusNotifierItem'), Menu(bus, '/Menu')
    item.props = values(Id='chrome_status_icon_1', Title=sys.argv[2], Status='Active', Category='ApplicationStatus', IconName='no-such-icon',
                        Menu=dbus.ObjectPath('/Menu'), ItemIsMenu=False, WindowId=dbus.Int32(0))
    def paint(colour): item.props.update(IconName='', IconPixmap=dbus.Array([dbus.Struct((dbus.Int32(22), dbus.Int32(22), dbus.ByteArray(colour * 484)))], signature='(iiay)'))
    if sys.argv[3:] == ['pixels']: paint(b'\xff\xff\xff\xff')
    def status(*_):
        line = sys.stdin.readline().strip()
        if line in ('black', 'white'): paint(b'\xff\0\0\0' if line == 'black' else b'\xff\xff\xff\xff'); item.NewIcon()
        elif line: item.props['Status'] = line; item.NewStatus(line)
        return bool(line)
    GLib.io_add_watch(0, GLib.IO_IN | GLib.IO_HUP, status)
    menu.props = values(Version=dbus.UInt32(3), Status='normal', TextDirection='ltr')
    def register(owner):
        if owner: bus.get_object('org.kde.StatusNotifierWatcher', '/StatusNotifierWatcher').RegisterStatusNotifierItem(
            name.get_name(), dbus_interface='org.kde.StatusNotifierWatcher', ignore_reply=True)
    bus.watch_name_owner('org.kde.StatusNotifierWatcher', register)
else:
    bus = dbus.SystemBus()
    polkit = Polkit(bus, '/org/freedesktop/PolicyKit1/Authority')
    polkit.bus, polkit.props = bus, values(BackendName='test', BackendVersion='1', BackendFeatures=dbus.UInt32(1))
    name = dbus.service.BusName('org.freedesktop.PolicyKit1', bus)
    def line(*_):
        text = sys.stdin.readline()
        if text: polkit.ask(text.strip())
        return bool(text)
    GLib.io_add_watch(0, GLib.IO_IN, line)
GLib.MainLoop().run()
