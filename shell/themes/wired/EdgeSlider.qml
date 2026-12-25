import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A slider that comes out where the pointer rests at the edge of the screen: cells on a line from the edge. Only on an empty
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
    readonly property int lit: Math.ceil(24 * Math.max(0, Math.min(1, value)) - 0.01)

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.right; left: !root.right }
    implicitWidth: 140 * unit
    implicitHeight: 600 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        width: 140; height: 600
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        // The line it hangs on, from the edge, with its insulator.
        Rectangle { x: root.right ? 116 : 0; y: 298; width: 24; height: 2; color: root.c.muted }
        Rectangle { x: root.right ? 116 : 16; y: 294; width: 8; height: 10; color: root.c.wire }
        Rectangle {
            x: root.right ? 12 : 24
            width: 104; height: 600
            color: root.c.bg
            border { width: 2; color: root.dim ? root.c.muted : root.c.tone }
            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 18; text: "// " + root.name; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
            Item {
                visible: !root.note
                x: 28; y: 54
                width: 48; height: 476
                Repeater { model: 24; Rectangle { required property int index; y: 476 - 20 * index - 16; width: 48; height: 16; color: index >= root.lit ? root.c.empty : root.dim ? root.c.muted : root.c.tone } }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -20 }
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 20) / 476))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => go(event.y)
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
            Mono { visible: root.note; t: root.t; x: 12; y: 240; width: parent.width - 24; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.muted; font.pixelSize: 14 }
            Dot { visible: !root.note; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 546; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg; font.pixelSize: 32 }
        }
    }
}
