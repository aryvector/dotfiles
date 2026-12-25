import QtQuick

// A tube that is filled up to `value`, 0 to 1. With `slides` it can be dragged, clicked and turned with the wheel.
Item {
    id: root
    required property var c
    property real value: 0
    property color tone: c.acc
    property bool slides: false
    signal moved(real value)
    implicitHeight: 18
    Rectangle { anchors.fill: parent; radius: height / 2; color: root.c.bg; border { width: 3; color: root.c.edge } }
    Item {
        id: fill
        readonly property real part: Math.max(0, Math.min(1, root.value || 0))
        x: 3; y: 3
        width: part * (root.width - 6); height: root.height - 6
        clip: true
        Rectangle { width: root.width - 6; height: parent.height; radius: height / 2; color: root.tone }
        Rectangle { visible: fill.part > 0 && fill.part < 1; anchors.right: parent.right; width: 3; height: parent.height; color: root.c.edge }
    }
    MouseArea {
        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
        enabled: root.slides
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, (x - 3) / (width - 6)))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
