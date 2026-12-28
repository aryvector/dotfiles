import QtQuick

// The word for what is under the pointer.
Slab {
    id: root
    required property var t
    required property var c
    property alias text: word.text
    width: word.implicitWidth + 48; height: 46
    lean: 12
    fill: c.ground
    ink: c.rim; thick: 2
    Say { id: word; t: root.t; size: 23; anchors.centerIn: parent; color: root.c.onGround }
}
