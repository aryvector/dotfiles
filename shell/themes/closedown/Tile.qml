import QtQuick
import qs.services

// One switch of services/Switches.qml: a lamp, lit or not. The mark at its end, or a right click, opens what is behind it.
Rectangle {
    id: root
    required property var t
    required property var one
    property bool opens: false
    signal more
    readonly property color ink: one.on ? t.dark.onSlab : t.dark.fg
    height: 60
    color: one.on ? t.dark.slab : over.containsMouse ? t.dark.tile : t.dark.ghost
    Rectangle {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: 18
        antialiasing: true
        color: root.one.on ? root.t.dark.acc : "transparent"
        border { width: root.one.on ? 5 : 3; color: root.one.on ? root.ink : root.t.dark.dim }
    }
    Anton { t: root.t; x: 60; y: 9; width: parent.width - x - (root.opens ? 44 : 8); height: 26; text: root.one.label; color: root.ink; font { pixelSize: 22; letterSpacing: 0.6; capitalization: Font.AllUppercase } }
    Mono { t: root.t; x: 60; y: 35; width: parent.width - x - (root.opens ? 44 : 8); text: Switches.pressed === root.one ? "…" : root.one.detail; color: root.one.on || over.containsMouse ? root.ink : root.t.dark.muted; font.pixelSize: 14 }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : Switches.press(root.one.name)
    }
    Rectangle {
        visible: root.opens
        anchors.right: parent.right
        width: 40; height: parent.height
        color: mark.containsMouse ? root.ink : "transparent"
        Rectangle { width: 2; height: parent.height; color: root.one.on ? root.t.dark.lifted : root.t.dark.bg }
        Mono { t: root.t; anchors.centerIn: parent; text: "›"; font { pixelSize: 24; bold: true } color: !mark.containsMouse ? root.ink : root.one.on ? root.t.dark.slab : root.t.dark.bg }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
