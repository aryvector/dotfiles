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
    signal clicked
    spacing: 8

    Repeater {
        model: root.keys
        Rectangle {
            required property string modelData
            width: Math.max(30, cap.implicitWidth + 16); height: 26
            color: root.lit ? root.c.acc : over.containsMouse ? root.c.fg : "transparent"
            border { width: root.lit ? 0 : 1; color: root.c.muted }
            Mono { id: cap; t: root.t; anchors.centerIn: parent; text: parent.modelData; color: root.lit ? root.t.dark.onAcc : over.containsMouse ? root.c.bg : root.c.fg; font { pixelSize: 14; bold: true } }
            MouseArea { id: over; anchors.fill: parent; visible: root.button; hoverEnabled: true; onClicked: root.clicked() }
        }
    }
    Mono { visible: text; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.label; color: root.c.muted }
}
