import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "cut.js" as Shapes

// A flame that comes out where the pointer rests at the edge of the screen: it is as high as the value. Only on an empty desktop:
// with a window there it does not exist, so an edge is never in the way of a scroll bar.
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
        visible: root.open && root.visible      // see Cut.qml
        Win {
            t: root.t; c: root.c
            x: root.right ? 2 : 24; y: 16
            width: 144; height: 608
            eyes: false; active: true
            head: 40; seed: 8
            Big { t: root.t; size: 28; y: 14; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.name; color: root.c.fg }
            Item {
                id: rail
                readonly property int way: 420      // of the flame
                visible: !root.note
                x: 14; y: 62
                width: 100; height: way + 24
                Repeater { model: 11; Sheet { required property int index; x: 8; y: 12 + Math.round(rail.way * index / 10) - 2; width: index % 5 ? 18 : 84; height: 4; off: 0.6; seed: index; fill: root.c.line } }
                Item {
                    x: 50; y: 12 + rail.way
                    opacity: root.dim ? 0.5 : 1
                    readonly property real tall: Math.max(26, rail.way * root.part)
                    readonly property bool hot: drag.containsMouse || drag.pressed
                    Cut { path: Shapes.flame(parent.hot ? 88 : 80, parent.tall); fill: root.c.steps ? root.c.ink : root.c.flame }
                    Cut { y: -3; path: Shapes.flame(46, parent.tall * 0.6); fill: root.c.steps ? root.c.eye : root.c.flame2 }
                }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -12 }
                    hoverEnabled: true
                    preventStealing: true
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 24) / rail.way))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => { if (pressed) go(event.y) }
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
            Say { visible: root.note; t: root.t; size: 24; x: 6; y: 150; width: parent.width - 12; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.muted }
            Big { visible: !root.note; t: root.t; size: 38; width: parent.width; y: parent.height - 62; horizontalAlignment: Text.AlignHCenter; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg }
        }
    }
}
