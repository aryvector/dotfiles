import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.services

// What stands behind a line of the panel, as rows: { head } a heading, { text, note, on, run } a line, { ask } the field
// for the password of a network. It searches only while its list is on the screen.
Item {
    id: root
    property string what                 // network, bluetooth, sound or updates
    readonly property var rows: ({ network: networks, bluetooth: devices, sound: outputs, updates: pending })[what] ?? []
    function name(thing) { return Notifs.clean(thing.name, 40) }

    // ---- Wi-Fi. The order is fixed a second after opening: a row must not move away under the pointer.
    readonly property var radio: what === "network" ? Switches.radio : null
    property var order: null
    property var asked: null             // the network that wants a password
    property var held: []                // as it was when the question came: the field must not move under the letters
    readonly property var nets: {
        if (asked) return held;
        const best = (radio && Networking.wifiEnabled ? radio.networks.values : []).filter(n => n.name)
            .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength).slice(0, 10);
        if (!order) return best;
        for (const net of best) if (!order.includes(net.name)) order.push(net.name);
        return best.sort((a, b) => order.indexOf(a.name) - order.indexOf(b.name));
    }
    readonly property var networks: [{ head: "nearby", note: !Switches.radio ? "no wi-fi here" : Networking.wifiEnabled ? nets.length + " networks" : "wi-fi is off" }].concat(...nets.map(net => {
        const open = net.security === WifiSecurityType.Open || net.security === WifiSecurityType.Owe;
        return [{
            text: name(net), on: net.connected,
            note: net.stateChanging ? "…" : (net.connected ? "in use · " : net.known ? "known · " : open ? "open · " : "") + Math.round(100 * net.signalStrength) + "%",
            // The switch turns the one in use off.
            run: () => { if (net.connected) return; if (net.known || open) net.connect(); else { held = nets; asked = asked === net ? null : net } }
        }, ...(asked === net ? [{ ask: net }] : [])];
    }))
    Timer { running: true; interval: 1000; onTriggered: root.order = root.nets.map(net => net.name) }
    Component.onCompleted: {
        if (radio) radio.scannerEnabled = true;
        first = all.filter(d => d.connected).map(d => d.address);
    }
    Component.onDestruction: {
        if (radio) radio.scannerEnabled = false;
        if (what === "bluetooth" && adapter?.discovering) adapter.discovering = false;
    }
    Repeater {
        model: ScriptModel { values: root.nets }
        Item { required property var modelData; Connections { target: modelData; function onConnectionFailed() { Switches.say("wi-fi: that did not work, check the password") } } }
    }

    // ---- Bluetooth. shortcut: a device that wants a number typed needs blueman, Quickshell cannot ask for one.
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var all: adapter?.enabled ? adapter.devices.values : []
    property var first: []               // connected when the list opened: they stay on top
    readonly property var known: all.filter(d => d.paired || d.trusted).sort((a, b) => first.includes(b.address) - first.includes(a.address))
    readonly property var found: all.filter(d => !d.paired && !d.trusted && d.deviceName).slice(0, 8)
    readonly property var devices: [{ head: "your devices", note: adapter?.enabled ? known.length || "none yet" : "bluetooth is off" },
        ...known.map(d => ({
            text: name(d), on: d.connected, run: () => d.connected = !d.connected,
            note: d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting ? "…" : (d.connected ? "connected" : "connect") + (d.batteryAvailable ? " · " + Math.round(100 * d.battery) + "%" : "")
        })),
        ...(adapter?.enabled ? [{ head: "new devices", note: adapter.discovering ? "searching" : "" }, { text: adapter.discovering ? "stop the search" : "search", note: "", on: false, run: () => adapter.discovering = !adapter.discovering }] : []),
        ...found.map(d => ({ text: name(d), note: d.pairing ? "pairing…" : "pair", on: false, run: () => d.pair() }))]
    Repeater {
        model: ScriptModel { values: root.what === "bluetooth" ? root.found : [] }
        Item {
            id: fresh
            required property var modelData
            Connections { target: fresh.modelData; function onPairedChanged() { if (fresh.modelData.paired) { fresh.modelData.trusted = true; fresh.modelData.connect() } } }
        }
    }

    // ---- sound and updates
    function take(node, what) { Audio.use(node); Switches.say(what + ": " + Audio.name(node)) }
    readonly property var outputs: [{ head: "output", note: Audio.speakers.length }, ...Audio.speakers.map(n => ({ text: Audio.name(n), note: n === Audio.speaker ? "in use" : "", on: n === Audio.speaker, run: () => take(n, "sound") })),
        { head: "microphone", note: Audio.microphones.length }, ...Audio.microphones.map(n => ({ text: Audio.name(n), note: n === Audio.microphone ? "in use" : "", on: n === Audio.microphone, run: () => take(n, "microphone") }))]
    readonly property var pending: [{ head: "waiting", note: Updates.list.length }, ...Updates.list.map(u => ({ text: u.name, note: u.from + " → " + u.to, on: false }))]
}
