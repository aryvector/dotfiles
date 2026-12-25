import QtQuick

// A sheet in front of everything: paper edge, and its second field slipped aside in red.
Item {
    id: root
    required property var t
    required property var c
    property int pad: 20
    property bool flat: false       // one of several beside each other
    default property alias content: inside.data
    height: inside.childrenRect.height + 2 * pad
    Rectangle { visible: !root.flat; x: 14; y: 14; width: parent.width; height: parent.height; color: root.c.acc }
    Rectangle { anchors.fill: parent; color: root.c.bg; border { width: 2; color: root.c.fg } }
    MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere
    Item { id: inside; x: root.pad; y: root.pad; width: parent.width - 2 * root.pad }
}
