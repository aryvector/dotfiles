import QtQuick

// How full something is, as a strip.
Item {
    id: root
    required property var c
    property real value: 0
    property bool high: value > 0.9   // more than is good
    property color ground: c.line
    property color ink: high ? c.hot : c.acc
    implicitHeight: 14
    height: 14
    Sheet { width: root.width; height: root.height; off: 1.2; seed: 9; fill: root.ground }
    Sheet { visible: width > 2; width: root.width * Math.max(0, Math.min(1, root.value || 0)); height: root.height; off: 1.2; seed: 9; fill: root.ink }
}
