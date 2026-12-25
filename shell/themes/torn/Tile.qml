import QtQuick
import qs.services

// One switch of services/Switches.qml. On, it is a plate of light that slid off its red shadow. The mark at its end, or a
// right click, opens what is behind it.
Item {
    id: root
    required property var t
    required property var one
    property bool opens: false
    signal more
    readonly property color ink: one.on ? t.dark.onPlate : t.dark.fg
    height: 60
    Rectangle { visible: root.one.on; x: 6; y: 6; width: parent.width; height: parent.height; color: root.t.dark.hot }
    Rectangle {
        anchors.fill: parent
        color: root.one.on ? root.t.dark.plate : over.containsMouse ? root.t.dark.rim : "transparent"
        border { width: root.one.on ? 0 : 2; color: root.t.dark.rim }
    }
    Dot { t: root.t; x: 16; y: 2; width: parent.width - x - (root.opens ? 44 : 8); height: 32; text: root.one.label; color: root.ink }
    Dot { t: root.t; x: 16; y: 31; width: parent.width - x - (root.opens ? 44 : 8); height: 26; text: Switches.pressed === root.one ? "…" : root.one.detail; color: root.one.on ? root.t.dark.onPlateSub : over.containsMouse ? root.t.dark.fg : root.t.dark.muted; font.pixelSize: 20 }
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
        Rectangle { width: 2; height: parent.height; color: root.one.on ? root.t.dark.onPlateSub : root.t.dark.rim }
        Dot { t: root.t; anchors.centerIn: parent; text: "▸"; color: !mark.containsMouse ? root.ink : root.one.on ? root.t.dark.plate : root.t.dark.onPlate }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
