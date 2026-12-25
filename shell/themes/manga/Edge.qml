import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// A slider that comes out where the pointer rests at the edge of the screen. Only on an empty desktop: with a window there
// it does not exist, so an edge is never in the way of a scroll bar.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    property string name
    property string on             // the name of its screen: `screen` itself changes when the window shows
    property bool right: true
    property real value: 0
    property bool dim: false
    property string note           // stands there instead of a number that nobody knows
    property bool usable: true
    property bool open: false
    signal moved(real value)
    readonly property real unit: (screen?.height ?? 1440) / 1440

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.right; left: !root.right }
    implicitWidth: 180 * unit
    implicitHeight: 600 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        width: 180; height: 600
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        Rectangle { x: root.right ? 34 : 44; y: 24; width: 116; height: 562; color: root.s.acc }
        Rectangle {
            x: root.right ? 20 : 30; y: 10
            width: 116; height: 562
            color: root.s.bg
            border { width: 5; color: root.s.fg }
            Tag { s: root.s; text: root.name }
            Dela { visible: !root.note; width: parent.width; y: 52; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.dim ? root.s.muted : root.s.fg; font.pixelSize: 34; text: root.dim ? "off" : Math.round(100 * root.value) }
            Serif { visible: root.note; x: 10; y: 190; width: parent.width - 20; font.pixelSize: 19; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; s: root.s; text: root.note }
            Rectangle {
                visible: !root.note
                anchors.horizontalCenter: parent.horizontalCenter
                y: 108
                width: 38; height: 426
                color: "transparent"
                border { width: 4; color: root.s.fg }
                Rectangle { anchors { bottom: parent.bottom; bottomMargin: 4; horizontalCenter: parent.horizontalCenter } width: 30; height: 418 * Math.min(1, root.value); color: root.dim ? root.s.muted : root.s.acc }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -20; leftMargin: -40; rightMargin: -40 }
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 24) / 418))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => go(event.y)
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
        }
    }
}
