import QtQuick

// One line of a list to choose from. The one in use is the plate of light.
Rectangle {
    id: root
    required property var t
    property string text
    property string note
    property bool on: false
    signal clicked
    readonly property color ink: on ? t.dark.onPlate : t.dark.fg
    width: parent?.width ?? 0
    height: 46
    color: on ? t.dark.plate : over.containsMouse ? t.dark.rim : "transparent"
    border { width: on ? 0 : 2; color: t.dark.rim }
    Dot { t: root.t; x: 16; height: parent.height - 2; width: parent.width - 48 - about.width; text: root.text; color: root.ink }
    Dot { id: about; t: root.t; anchors { right: parent.right; rightMargin: 14 } height: parent.height - 2; text: root.note; color: root.on ? root.t.dark.onPlateSub : over.containsMouse ? root.t.dark.fg : root.t.dark.muted; font.pixelSize: 20 }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
