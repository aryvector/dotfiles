import QtQuick

// A row of cells for a value that can be moved: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    property real value: 0
    property bool dim: false
    property bool fixed: false           // only shows
    property int pitch: 16               // from one cell to the next
    signal moved(real value)
    height: 24
    Cells {
        anchors.verticalCenter: parent.verticalCenter
        c: root.t.dark; tape: !root.t.dark.cast && root.t.dark.fg === root.t.dark.onTape
        wide: root.pitch - 3; count: Math.max(0, Math.floor((root.width + 3) / root.pitch)); tall: 20
        value: root.value; off: root.dim
    }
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
