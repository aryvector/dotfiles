import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A slider that comes out where the pointer rests at the edge of the screen: a tape that stands upright. Only on an empty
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
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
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
        Comb { x: root.right ? 0 : 136; width: 34; height: parent.height; toLeft: root.right; ink: root.c.acc }
        Rectangle {
            x: root.right ? 30 : 24
            width: 116; height: 640
            color: root.c.bg
            border { width: 4; color: root.c.fg }
            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 22; text: root.name; color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
            Item {
                visible: !root.note
                x: 30; y: 60
                width: 56; height: 490
                Rectangle { x: 26; width: 4; height: parent.height; color: root.c.back }
                Rectangle { x: 23; y: parent.height * (1 - root.part); width: 10; height: parent.height - y; color: root.dim ? root.c.muted : root.c.acc }
                Rectangle { y: Math.min(parent.height - 8, parent.height * (1 - root.part)); width: 56; height: 8; color: root.dim ? root.c.muted : root.c.fg }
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
            Serif { visible: root.note; t: root.t; x: 14; y: 250; width: parent.width - 28; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.muted; font.pixelSize: 18 }
            Mono { visible: !root.note; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 578; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg; font { pixelSize: 32; bold: true } }
        }
    }
}
