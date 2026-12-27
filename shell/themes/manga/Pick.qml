import QtQuick

// One line of a list to choose from, in spot colour when it is the one in use.
Rectangle {
    id: root
    required property var s
    property string text
    property string note
    property bool on: false
    signal clicked
    readonly property bool lit: over.containsMouse && !on
    width: parent?.width ?? 0
    height: 46
    color: on ? s.acc : lit ? s.fg : s.card
    Dela { x: 14; head: true; font.family: root.s.hand; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42 - about.width; elide: Text.ElideRight; s: root.s; color: root.on ? root.s.black : root.lit ? root.s.bg : root.s.fg; font.pixelSize: 20; text: root.text }
    Mono { id: about; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } s: root.s; color: root.on ? root.s.black : root.lit ? root.s.bg : root.s.muted; font.pixelSize: 15; text: root.note }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
