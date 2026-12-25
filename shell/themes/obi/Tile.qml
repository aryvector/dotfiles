import QtQuick
import qs.services

// One switch of services/Switches.qml: on, it has the band at its edge and a frame in ink. The mark at its end, or a right click, opens what is behind it.
Rectangle {
    id: root
    required property var t
    required property var c
    required property var one
    property bool opens: false
    signal more
    readonly property string name: ({ ethernet: "Network", wifi: "Wi-Fi", bluetooth: "Bluetooth", vpn: "VPN", quiet: "Do not disturb", night: "Night light", light: "Ink or paper", awake: "Stay awake" })[one.name] ?? one.label
    height: 54
    color: "transparent"
    border { width: 1; color: one.on || one.name === "light" || over.containsMouse ? c.fg : c.muted }
    Rectangle { visible: root.one.on; width: 8; height: parent.height; color: root.c.obi }

    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : Switches.press(root.one.name)
    }
    Serif { id: label; t: root.t; x: 22; anchors.verticalCenter: parent.verticalCenter; text: root.name; color: root.c.fg; font { pixelSize: 22; underline: over.containsMouse } }
    Mono {
        t: root.t
        anchors { left: label.right; leftMargin: 12; right: parent.right; rightMargin: root.opens ? 36 : 14; verticalCenter: parent.verticalCenter }
        horizontalAlignment: Text.AlignRight
        text: Switches.pressed === root.one ? "…" : root.one.name === "light" ? root.one.on ? "paper" : "ink" : root.one.detail.replace("mullvad · ", "")
        color: root.one.on || root.one.name === "light" ? root.c.acc : root.c.muted
        font.pixelSize: 16
    }
    Rectangle {
        visible: root.opens
        anchors.right: parent.right
        width: 32; height: parent.height
        color: mark.containsMouse ? root.c.fg : "transparent"
        Mono { t: root.t; anchors.centerIn: parent; text: "›"; font.pixelSize: 20; color: mark.containsMouse ? root.c.bg : root.c.fg }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
