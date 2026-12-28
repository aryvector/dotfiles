import QtQuick

// A value from 0 to 1 as a cut, with the light at its end: click, drag or turn the wheel.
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
    Rectangle { x: 20; y: root.height / 2 - 1; width: root.way; height: 2; color: root.c.muted; opacity: 0.4 }
    Slash { visible: root.part > 0.01; x1: 20; y1: root.height / 2; x2: 20 + root.way * root.part; y2: y1; thick: over.containsMouse ? 10 : 8; core: root.c.trail }
    Star { x: 20 + root.way * root.part; y: root.height / 2; r: over.containsMouse || over.pressed ? 28 : 23; ink: root.c.trail }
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
