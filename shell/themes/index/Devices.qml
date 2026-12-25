import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.services

// Bluetooth and its devices. A click connects or lets go. shortcut: a device that wants a number typed needs blueman, Quickshell cannot ask for one.
Column {
    id: root
    required property var s
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var all: adapter?.enabled ? adapter.devices.values : []
    property var first: []               // connected when the list opened: a row must not move away under a second click
    readonly property var known: all.filter(d => d.paired || d.trusted).sort((a, b) => first.includes(b.address) - first.includes(a.address))
    readonly property var found: all.filter(d => !d.paired && !d.trusted && d.deviceName).slice(0, 8)
    spacing: 8

    Component.onCompleted: first = all.filter(d => d.connected).map(d => d.address)
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

    Repeater {
        model: Switches.here.filter(s => s.name === "bluetooth")
        Flip { required property var modelData; s: root.s; one: modelData; width: root.width }
    }
    Section { width: parent.width; height: 46; s: root.s; title: "your devices"; count: root.adapter?.enabled ? root.known.length || "none yet" : "bluetooth is off" }
    Repeater {
        model: ScriptModel { values: root.known }
        Pick {
            required property var modelData
            s: root.s
            on: modelData.connected
            text: Notifs.clean(modelData.name, 40)
            note: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting ? "…"
                : (modelData.connected ? "connected" : "connect") + (modelData.batteryAvailable ? " · " + Math.round(100 * modelData.battery) + "%" : "")
            onClicked: modelData.connected = !modelData.connected
        }
    }
    Section {
        visible: root.adapter?.enabled ?? false
        width: parent.width; height: 46
        s: root.s
        title: "new devices"
        count: root.adapter?.discovering ? "searching, stop" : "search"
        link: true
        onOpened: root.adapter.discovering = !root.adapter.discovering
    }
    Repeater {
        model: ScriptModel { values: root.found }
        Pick {
            id: new_
            required property var modelData
            s: root.s
            text: Notifs.clean(modelData.name, 40)
            note: modelData.pairing ? "pairing…" : "pair"
            onClicked: modelData.pair()
            Connections { target: new_.modelData; function onPairedChanged() { if (new_.modelData.paired) { new_.modelData.trusted = true; new_.modelData.connect() } } }
        }
    }
}
