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
    spacing: 10

    Component.onCompleted: first = all.filter(d => d.connected).map(d => d.address)
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

    Repeater {
        model: Switches.here.filter(one => one.name === "bluetooth")
        Tile { required property var modelData; s: root.s; one: modelData; width: root.width; height: 62 }
    }
    Head { width: parent.width; s: root.s; text: "your devices"; note: root.adapter?.enabled ? root.known.length || "none yet" : "bluetooth is off" }
    Repeater {
        model: ScriptModel { values: root.known }
        Pick {
            required property var modelData
            readonly property bool busy: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
            width: root.width
            s: root.s
            sign: "bt"
            on: modelData.connected
            text: Notifs.clean(modelData.name, 40)
            note: busy ? "one moment" : (modelData.connected ? "connected" : "click to connect") + (modelData.batteryAvailable ? ", battery " + Math.round(100 * modelData.battery) + " %" : "")
            onClicked: modelData.connected = !modelData.connected
        }
    }
    Head {
        visible: root.adapter?.enabled ?? false
        width: parent.width
        s: root.s
        text: "new devices"
        note: root.adapter?.discovering ? "searching, stop" : "search"
        link: true
        onClicked: root.adapter.discovering = !root.adapter.discovering
    }
    Repeater {
        model: ScriptModel { values: root.found }
        Pick {
            required property var modelData
            width: root.width
            s: root.s
            sign: "plus"
            text: Notifs.clean(modelData.name, 40)
            note: modelData.pairing ? "one moment" : "click to pair"
            onClicked: Switches.pair(modelData)
        }
    }
}
