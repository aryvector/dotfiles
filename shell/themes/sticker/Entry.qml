import QtQuick

// A line that can be chosen: the name, and a fact at its end. The one that is on is dark on paper and light at night.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property string sign
    property bool on: false
    property bool mark: true       // false: it does something, and is no choice
    property bool can: true
    readonly property bool lit: on && mark
    readonly property color ink: lit ? c.card : can ? c.fg : c.muted
    signal clicked
    width: parent?.width ?? 0
    height: 48
    Rectangle { anchors.fill: parent; visible: root.lit || over.containsMouse; color: root.lit ? root.c.fg : root.c.ghost }
    Sign { id: sign; visible: root.sign; x: 16; anchors.verticalCenter: parent.verticalCenter; size: 24; name: root.sign; color: root.ink }
    Txt { t: root.t; anchors { left: parent.left; leftMargin: root.sign ? 54 : 16; right: fact.left; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.text; color: root.ink }
    Txt { id: fact; t: root.t; width: Math.min(implicitWidth, root.width * 0.5); anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: root.note; color: root.lit ? root.c.card : root.c.muted; font.pixelSize: 19 }
    MouseArea { id: over; anchors.fill: parent; enabled: root.can; hoverEnabled: true; onClicked: root.clicked() }
}
