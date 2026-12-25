import QtQuick

// One line of a list to choose from. The one in use is printed in reverse.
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
    color: on ? c.fg : over.containsMouse ? c.ghost : c.bg
    border { width: on ? 0 : 1; color: c.line }
    Rectangle { visible: root.on; width: 8; height: parent.height; color: root.c.acc }
    Mono { t: root.t; x: 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 48 - about.width; text: root.text; color: root.on ? root.c.bg : root.c.fg; font.bold: true }
    Mono { id: about; t: root.t; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.note; color: root.on ? root.c.back : root.c.muted; font.pixelSize: 14 }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
