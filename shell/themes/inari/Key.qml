import QtQuick

// A key cap with words after it.
Row {
    id: root
    required property var t
    required property var c
    property string cap
    property string label
    property bool lit: false
    spacing: 12
    Plate {
        c: root.c
        on: root.lit
        width: Math.max(46, name.implicitWidth + 22); height: 42
        Mono { id: name; t: root.t; size: 22; bold: true; anchors.centerIn: parent; text: root.cap; color: root.lit ? root.c.litFg : root.c.fg }
    }
    Say { visible: text; t: root.t; size: 24; height: 42; verticalAlignment: Text.AlignVCenter; text: root.label; color: root.lit ? root.c.hot : root.c.fg }
}
