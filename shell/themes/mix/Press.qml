import QtQuick

// A button as wide as its place: a plate that is lit when it is on. `paper`: on a sheet of hers.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property bool on: false
    property bool paper: false
    readonly property color edge: paper ? c.paperLine : c.acc
    signal clicked
    implicitWidth: words.implicitWidth + 32
    width: implicitWidth
    height: 40
    color: on || over.pressed ? paper ? c.paperFg : c.lit : over.containsMouse ? paper ? c.paperPale : c.shade : paper ? c.paper : c.bg
    border { width: 2; color: edge }
    Mono { id: words; t: root.t; anchors.centerIn: parent; width: Math.min(implicitWidth, root.width - 12); text: root.text; color: root.on || over.pressed ? root.paper ? root.c.paper : root.c.ink : root.paper ? root.c.paperFg : root.c.fg }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
