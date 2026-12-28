import QtQuick
import qs.services

// One switch of services/Switches.qml, pressed in and ticked while it is on.
Plate {
    id: root
    required property var t
    required property var one
    on: one.on
    hot: over.containsMouse
    height: 88
    Check { c: root.c; x: 18; anchors.verticalCenter: parent.verticalCenter; on: root.one.on }
    Column {
        x: 60; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 76
        Mono { t: root.t; width: parent.width; text: root.one.label; color: root.c.fg }
        Mono { t: root.t; width: parent.width; text: Switches.pressed === root.one ? "…" : root.one.detail; color: root.c.muted }
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Switches.press(root.one.name) }
}
