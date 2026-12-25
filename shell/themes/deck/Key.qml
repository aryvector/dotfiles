import QtQuick

Rectangle {
    id: root
    required property var k
    property alias text: label.text
    property alias size: label.font.pixelSize
    property bool on: false
    implicitWidth: Math.max(30, label.implicitWidth + 16)
    implicitHeight: 28
    color: on ? k.c.acc : k.c.card
    border { width: 1; color: on ? k.c.acc : k.c.muted }
    Mono { id: label; k: root.k; anchors.centerIn: parent; color: root.on ? root.k.c.onAcc : root.k.c.fg; font { pixelSize: 14; bold: root.on } }
}
