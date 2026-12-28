import QtQuick
import "cut.js" as Shapes

// A value from 0 to 1 as a fuse, and the flame is where it burns: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    required property var c
    property real value: 0
    property bool dim: false
    property bool fixed: false        // only shows
    signal moved(real value)
    readonly property real way: width - 40
    readonly property real part: Math.max(0, Math.min(1, value || 0))
    implicitHeight: 56
    height: 56
    opacity: dim ? 0.5 : 1
    Sheet { x: 20; y: 38; width: root.way; height: 10; off: 1; seed: 5; fill: root.c.line }
    Sheet { visible: width > 2; x: 20; y: 38; width: root.way * root.part; height: 10; off: 1; seed: 5; fill: root.c.acc }
    Item {
        x: 20 + root.way * root.part; y: 50
        Cut { path: Shapes.flame(44, over.containsMouse || over.pressed ? 50 : 44); fill: root.c.steps ? root.c.ink : root.c.flame }
        Cut { y: -2; path: Shapes.flame(25, 27); fill: root.c.steps ? root.c.eye : root.c.flame2 }
    }
    MouseArea {
        id: over
        anchors.fill: parent
        enabled: !root.fixed
        hoverEnabled: true
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, (x - 20) / root.way))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => { if (pressed) go(event.x) }
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
