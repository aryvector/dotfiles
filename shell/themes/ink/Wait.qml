import QtQuick

// What waits for you, on chartreuse. Nothing else has this colour.
Rectangle {
    id: root
    required property var k
    property alias text: words.text
    implicitWidth: words.implicitWidth + 12
    implicitHeight: 22
    color: k.c.acc
    Mono { id: words; k: root.k; anchors.centerIn: parent; color: root.k.c.onAcc; font.pixelSize: 15 }
}
