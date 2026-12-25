import QtQuick

// A value from 0 to 1 as the track of a song: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    required property var c
    property real value: 0
    property bool dim: false
    property bool fixed: false           // only shows
    signal moved(real value)
    readonly property real end: width * Math.max(0, Math.min(1, value))
    height: 22
    Rectangle { y: 10; width: parent.width; height: 2; color: root.c.muted }
    Rectangle { y: 7; width: root.end; height: 8; color: root.dim ? root.c.muted : root.c.fg }
    Rectangle { x: root.end - 4; width: 8; height: 22; color: root.dim ? root.c.muted : root.c.fg }
    MouseArea {
        anchors { fill: parent; topMargin: -5; bottomMargin: -5 }
        enabled: !root.fixed
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
