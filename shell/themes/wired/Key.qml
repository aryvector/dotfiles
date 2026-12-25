import QtQuick

// Key caps with words after them. As a button they can be clicked.
Row {
    id: root
    required property var t
    required property var c
    property var keys: []          // one cap each
    property string label
    property bool button: false
    property bool lit: false
    signal clicked
    spacing: 8

    Repeater {
        model: root.keys
        Rectangle {
            required property string modelData
            readonly property bool full: root.lit || over.containsMouse
            width: cap.implicitWidth + 14; height: 24
            color: full ? root.c.acc : root.c.bg
            border { width: 1; color: full ? root.c.acc : root.c.muted }
            Dot { id: cap; t: root.t; anchors { centerIn: parent; verticalCenterOffset: -1 } text: parent.modelData; color: parent.full ? root.c.onAcc : root.c.fg }
            MouseArea { id: over; anchors.fill: parent; visible: root.button; hoverEnabled: true; onClicked: root.clicked() }
        }
    }
    Mono { visible: text; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.label; color: root.c.muted; font.pixelSize: 14 }
}
