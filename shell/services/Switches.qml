pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.core

// Everything that is switched from day to day: one press each, the state comes from the thing itself and not from the
// press, and `said` tells what happened. For the panel, the launcher and `qs -c aryshell ipc call switches ...`.
Singleton {
    id: root
    readonly property var all: [wired, wifi, bluetooth, vpn, quiet, night, light, awake]
    readonly property var here: all.filter(s => s.here)
    property string said: ""
    property string ask: ""        // what waits for a second yes: vpn, suspend, logout, reboot, poweroff
    property var pressed: null     // the switch that has not answered yet
    signal turned(var one)         // by something else than a press
    property var tools: []

    component Switch: QtObject {
        id: one
        property string name
        property string label: name
        property bool here: true          // false without the program or the device it needs
        property bool on
        property string detail: on ? "on" : "off"
        property var press
        onOnChanged: if (root.pressed === one) root.say(`${label} is ${on ? "on" : "off"}`); else root.turned(one)
    }

    function press(name) {
        const one = here.find(s => s.name === name);
        if (!one) return "there is no such switch here";
        said = "";
        pressed = one;
        patience.restart();
        one.press();
        return ask === name ? "waiting for your answer" : said || "pressed";
    }
    function say(text) { said = text; pressed = null; patience.stop(); fade.restart() }
    Timer { id: patience; interval: 8000; onTriggered: root.say(root.pressed.label + " did not answer: it is " + (root.pressed.on ? "on" : "off")) }
    Timer { id: fade; interval: 8000; onTriggered: root.said = "" }

    // ---- network
    readonly property var cables: Net.cards.filter(d => d.type === DeviceType.Wired)
    readonly property var cable: cables.find(d => d.connected) ?? cables.find(d => d.hasLink) ?? cables[0] ?? null
    readonly property var radio: Net.cards.find(d => d.type === DeviceType.Wifi) ?? null
    Switch {
        id: wired
        name: "ethernet"
        here: !!root.cable
        on: root.cable?.connected ?? false
        detail: !on ? root.cable?.state === ConnectionState.Connecting ? "…" : root.cable?.hasLink ? "off" : "no cable" : !root.cable.linkSpeed ? "on" : root.cable.linkSpeed >= 1000 ? root.cable.linkSpeed / 1000 + " gb/s" : root.cable.linkSpeed + " mb/s"
        press: () => on ? root.cable.disconnect() : root.cable.network?.connect()
    }
    Switch {
        id: wifi
        name: "wifi"
        label: "wi-fi"
        here: !!root.radio
        on: Networking.wifiEnabled
        detail: !on ? "off" : Notifs.clean(root.radio?.networks.values.find(n => n.connected)?.name ?? "", 24) || "not connected"
        press: () => Networking.wifiEnabled = !on
    }
    Switch {
        id: bluetooth
        readonly property var adapter: Bluetooth.defaultAdapter
        readonly property var linked: adapter?.devices.values.filter(d => d.connected) ?? []
        name: "bluetooth"
        here: !!adapter
        on: adapter?.enabled ?? false
        detail: adapter?.state === BluetoothAdapterState.Blocked ? "blocked by the computer" : !on ? "off" : linked.length ? linked.length === 1 ? Notifs.clean(linked[0].name, 24) : linked.length + " devices" : "no device"
        press: () => adapter.enabled = !on
    }
    // A new device: paired, then trusted and connected. Here and not in the lists: they lose its row the moment it is paired.
    property var guest: null
    function pair(device) { guest = device; device.pair() }
    Connections { target: root.guest; function onPairedChanged() { if (root.guest.paired) { root.guest.trusted = true; root.guest.connect() } } }
    Switch {
        id: vpn
        name: "vpn"
        here: Vpn.state !== ""
        on: Vpn.state === "connected"
        detail: ({ connected: "mullvad · " + (Vpn.place || "on"), connecting: "connecting…", disconnecting: "…", error: "blocked, no internet" })[Vpn.state] ?? "off, your real address is visible"
        // One wrong click would show the real address, so only a second yes ends it.
        press: () => Vpn.state === "disconnected" ? Vpn.connect() : root.question("vpn")
    }

    // ---- the desk
    Switch {
        id: quiet
        name: "quiet"
        label: "do not disturb"
        on: Notifs.quiet
        detail: on ? Notifs.unread ? Notifs.unread + " waiting" : "only urgent ones" : "off"
        press: () => Notifs.toggleQuiet()
    }
    Switch {
        id: night
        property bool now: false
        property bool answers: true
        name: "night"
        label: "night light"
        here: root.tools.includes("noctalia") && answers
        detail: !on ? "off" : now ? "on now" : "after sunset"
        press: () => root.run("night", `v=${!on}; noctalia msg config-set nightlight.enabled $v && noctalia msg config-set nightlight.force $v`)
    }
    Switch {
        id: light
        name: "light"
        label: "light theme"
        on: Look.light
        press: () => Choice.set({ look: Choice.data.look === "light" ? "dark" : "light", sun: false })
    }
    Switch {
        id: awake
        name: "awake"
        label: "stay awake"
        here: Idle.full
        on: Idle.awake
        detail: !on ? "off" : Idle.status === "on" ? "no lock, no sleep" : Idle.status.replace("on, ", "")
        press: () => Idle.setAwake(!on)
    }

    function run(what, script) {
        const job = what === "night" ? nightJob : otherJob;
        job.go(`aryshell='${Quickshell.shellPath("../bin/aryshell")}'\n` + script + (what === "night" ? "\nnoctalia msg config-get nightlight" : ""));
    }
    function look() {
        if (tools.includes("noctalia")) run("night", "");
    }
    onToolsChanged: if (Busy.sheet === "config") look()
    Connections { target: Busy; function onSheetChanged() { if (Busy.sheet === "config") root.look(); else root.ask = "" } }

    // One after the other: a press while it still asks for the state is not lost.
    component Job: Process {
        property string next: ""
        function go(script) {
            if (running) return next = script;
            next = "";
            command = ["sh", "-c", script];
            running = true;
        }
        onExited: if (next) Qt.callLater(go, next)
    }
    Job {
        id: nightJob
        stdout: StdioCollector {
            onStreamFinished: {
                night.answers = /^enabled = /m.test(text);
                night.now = /^force = true/m.test(text);
                night.on = /^enabled = true/m.test(text);
            }
        }
    }
    Job { id: otherJob; stderr: StdioCollector { onStreamFinished: if (text.trim()) root.say(Notifs.clean(text, 80)) } }
    Process {
        running: true
        command: ["sh", "-c", "for c in noctalia ddcutil checkupdates powerprofilesctl systemctl; do command -v $c >/dev/null && echo $c; done"]
        stdout: StdioCollector { onStreamFinished: root.tools = text.trim().split("\n") }
    }

    // ---- power profile
    readonly property var profiles: tools.includes("powerprofilesctl") ? [
        { name: "saver", text: "slower, cooler, quieter", value: PowerProfile.PowerSaver }, { name: "balanced", text: "normal speed", value: PowerProfile.Balanced },
        ...(PowerProfiles.hasPerformanceProfile ? [{ name: "fast", text: "full speed, louder", value: PowerProfile.Performance }] : [])] : []
    readonly property string profile: profiles.find(p => p.value === PowerProfiles.profile)?.name ?? ""
    function setProfile(name) { PowerProfiles.profile = profiles.find(p => p.name === name).value }
    onProfileChanged: if (Busy.sheet || Busy.popout) say("power profile: " + profile)

    // ---- what asks first
    function question(what) {
        pressed = null;
        patience.stop();
        // From the launcher or a script: the question needs a place to stand.
        if (!Busy.sheet && !Busy.popout) Busy.toggle("config");
        ask = Busy.sheet || Busy.popout ? what : "";
    }
    function answer(yes) {
        const what = ask;
        ask = "";
        if (!yes) return say(what === "vpn" ? "the vpn stays on" : "cancelled");
        if (what === "vpn") { pressed = vpn; patience.restart(); return Vpn.disconnect() }
        if (what === "logout") return Command.logOut();
        // Locked before it sleeps, or it does not sleep.
        run("power", what === "suspend" ? `"$aryshell" lock >/dev/null 2>&1 && systemctl suspend || echo "could not go to sleep" >&2` : "systemctl " + what);
    }
    function lock() { run("power", `"$aryshell" lock >/dev/null 2>&1 || echo "the screen is not locked" >&2`) }

    // No function here says the second yes: that takes a hand on the mouse or the keyboard.
    IpcHandler {
        target: "switches"
        function brightness(): string { return Brightness.note || String(Math.round(100 * Brightness.value)) }
        function list(): string { return JSON.stringify(root.here.map(s => ({ name: s.name, on: s.on, detail: s.name === "wifi" || s.name === "bluetooth" ? "" : s.detail }))) }
        function press(name: string): string { return root.press(name) }
        function said(): string { return root.said }
        function tell(name: string, says: string): void { Command.say(name, says) }
        function profile(): string { return root.profile }
        function open(sheet: string): void { if (sheet === "config" || sheet === "dashboard") Busy.toggle(sheet) }
    }
}
