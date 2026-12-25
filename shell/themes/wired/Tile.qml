import QtQuick
import qs.services

// One switch of services/Switches.qml: its edge is lit while it is on. ">" or a right click opens what is behind it.
Rectangle {
    id: root
    required property var t
    required property var c
    required property var one
    property bool opens: false
    signal more
    height: 58
    color: over.containsMouse ? c.ghost : c.bg
    border { width: 1; color: one.on ? c.acc : c.line }
    Column {
        x: 14; y: 8
        width: parent.width - 28 - (root.opens ? 26 : 0)
        Mono { t: root.t; width: parent.width; text: root.one.label; color: root.one.on ? root.c.acc : root.c.fg }
        Mono { t: root.t; width: parent.width; text: Switches.pressed === root.one ? "…" : root.one.detail; color: root.c.muted; font.pixelSize: 14 }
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
        Rectangle { anchors { fill: parent; margins: 1 } visible: mark.containsMouse; color: root.c.acc }
        Dot { t: root.t; anchors.centerIn: parent; text: ">"; color: mark.containsMouse ? root.c.onAcc : root.c.muted; font.pixelSize: 32 }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
