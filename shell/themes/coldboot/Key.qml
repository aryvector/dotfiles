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
        width: Math.max(44, name.implicitWidth + 20); height: 42
        Mono { id: name; t: root.t; x: Math.round((parent.width - width) / 2) - 1; y: 2; text: root.cap; color: root.c.fg }
    }
    Mono { visible: text; t: root.t; y: 2; text: root.label; color: root.lit ? root.c.hot : root.c.fg }
}
