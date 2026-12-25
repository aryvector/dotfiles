import QtQuick

// A sheet in front of everything: lit edge, a hard block behind it, and the line it hangs on.
Item {
    id: root
    required property var t
    required property var c
    property int pad: 20
    property real hook: -1          // where the line is, from the left; none below 0
    property int drop: 16
    property bool flat: false       // one of several beside each other, or beside the launcher
    default property alias content: inside.data
    height: inside.childrenRect.height + 2 * pad
    Rectangle { visible: root.hook >= 0; x: root.hook - 1; y: -root.drop; width: 2; height: root.drop; color: root.flat ? root.c.muted : root.c.tone }
    Rectangle { visible: !root.flat; x: 12; y: 12; width: parent.width; height: parent.height; color: root.c.dim }
    Rectangle { anchors.fill: parent; color: root.c.bg; border { width: root.flat ? 1 : 2; color: root.flat ? root.c.line : root.c.tone } }
    MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere
    Item { id: inside; x: root.pad; y: root.pad; width: parent.width - 2 * root.pad }
}
