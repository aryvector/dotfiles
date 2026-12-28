import QtQuick

// A place for a list, or for words that are typed (`hot` while they are).
Item {
    id: root
    required property var c
    property bool hot: false
    default property alias content: inside.data
    property alias inner: inside
    Sheet { anchors { fill: parent; margins: 2 } fill: root.c.card; ink: root.hot ? root.c.acc : root.c.line; thick: 4; seed: 12; off: 1 }
    Item { id: inside; anchors { fill: parent; margins: 6 } clip: true }
}
