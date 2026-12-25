import QtQuick

// A box of the desktop. It hangs on the pole by a line with an insulator at its end.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property string more
    property bool calm: false
    default property alias content: inside.data
    width: 704
    height: head.height + inside.childrenRect.height + 28
    color: c.bg
    border { width: 1; color: c.line }
    Rectangle { x: -60; y: 23; width: 52; height: 2; color: root.c.muted }
    Rectangle { x: -8; y: 20; width: 8; height: 8; color: root.c.wire }
    Head { id: head; t: root.t; c: root.c; x: 20; width: parent.width - 40; text: root.text; more: root.more; calm: root.calm }
    Item { id: inside; x: 20; y: head.height + 12; width: parent.width - 40 }
}
