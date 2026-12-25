import QtQuick

// A line that can be chosen: a round mark, the name, and a fact at its end.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool on: false
    property bool mark: true       // false: it does something, and is no choice
    signal clicked
    width: parent?.width ?? 0
    height: 40
    Rectangle { visible: over.containsMouse; anchors { fill: parent; leftMargin: -8; rightMargin: -8; topMargin: 1; bottomMargin: 1 } radius: 12; color: root.c.raised }
    Rectangle { visible: root.mark; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: root.on ? root.t.dark.acc : "transparent"; border { width: 3; color: root.on ? root.c.edge : root.c.muted } }
    Mono { t: root.t; anchors { left: parent.left; leftMargin: root.mark ? 34 : 4; right: fact.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.text; color: root.c.fg; font { pixelSize: 15; bold: root.on } }
    Mono { id: fact; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.note; color: root.on ? root.c.accText : root.c.muted; font.pixelSize: 14 }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
