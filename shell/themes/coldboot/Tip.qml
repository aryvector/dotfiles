import QtQuick

// The word for what is under the pointer.
Rectangle {
    id: root
    required property var t
    required property var c
    property alias text: word.text
    width: word.implicitWidth + 24; height: 44
    color: c.pill
    border { width: 2; color: c.edge }
    Mono { id: word; t: root.t; anchors.centerIn: parent; color: root.c.fg }
}
