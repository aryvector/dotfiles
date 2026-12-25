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
    implicitWidth: 190 * unit
    implicitHeight: 600 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        width: 190; height: 600
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        Frame {
            x: root.right ? 20 : 30; y: 10
            width: 140; height: 580
            s: root.s
            crumbs: [root.name]
            Serif { visible: !root.note; width: parent.width; y: 20; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.dim ? root.s.muted : root.s.fg; font { pixelSize: 54; features: { "lnum": 1 } } text: root.dim ? "off" : Math.round(100 * root.value) }
            Serif { visible: root.note; x: 14; y: 190; width: parent.width - 28; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; s: root.s; text: root.note }
            Rectangle {
                visible: !root.note
                anchors.horizontalCenter: parent.horizontalCenter
                y: 104
                width: 10; height: 400
                color: root.s.ghost
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 400 * Math.min(1, root.value); color: root.dim ? root.s.muted : root.s.acc }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -20; leftMargin: -60; rightMargin: -60 }
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 20) / 400))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => go(event.y)
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
        }
    }
}
