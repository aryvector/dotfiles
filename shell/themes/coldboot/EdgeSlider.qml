import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A slider that comes out where the pointer rests at the edge of the screen, with its marks beside it. Only on an empty desktop:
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
        visible: root.open
        Win {
            t: root.t; c: root.c
            x: root.right ? 8 : 16; y: 16
            width: 144; height: 612
            mark: false; active: true
            title: root.name
            Item {
                id: rail
                readonly property int way: 420      // of the handle
                visible: !root.note
                x: 22; y: 16
                width: 80; height: way + 24
                Rectangle { x: 18; y: 12; width: 10; height: rail.way; color: root.c.card; border { width: 2; color: root.c.edge } }
                Rectangle { x: 20; y: 14 + Math.round((rail.way - 4) * (1 - root.part)); width: 6; height: 10 + rail.way - y; color: root.c.acc; opacity: root.dim ? 0.5 : 1 }
                Repeater { model: 11; Rectangle { required property int index; x: 48; y: 12 + Math.round((rail.way - 2) * index / 10); width: index % 5 ? 8 : 14; height: 2; color: root.c.edge } }
                Plate { c: root.c; x: 2; y: Math.round(rail.way * (1 - root.part)); width: 42; height: 24; hot: drag.containsMouse }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -12 }
                    hoverEnabled: true
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 24) / rail.way))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => { if (pressed) go(event.y) }
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
            Mono { visible: root.note; t: root.t; x: 4; y: 150; width: parent.width - 8; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.muted }
            Field {
                c: root.c
                visible: !root.note
                x: 8; y: parent.height - 60; width: parent.width - 16; height: 52
                Mono { t: root.t; width: parent.width; y: 3; horizontalAlignment: Text.AlignHCenter; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg }
            }
        }
    }
}
