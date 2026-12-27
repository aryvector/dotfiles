import QtQuick

// The x that takes something away.
Rectangle {
    id: root
    required property var t
    required property var c
    property color ink: c.fg
    signal clicked
    width: 30; height: 30
    color: over.containsMouse ? c.lit : "transparent"
    Sign { anchors.centerIn: parent; name: "cross"; ink: over.containsMouse ? root.c.ink : root.ink }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
