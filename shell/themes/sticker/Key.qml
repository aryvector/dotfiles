import QtQuick

// The cap of a key.
Item {
    id: root
    required property var t
    property string text
    property bool on: false
    property real size: 14
    readonly property var c: t.dark
    implicitWidth: Math.max(implicitHeight, name.implicitWidth + size * 1.2)
    implicitHeight: size * 2.1
    Rectangle { y: 3; width: parent.width; height: parent.height; radius: root.size * 0.56; color: root.c.ink }
    Rectangle { anchors.fill: parent; radius: root.size * 0.56; color: root.on ? root.c.acc : root.c.cream; border { width: 2; color: root.c.ink } }
    Mono { id: name; t: root.t; anchors.centerIn: parent; text: root.text; color: root.c.ink; font { pixelSize: root.size; bold: true } }
}
