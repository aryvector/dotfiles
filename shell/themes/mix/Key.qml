import QtQuick

// A key cap with words after it. As a button it can be clicked.
Row {
    id: root
    required property var t
    required property var c
    property var keys: []          // one cap each
    property string label
    property bool button: false
    property bool lit: false
    property bool paper: false
    signal clicked
    spacing: 8
    Repeater {
        model: root.keys
        Rectangle {
            required property string modelData
            readonly property bool on: root.lit || over.containsMouse
            width: Math.max(30, cap.implicitWidth + 14); height: 30
            color: on ? root.paper ? root.c.paperFg : root.c.lit : "transparent"
            border { width: 2; color: root.paper ? root.c.paperSoft : root.c.muted }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 4; color: parent.border.color }
            Mono { id: cap; t: root.t; anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: parent.modelData; color: parent.on ? root.paper ? root.c.paper : root.c.ink : root.paper ? root.c.paperFg : root.c.fg }
            MouseArea { id: over; anchors.fill: parent; visible: root.button; hoverEnabled: true; onClicked: root.clicked() }
        }
    }
    Mono { visible: text; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.label; color: root.paper ? root.c.paperSoft : root.c.muted }
}
