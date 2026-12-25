import QtQuick

// The switch itself: on is chartreuse with the edge of a sticker.
Item {
    id: root
    required property var c
    property bool on: false
    implicitWidth: 58
    implicitHeight: 32
    Rectangle { visible: root.on; anchors { fill: parent; margins: -3 } radius: 19; color: root.c.edge }
    Rectangle { anchors.fill: parent; radius: 16; color: root.on ? root.c.acc : root.c.bg; border { width: 3; color: root.on ? root.c.ink : root.c.edge } }
    Rectangle { x: root.on ? parent.width - 26 : 6; y: 6; width: 20; height: 20; radius: 10; color: root.on ? root.c.ink : root.c.muted }
}
