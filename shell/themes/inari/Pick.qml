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
    Slab { visible: root.lit || over.containsMouse; anchors.fill: parent; lean: 14; fill: root.lit ? root.c.lit : root.c.ghost; }
    Sign { visible: root.sign; x: 22; anchors.verticalCenter: parent.verticalCenter; name: root.sign; size: 26; ink: root.lit ? root.c.litFg : root.c.fg; hole: root.lit ? root.c.lit : root.c.bg; spot: root.lit ? root.c.onLit : root.c.acc }
    Say { t: root.t; size: root.size; x: root.sign ? 64 : 26; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (root.note ? about.width + 32 : 16); text: root.text; color: root.lit ? root.c.litFg : root.c.fg }
    Say { id: about; t: root.t; size: root.size - 2; anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, root.width * 0.6); text: root.note; color: root.lit ? root.c.litFg : root.c.muted }
    MouseArea { id: over; anchors.fill: parent; enabled: root.can; hoverEnabled: true; onClicked: root.clicked() }
}
