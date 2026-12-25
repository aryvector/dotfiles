import QtQuick

// One line of a list to choose from. The one in use is lit.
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
    color: over.containsMouse ? c.ghost : c.bg
    border { width: 1; color: on ? c.acc : c.line }
    Mono { t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42 - about.width; text: root.text; color: root.on ? root.c.acc : root.c.fg }
    Mono { id: about; t: root.t; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.note; color: root.c.muted; font.pixelSize: 14 }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
