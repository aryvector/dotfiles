import QtQuick

// One line of a list to choose from. The one in use stands on a lit plate with a heart.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool on: false
    signal clicked
    width: parent?.width ?? 0
    height: 44
    color: on ? c.acc : over.containsMouse ? c.ghost : c.bg
    border { width: on ? 0 : 2; color: c.ghost }
    Hearts { id: heart; visible: root.on; x: 8; anchors.verticalCenter: parent.verticalCenter; count: 1; size: 11; value: 1; on: "on" }
    Mono { t: root.t; x: root.on ? 44 : 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 30 - about.width; text: root.text; color: root.on ? root.c.onAcc : root.c.fg }
    Mono { id: about; t: root.t; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.note; color: root.on ? root.c.onAcc : root.c.muted }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
