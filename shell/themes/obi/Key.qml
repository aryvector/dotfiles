import QtQuick

// A key or a button in a thin frame, with what it does after it.
Row {
    id: root
    required property var t
    property color ink: t.dark.fg
    property color faint: t.dark.muted
    property color back: t.dark.bg       // under a button that the mouse is on, its letters
    property string key
    property string label
    property bool button: false
    property bool strong: false
    property real hair: 1
    signal clicked
    spacing: 8

    Rectangle {
        readonly property bool full: root.strong || over.containsMouse
        width: name.implicitWidth + 20; height: 30
        color: full ? root.ink : "transparent"
        border { width: Math.ceil(root.hair); color: full ? root.ink : root.faint }
        Mono { id: name; t: root.t; anchors.centerIn: parent; text: root.key; color: parent.full ? root.back : root.ink; font.pixelSize: 17 }
        MouseArea { id: over; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; onClicked: root.clicked() }
    }
    Mono { t: root.t; visible: text; anchors.verticalCenter: parent.verticalCenter; text: root.label; color: root.faint; font.pixelSize: 17 }
}
