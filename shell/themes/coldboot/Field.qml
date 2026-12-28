import QtQuick

// A sunk place for a list, words or a picture.
Rectangle {
    id: root
    required property var c
    default property alias content: inside.data
    property alias inner: inside
    color: c.card
    border { width: 2; color: c.edge }
    Rectangle { x: 2; y: 2; width: root.width - 4; height: 2; color: root.c.rim }
    Rectangle { x: 2; y: 2; width: 2; height: root.height - 4; color: root.c.rim }
    Item { id: inside; anchors { fill: parent; margins: 4 } clip: true }
}
