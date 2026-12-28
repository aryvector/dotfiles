import QtQuick

// One line of a menu or a list. `on`: it is the one in use. In a menu the line under the pointer is lit, as it was then.
Rectangle {
    id: root
    required property var t
    required property var c
    property string art
    property real artSize: 1
    property string text
    property string note
    property bool on: false
    property bool menu: false
    readonly property bool lit: on || menu && over.containsMouse
    signal clicked
    width: parent?.width ?? 0
    height: 44
    color: lit ? c.lit : over.containsMouse ? c.ghost : "transparent"
    Art { id: sign; visible: root.art; x: 10; anchors.verticalCenter: parent.verticalCenter; name: root.art; size: root.artSize; night: !!root.c.night !== root.lit }
    Mono { t: root.t; x: root.art ? 56 : 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (root.note ? about.width + 28 : 12); text: root.text; color: root.lit ? root.c.litFg : root.c.fg }
    Mono { id: about; t: root.t; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.note; color: root.lit ? root.c.litFg : root.c.muted }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
