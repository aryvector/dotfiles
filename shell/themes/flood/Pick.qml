import QtQuick

// One line of a menu or a list. `on`: it is the one in use. In a menu the line under the pointer is lit.
Item {
    id: root
    required property var t
    required property var c
    property string sign
    property string text
    property string note
    property bool on: false
    property bool can: true
    property bool menu: false
    property int size: 26
    readonly property bool lit: on || menu && over.containsMouse
    signal clicked
    width: parent?.width ?? 0
    height: 54
    Sheet { visible: root.lit || over.containsMouse; anchors.fill: parent; fill: root.lit ? root.c.lit : root.c.ghost; seed: 8 }
    Sign { visible: root.sign; x: 14; anchors.verticalCenter: parent.verticalCenter; name: root.sign; ink: root.lit ? root.c.litFg : root.c.acc }
    Say { t: root.t; size: root.size; x: root.sign ? 56 : 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (root.note ? about.width + 32 : 16); text: root.text; color: root.lit ? root.c.litFg : root.c.fg }
    Say { id: about; t: root.t; size: root.size - 2; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, root.width * 0.6); text: root.note; color: root.lit ? root.c.litFg : root.c.muted }
    MouseArea { id: over; anchors.fill: parent; enabled: root.can; hoverEnabled: true; onClicked: root.clicked() }
}
