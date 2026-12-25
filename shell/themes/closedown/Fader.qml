import QtQuick
import qs.core

// A value on the grey wedge that can be moved: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    property real value: 0
    property bool dim: false
    property bool fixed: false           // only shows
    signal moved(real value)
    height: 24
    Steps { t: root.t; light: Look.light; anchors.fill: parent; value: root.value; off: root.dim }
    MouseArea {
        anchors { fill: parent; topMargin: -7; bottomMargin: -7 }
        enabled: !root.fixed
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
