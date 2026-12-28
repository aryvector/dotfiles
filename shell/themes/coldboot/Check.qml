import QtQuick

// A box, and a red tick in it.
Rectangle {
    id: root
    required property var c
    property bool on: false
    width: 26; height: 26
    color: c.card
    border { width: 2; color: c.edge }
    Sign { visible: root.on; anchors.centerIn: parent; name: "tick"; ink: root.c.hot }
}
