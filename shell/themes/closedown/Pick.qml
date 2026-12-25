import QtQuick

// One line of a list to choose from. The one in use is the light one.
Rectangle {
    id: root
    required property var t
    property string text
    property string note
    property bool on: false
    signal clicked
    readonly property color ink: on ? t.dark.onSlab : t.dark.fg
    width: parent?.width ?? 0
    height: 46
    color: on ? t.dark.slab : over.containsMouse ? t.dark.tile : t.dark.ghost
    Rectangle { visible: root.on; width: 8; height: parent.height; color: root.t.dark.acc }
    Anton { t: root.t; x: 22; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 48 - about.width; text: root.text; color: root.ink; font { pixelSize: 22; letterSpacing: 0.6 } }
    Mono { id: about; t: root.t; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.note; color: root.on || over.containsMouse ? root.ink : root.t.dark.muted }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
