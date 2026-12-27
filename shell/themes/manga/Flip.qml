import QtQuick
import qs.services

// One switch of services/Switches.qml: spot colour when it is on. The mark in its corner, or a right click, opens what is behind it.
Rectangle {
    id: root
    required property var s
    required property var one
    property bool opens: false
    signal more
    readonly property bool on: one.on
    height: 86
    color: on ? s.acc : over.containsMouse ? s.line : "transparent"
    border { width: 3; color: !on ? over.containsMouse ? s.fg : s.muted : s.bg === s.black ? s.acc : s.fg }
    Dela { id: name; head: true; font.family: root.s.hand; x: 14; y: 15; s: root.s; color: root.on ? root.s.black : over.containsMouse ? root.s.fg : root.s.muted; width: parent.width - 28; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13; font.pixelSize: 20; text: root.one.label }
    Mono { x: 14; y: 53; width: parent.width - 28; s: root.s; color: root.on ? root.s.black : over.containsMouse ? root.s.fg : root.s.muted; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13; font { pixelSize: 15; bold: root.on } text: Switches.pressed === root.one ? "…" : root.one.detail }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : Switches.press(root.one.name)
    }
    Rectangle {
        visible: root.opens
        anchors { right: parent.right; top: parent.top; margins: 3 }
        width: 38; height: 38
        color: !mark.containsMouse ? "transparent" : root.on ? root.s.black : root.s.fg
        Dela { anchors.centerIn: parent; s: root.s; color: mark.containsMouse ? (root.on ? root.s.acc : root.s.bg) : root.on ? root.s.black : root.s.fg; font.pixelSize: 24; text: "›" }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
