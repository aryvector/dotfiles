import QtQuick

// A value from 0 to 1 on a rail with eleven marks below it: click, drag or turn the wheel.
Item {
    id: root
    required property var t
    required property var c
    property real value: 0
    property bool dim: false
    property bool fixed: false           // only shows
    signal moved(real value)
    readonly property real way: width - 24
    readonly property real part: Math.max(0, Math.min(1, value || 0))
    height: 44
    opacity: dim ? 0.55 : 1
    Rectangle { x: 12; y: 14; width: root.way; height: 10; color: root.c.card; border { width: 2; color: root.c.edge } }
    Rectangle { x: 14; y: 16; width: Math.max(0, (root.way - 4) * root.part); height: 6; color: root.c.acc }
    Repeater { model: 11; Rectangle { required property int index; x: 12 + Math.round((root.way - 2) * index / 10); y: 32; width: 2; height: index % 5 ? 6 : 10; color: root.c.edge } }
    Plate { c: root.c; visible: !root.fixed; x: Math.round(root.way * root.part); y: 0; width: 24; height: 38; hot: over.containsMouse }
    MouseArea {
        id: over
        anchors.fill: parent
        enabled: !root.fixed
        hoverEnabled: true
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, (x - 12) / root.way))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => { if (pressed) go(event.x) }
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
