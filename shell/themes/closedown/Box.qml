import QtQuick

// A block of the card: solid, so the lines of the card stop at it.
Rectangle {
    id: root
    property var t
    property var c
    property string head
    property string note
    default property alias content: inside.data
    width: 552; height: 388
    color: c.bg
    Item {
        id: inside
        x: 16; y: 16; width: 520; height: root.height - 32
        Mono { id: name; t: root.t; color: root.c.muted; font.pixelSize: 18; height: 26; text: "// " + root.head }
        Mono { t: root.t; color: root.c.muted; font.pixelSize: 18; height: 26; anchors.right: parent.right; width: Math.min(implicitWidth, parent.width - name.width - 20); text: root.note }
    }
}
