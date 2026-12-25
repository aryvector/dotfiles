import QtQuick
import qs.services

// One switch of services/Switches.qml: printed in reverse while it is on. ">" or a right click opens what is behind it.
Rectangle {
    id: root
    required property var t
    required property var c
    required property var one
    property bool opens: false
    signal more
    readonly property color ink: one.on ? c.bg : c.fg
    height: 58
    color: one.on ? c.fg : over.containsMouse ? c.ghost : c.bg
    border { width: one.on ? 0 : 1; color: c.muted }
    Rectangle { visible: root.one.on; width: 8; height: parent.height; color: root.c.acc }
    Column {
        x: 20; y: 7
        width: parent.width - 32 - (root.opens ? 26 : 0)
        Mono { t: root.t; width: parent.width; text: root.one.label; color: root.ink; font.bold: true }
        Mono { t: root.t; width: parent.width; text: Switches.pressed === root.one ? "…" : root.one.detail; color: root.one.on ? root.c.back : root.c.muted; font.pixelSize: 14 }
    }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : Switches.press(root.one.name)
    }
    Item {
        visible: root.opens
        anchors.right: parent.right
        width: 40; height: parent.height
        Rectangle { anchors.fill: parent; visible: mark.containsMouse; color: root.c.acc }
        Mono { t: root.t; anchors.centerIn: parent; text: ">"; color: mark.containsMouse ? root.t.dark.onAcc : root.ink; font { pixelSize: 22; bold: true } }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
