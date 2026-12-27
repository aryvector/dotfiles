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
    height: 42
    Rectangle { visible: over.containsMouse; anchors { fill: parent; leftMargin: -8; rightMargin: -8; topMargin: 1; bottomMargin: 1 } radius: 15; color: root.c.raised }
    Rectangle {
        visible: root.mark
        anchors.verticalCenter: parent.verticalCenter
        width: 24; height: 24; radius: 12
        color: root.on ? root.c.acc : "transparent"
        border { width: 3; color: root.on ? root.c.line : root.c.fg }
        Sign { visible: root.on; anchors.centerIn: parent; name: "tick"; size: 18; thick: 3.6; color: root.c.onAcc }
    }
    Word { t: root.t; anchors { left: parent.left; leftMargin: root.mark ? 38 : 4; right: fact.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.text; color: root.c.fg; font.pixelSize: 19 }
    Word { id: fact; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.note; color: root.on ? root.c.accText : root.c.muted; font.pixelSize: 17 }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
