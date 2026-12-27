import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A slider that comes out where the pointer rests at the edge of the screen: ten hearts on top of each other. Only on an empty
// desktop: with a window there it does not exist, so an edge is never in the way of a scroll bar.
PanelWindow {
    id: root
    required property var t
    property string name
    property string on             // the name of its screen: `screen` itself changes when the window shows
    property bool right: true
    property real value: 0
    property bool dim: false
    property string note           // stands there instead of a number that nobody knows
    property bool usable: true
    property bool open: false
    signal moved(real value)
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real part: Math.max(0, Math.min(1, value))

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.right; left: !root.right }
    implicitWidth: 170 * unit
    implicitHeight: 640 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        width: 170; height: 640
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        Rectangle {
            x: root.right ? 30 : 24
            width: 116; height: 640
            color: root.c.bg
            border { width: 2; color: root.c.acc }
            Hand { size: 14; anchors.horizontalCenter: parent.horizontalCenter; y: 16; text: root.name; color: root.c.muted }
            Item {
                visible: !root.note
                x: 30; y: 60
                width: 56; height: 490
                Repeater {
                    model: 10
                    Hearts { required property int index; anchors.horizontalCenter: parent.horizontalCenter; y: 446 - 49 * index; count: 1; size: 18; value: 10 * root.part - index; opacity: root.dim ? 0.5 : 1 }
                }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -20 }
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 20) / 490))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => go(event.y)
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
            Mono { visible: root.note; t: root.t; x: 8; y: 220; width: parent.width - 16; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.muted }
            Hand { size: 24; visible: !root.note; anchors.horizontalCenter: parent.horizontalCenter; y: 568; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg }
        }
    }
}
