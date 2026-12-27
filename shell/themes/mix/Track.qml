import QtQuick
import qs.core

// A value from 0 to 1 in ten hearts: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    required property var c
    property real value: 0
    property bool dim: false
    property bool fixed: false           // only shows
    property bool paper: false
    signal moved(real value)
    readonly property int count: Math.max(3, Math.min(10, Math.floor((width + 6) / 32)))
    height: 30
    Hearts { anchors.verticalCenter: parent.verticalCenter; size: 11; gap: 5; count: root.count; value: Math.min(1, root.value); opacity: root.dim ? 0.5 : 1; on: root.paper || root.c.onLit ? "lit" : ""; paper: root.paper }
    MouseArea {
        anchors { fill: parent; topMargin: -5; bottomMargin: -5 }
        enabled: !root.fixed
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / (32 * root.count)))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
