import QtQuick

// The word for what is under the pointer: black in both looks.
Sheet {
    id: root
    required property var t
    required property var c
    property alias text: word.text
    width: word.implicitWidth + 32; height: 46
    seed: 6
    fill: c.ground
    ink: c.steps ? c.eye : c.rimOff; thick: 3
    Say { id: word; t: root.t; size: 22; anchors.centerIn: parent; color: root.c.onGround }
}
