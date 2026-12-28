import QtQuick

// One line of a list to choose from. The one in use is the chosen row.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool on: false
    property bool can: true
    signal clicked
    width: parent?.width ?? 0
    height: 48
    color: on ? c.lit : over.containsMouse ? c.ghost : "transparent"
    Mono { t: root.t; x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 36 - about.width; text: root.text; color: root.on ? root.c.litFg : root.c.fg }
    Mono { id: about; t: root.t; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, root.width * 0.6); text: root.note; color: root.on ? root.c.litFg : root.c.muted }
    MouseArea { id: over; anchors.fill: parent; enabled: root.can; hoverEnabled: true; onClicked: root.clicked() }
}
