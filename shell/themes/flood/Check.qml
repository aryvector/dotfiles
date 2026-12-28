import QtQuick

// On: an open eye. Off: an empty ring.
Item {
    id: root
    required property var c
    property bool on: false
    property color ink: c.muted
    implicitWidth: 34; implicitHeight: 34
    width: 34; height: 34
    Rectangle { visible: !root.on; anchors { fill: parent; margins: 3 } radius: width / 2; color: "transparent"; border { width: 4; color: root.ink } }
    Eye { visible: root.on; anchors.centerIn: parent; c: root.c; r: 15; count: 2; socket: true }
}
