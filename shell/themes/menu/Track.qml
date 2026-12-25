import QtQuick

// A row of leaning segments for a value from 0 to 1: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    property real value: 0
    property int count: 20
    property bool dim: false
    property bool fixed: false           // only shows
    property alias lean: segments.lean   // 0 on something that leans already
    property color full: t.dark.acc
    property color empty: t.dark.line
    signal moved(real value)
    height: 20

    Slant {
        id: segments
        anchors.fill: parent
        Repeater {
            model: root.count
            Rectangle {
                required property int index
                readonly property real part: Math.max(0, Math.min(1, root.value * root.count - index))
                x: index * root.width / root.count
                width: root.width / root.count - 4
                height: root.height
                antialiasing: true
                color: root.empty
                Rectangle { visible: parent.part > 0; width: parent.width * parent.part; height: parent.height; antialiasing: true; color: root.dim ? root.t.dark.muted : root.full }
            }
        }
    }
    MouseArea {
        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
        enabled: !root.fixed
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
