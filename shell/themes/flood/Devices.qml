import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.services

// Bluetooth and its devices. A click connects or lets go. shortcut: a device that wants a number typed needs blueman, Quickshell cannot ask for one.
Column {
    id: root
    required property var t
    required property var c
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var all: adapter?.enabled ? adapter.devices.values : []
    property var first: []               // connected when the list opened: a row must not move away under a second click
    readonly property var known: all.filter(d => d.paired || d.trusted).sort((a, b) => first.includes(b.address) - first.includes(a.address))
    readonly property var found: all.filter(d => !d.paired && !d.trusted && d.deviceName).slice(0, 8)
    spacing: 6

    Component.onCompleted: first = all.filter(d => d.connected).map(d => d.address)
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

    Repeater {
        model: Switches.here.filter(s => s.name === "bluetooth")
        Turn { required property var modelData; t: root.t; c: root.c; one: modelData; width: root.width }
    }
    Head { t: root.t; c: root.c; text: "your devices"; more: root.adapter?.enabled ? root.known.length || "none yet" : "bluetooth is off" }
    Column {
        visible: root.known.length > 0
        width: root.width
        Repeater {
            model: ScriptModel { values: root.known }
            Pick {
                required property var modelData
                t: root.t; c: root.c
                on: modelData.connected
                text: Notifs.clean(modelData.name, 40)
                note: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting ? "…"
                    : (modelData.connected ? "connected" : "connect") + (modelData.batteryAvailable ? ", " + Math.round(100 * modelData.battery) + "%" : "")
                onClicked: modelData.connected = !modelData.connected
            }
        }
    }
    Head {
        visible: root.adapter?.enabled ?? false
        t: root.t; c: root.c
        text: "new devices"
        more: root.adapter?.discovering ? "searching, stop" : "search"
        opens: true
        onClicked: root.adapter.discovering = !root.adapter.discovering
    }
    Column {
        visible: root.found.length > 0
        width: root.width
        Repeater {
            model: ScriptModel { values: root.found }
            Pick {
                required property var modelData
                t: root.t; c: root.c
                text: Notifs.clean(modelData.name, 40)
                note: modelData.pairing ? "pairing…" : "pair"
                onClicked: Switches.pair(modelData)
            }
        }
    }
}
