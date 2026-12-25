import QtQuick
import qs.services

// One switch of services/Switches.qml. The mark at its end, or a right click, opens what is behind it.
Slant {
    id: root
    required property var t
    required property var one
    property bool opens: false
    signal more
    readonly property color ink: one.on ? t.dark.bg : t.dark.fg
    height: 58
    Rectangle {
        anchors.fill: parent
        antialiasing: true
        color: root.one.on ? root.t.dark.acc : over.containsMouse ? root.t.dark.line : "transparent"
        border { width: root.one.on && !over.containsMouse ? 0 : 2; color: root.one.on || over.containsMouse ? root.t.dark.fg : root.t.dark.muted }
    }
    Item {
        x: 18
        width: parent.width - 36 - (root.opens ? 24 : 0)
        height: parent.height
        Slant {
            lean: -root.lean
            y: 7; height: 24
            Display { t: root.t; text: root.one.label; font.pixelSize: 24; color: root.ink }
        }
        Mono {
            t: root.t; up: true
            y: 33
            width: parent.width
            elide: Text.ElideRight
            text: Switches.pressed === root.one ? "…" : root.one.detail
            color: root.one.on ? "#2f3d00" : root.t.dark.muted
        }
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
        width: 48; height: parent.height
        Rectangle { anchors.fill: parent; antialiasing: true; color: root.one.on ? root.t.dark.bg : root.t.dark.fg; visible: mark.containsMouse }
        Display { t: root.t; anchors.centerIn: parent; text: "›"; font.pixelSize: 34; color: !mark.containsMouse ? root.ink : root.one.on ? root.t.dark.acc : root.t.dark.bg }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
