import QtQuick

// A window in front of everything: a lit edge, and the glow around it.
Item {
    id: root
    required property var t
    required property var c
    property int pad: 20
    default property alias content: inside.data
    height: inside.childrenRect.height + 2 * pad
    Glow { lit: true }
    Rectangle { anchors { fill: parent; margins: -4 } color: root.c.ink }
    Rectangle { anchors.fill: parent; color: root.c.bg; border { width: 2; color: root.c.acc } }
    MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere
    Item { id: inside; x: root.pad; y: root.pad; width: parent.width - 2 * root.pad }
}
