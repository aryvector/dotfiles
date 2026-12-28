import QtQuick

// How full something is: a cut that reaches as far.
Item {
    id: root
    required property var c
    property real value: 0
    property bool high: value > 0.9   // more than is good
    property color ground: c.muted
    property color ink: high ? c.hot : c.red
    property bool star: false
    readonly property real part: Math.max(0, Math.min(1, value || 0))
    implicitHeight: 14
    height: 14
    Rectangle { y: root.height / 2 - 1; width: root.width; height: 2; color: root.ground; opacity: 0.4 }
    Slash { visible: root.part > 0.01; y1: root.height / 2; y2: y1; x2: root.width * root.part; thick: 7; ink: root.ink; core: root.c.trail }
    Star { visible: root.star; x: root.width * root.part; y: root.height / 2; r: 16; ink: root.c.trail }
}
