import QtQuick

// Jam on a strip of bread: filled up to `value`, 0 to 1. With `slides` it can be dragged, clicked and turned with the wheel.
Item {
    id: root
    required property var t
    required property var c
    property real value: 0
    property bool slides: false
    property bool dry: false            // muted: no jam, only where it would be
    signal moved(real value)
    readonly property real part: Math.max(0, Math.min(1, root.value || 0))
    implicitHeight: 30
    Rectangle { anchors { fill: parent; topMargin: root.height * .14; bottomMargin: root.height * .14 } radius: height / 2; color: root.c.track; border { width: Math.max(2, Math.min(4, root.height / 10)); color: root.c.line } }
    Rectangle { visible: root.dry && root.part > 0; x: 3; anchors.verticalCenter: parent.verticalCenter; width: Math.max(height, root.part * root.width - 6); height: root.height * .5; radius: height / 2; color: root.c.faint; opacity: .55 }
    BorderImage {
        readonly property real k: root.height * 1.32 / 92
        visible: !root.dry && root.part > 0
        x: -3; y: -root.height * .16
        width: Math.max(92, (root.part * root.width + 6) / k); height: 92
        scale: k; transformOrigin: Item.TopLeft
        source: root.t.dir + "art/bar.png"
        border { left: 46; right: 46 }
        smooth: true
    }
    MouseArea {
        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
        enabled: root.slides; visible: enabled
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
