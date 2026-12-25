import QtQuick

Rectangle {
    id: root
    required property var k
    property alias text: label.text
    property bool on: false
    property color ink: k.c.fg
    implicitWidth: Math.max(26, label.implicitWidth + 14)
    implicitHeight: 26
    color: on ? ink : "transparent"
    border { width: 2; color: ink }
    Mono { id: label; k: root.k; anchors.centerIn: parent; color: root.on ? (Qt.colorEqual(root.ink, root.k.dark.fg) ? root.k.dark.bg : root.k.dark.fg) : root.ink; font { pixelSize: 15; bold: true } }
}
