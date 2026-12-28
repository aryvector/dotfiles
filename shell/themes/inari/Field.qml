import QtQuick

// A place for a list, or for words that are typed (`hot` while they are): a line under them, red in use.
Item {
    id: root
    required property var c
    property bool hot: false
    default property alias content: inside.data
    property alias inner: inside
    Rectangle { visible: !root.hot; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: root.c.line }
    Slash { visible: root.hot; y1: root.height - 1; y2: y1; x2: root.width; thick: 4 }
    Item { id: inside; anchors { fill: parent; margins: 4 } clip: true }
}
