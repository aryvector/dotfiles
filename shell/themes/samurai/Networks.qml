import QtQuick
import Quickshell
import Quickshell.Networking
import qs.services
import "kit.js" as Kit

// The networks around, what goes in and out, and the vpn. It searches only while it is on the screen.
Column {
    id: root
    required property var s
    readonly property var radio: Switches.radio
    readonly property var wired: Switches.here.find(one => one.name === "ethernet") ?? null
    property var order: null             // names, top to bottom. Fixed a second after opening, when the first results are in: a row must not move away under the pointer
    readonly property var nets: {
        const best = (radio && Networking.wifiEnabled ? radio.networks.values : []).filter(n => n.name)
            .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength).slice(0, 10);
        if (!order) return best;
        for (const net of best) if (!order.includes(net.name)) order.push(net.name);
        return best.sort((a, b) => order.indexOf(a.name) - order.indexOf(b.name));
    }
    property var asked: null             // the network that wants a password
    property var before: null            // what had the keys before the field for it
    onAskedChanged: if (!asked) back()
    function back() { before?.forceActiveFocus(); before = null }
    spacing: 10

    Timer { running: true; interval: 1000; onTriggered: root.order = root.nets.map(net => net.name) }
    Component.onCompleted: if (radio) radio.scannerEnabled = true
    Component.onDestruction: { back(); if (radio) radio.scannerEnabled = false }

    Pick { visible: !!root.wired; width: root.width; s: root.s; sign: "cable"; on: root.wired?.on ?? false; text: "cable"; note: root.wired?.detail ?? ""; onClicked: Switches.press("ethernet") }
    Flickable {
        width: root.width
        height: Math.min(contentHeight, 340)
        visible: root.nets.length > 0
        contentHeight: all.height
        clip: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: all
            width: parent.width
            spacing: 10
            Repeater {
                model: ScriptModel { values: root.nets }
                Column {
                    id: net
                    required property var modelData
                    readonly property bool open: modelData.security === WifiSecurityType.Open || modelData.security === WifiSecurityType.Owe
                    width: root.width
                    spacing: 6
                    Pick {
                        width: parent.width
                        s: root.s
                        on: net.modelData.connected
                        bars: Math.max(1, Math.round(4 * net.modelData.signalStrength))
                        text: Notifs.clean(net.modelData.name, 40)
                        note: net.modelData.stateChanging ? "one moment" : net.modelData.connected ? "connected" : net.modelData.known ? "saved" : net.open ? "open, not safe" : "locked"
                        locked: !net.open
                        onClicked: {
                            if (net.modelData.connected) return;   // the switch at the top turns it off
                            if (net.modelData.known || net.open) return net.modelData.connect();
                            root.asked = root.asked === net.modelData ? null : net.modelData;
                        }
                    }
                    Field {
                        id: word
                        visible: root.asked === net.modelData
                        width: parent.width
                        s: root.s
                        secret: true
                        hint: "password, then enter"
                        onVisibleChanged: { clear(); if (visible) { root.before = root.before ?? word.Window.activeFocusItem; word.take() } }
                        onAccepted: text => { net.modelData.connectWithPsk(text); clear(); root.asked = null }
                        onGone: root.asked = null
                    }
                    Connections { target: net.modelData; function onConnectionFailed() { Switches.say("wi-fi: that did not work, check the password"); if (!net.open) root.asked = net.modelData } }
                }
            }
        }
    }
    Mono { visible: !root.nets.length && !!root.radio; width: parent.width; height: 48; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.muted; text: Networking.wifiEnabled ? "looking for networks" : "wi-fi is off" }
    Item {
        width: root.width; height: 118
        Head { width: parent.width; s: root.s; text: Net.online ? `down ${Net.rate} mb/s` : "no connection"; note: `up ${Net.up} mb/s` }
        Row {
            id: past
            property var levels: Array(46).fill(0)       // since the list opened
            readonly property real most: Math.max(1, ...levels)
            Connections { target: Net; function onAtChanged() { past.levels = [...past.levels.slice(1), Number(Net.rate) + Number(Net.up)] } }
            y: 48
            Repeater {
                model: 46
                Item {
                    required property int index
                    width: root.width / 46; height: 62
                    Lean { anchors.bottom: parent.bottom; width: 9; by: 3; height: 5 + 56 * past.levels[parent.index] / past.most; fill: parent.index % 9 === 4 ? "#2bdcd2" : root.s.acc }
                }
            }
        }
    }
    Row {
        spacing: 12
        Repeater {
            model: Switches.here.filter(one => ["vpn", "bluetooth"].includes(one.name))
            Tile { required property var modelData; width: (root.width - 12) / 2; height: 62; s: root.s; one: modelData }
        }
    }
}
