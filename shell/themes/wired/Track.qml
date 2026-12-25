import QtQuick

// A value from 0 to 1 as lit cells: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    required property var c
    property real value: 0
    property bool dim: false
    property bool fixed: false           // only shows
    signal moved(real value)
    height: 12
    Seg { c: root.c; count: Math.floor((root.width + 4) / 14); lit: Math.min(count, Math.ceil(root.value * count - 0.01)); ink: root.dim ? root.c.muted : root.c.tone }
    MouseArea {
        anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
        enabled: !root.fixed
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
