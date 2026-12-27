import QtQuick
import qs.services

// One switch of services/Switches.qml: a lit plate while it is on. ">" or a right click opens what is behind it.
Rectangle {
    id: root
    required property var t
    required property var c
    required property var one
    property bool opens: false
    signal more
    readonly property color ink: one.on ? c.onAcc : c.fg
    height: 70
    color: one.on ? c.acc : over.containsMouse ? c.ghost : c.bg
    border { width: 2; color: c.acc }
    Column {
        x: 16; y: 8
        width: parent.width - 28 - (root.opens ? 34 : 0)
        Mono { t: root.t; width: parent.width; text: root.one.label; color: root.ink }
        Mono { t: root.t; width: parent.width; text: Switches.pressed === root.one ? "…" : root.one.detail; color: root.one.on ? root.c.deep : root.c.muted }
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
        Rectangle { anchors { fill: parent; margins: 2 } visible: mark.containsMouse; color: root.one.on ? root.c.lit : root.c.shade }
        Sign { anchors.centerIn: parent; name: "arr"; ink: root.ink }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
