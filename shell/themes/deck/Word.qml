import QtQuick
import qs.services

// The word for the pointer, on a lit plate.
BarWord {
    id: root
    required property var k
    look: Rectangle {
        property alias text: says.text
        width: says.implicitWidth + 26; height: 32
        color: root.k.c.accText
        Mono { id: says; k: root.k; anchors.centerIn: parent; color: root.k.c.bg; font.bold: true }
    }
}
