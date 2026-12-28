import QtQuick
import Quickshell
import Quickshell.Networking
import qs.services

// Cable, Wi-Fi and VPN, and the Wi-Fi networks around. It searches only while it is on the screen.
Column {
    id: root
    required property var t
    required property var c
    readonly property var radio: Switches.radio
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
    spacing: 6

    Timer { running: true; interval: 1000; onTriggered: root.order = root.nets.map(net => net.name) }
    Component.onCompleted: if (radio) radio.scannerEnabled = true
    Component.onDestruction: { back(); if (radio) radio.scannerEnabled = false }

    Repeater {
        model: Switches.here.filter(s => ["ethernet", "wifi", "vpn"].includes(s.name))
        Turn { required property var modelData; t: root.t; c: root.c; one: modelData; width: root.width }
    }
    Head { visible: !!root.radio; t: root.t; c: root.c; text: "nearby"; more: Networking.wifiEnabled ? root.nets.length + " networks" : "wi-fi is off" }
    Column {
        id: list
        visible: root.nets.length > 0
        width: root.width
        Repeater {
            model: ScriptModel { values: root.nets }
            Column {
                id: net
                required property var modelData
                readonly property bool open: modelData.security === WifiSecurityType.Open || modelData.security === WifiSecurityType.Owe
                width: list.width
                Pick {
                    t: root.t; c: root.c
                    on: net.modelData.connected
                    sign: ["net1", "net2", "net"][Math.max(0, Math.min(2, Math.ceil(3 * net.modelData.signalStrength) - 1))]
                    text: Notifs.clean(net.modelData.name, 40)
                    note: net.modelData.stateChanging ? "…" : net.modelData.connected ? "in use" : net.modelData.known ? "known" : net.open ? "open" : ""
                    onClicked: {
                        if (net.modelData.connected) return;   // the switch above turns it off
                        if (net.modelData.known || net.open) return net.modelData.connect();
                        root.asked = root.asked === net.modelData ? null : net.modelData;
                    }
                }
                Field {
                    visible: root.asked === net.modelData
                    c: root.c; hot: true
                    width: parent.width
                    height: 64
                    onVisibleChanged: { word.clear(); if (visible) { root.before = root.before ?? word.Window.activeFocusItem; word.forceActiveFocus() } }
                    TextInput {
                        id: word
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        echoMode: TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "*"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.c.fg
                        font { family: root.t.fonts.mono; pixelSize: 28 }
                        onAccepted: { net.modelData.connectWithPsk(text); clear(); root.asked = null }
                        Keys.onEscapePressed: root.asked = null
                    }
                    Say { visible: !word.text; t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "password, then enter"; color: root.c.muted }
                }
                Connections { target: net.modelData; function onConnectionFailed() { Switches.say("wi-fi: that did not work, check the password"); if (!net.open) root.asked = net.modelData } }
            }
        }
    }
}
