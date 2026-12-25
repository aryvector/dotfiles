import QtQuick

// One line of a list to choose from, set like a line of the contents: name, dots, what it is. The one in use has the ribbon.
MouseArea {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool on: false
    width: parent?.width ?? 0
    height: 46
    hoverEnabled: true
    Rectangle { visible: root.on; x: -40; width: 26; height: 20; anchors.verticalCenter: parent.verticalCenter; color: root.c.obi }
    Serif { id: name; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - about.width - 40); text: root.text; color: root.c.fg; font { pixelSize: 23; underline: root.containsMouse } }
    Dashes { x: name.width + 12; y: 29; width: Math.max(0, about.x - x - 12); pattern: [1, 2]; weight: 2; color: root.c.dots }
    Mono { id: about; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: 2 } text: root.note; color: root.on ? root.c.acc : root.c.muted; font.pixelSize: 16 }
}
