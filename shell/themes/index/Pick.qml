import QtQuick

// One line of a list to choose from. The one in use has the mark of the page.
Item {
    id: root
    required property var s
    property string text
    property string note
    property bool on: false
    signal clicked
    width: parent?.width ?? 0
    height: 46
    Rectangle { visible: root.on || over.containsMouse; anchors.fill: parent; color: Qt.alpha(root.s.acc, 0.12) }
    Rectangle { visible: root.on; width: 3; height: parent.height; color: root.s.acc }
    Serif { x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42 - about.width; s: root.s; text: root.text }
    Mono { id: about; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } s: root.s; color: root.on || over.containsMouse ? root.s.accText : root.s.muted; font.pixelSize: 16; text: root.note }
    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.line }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
