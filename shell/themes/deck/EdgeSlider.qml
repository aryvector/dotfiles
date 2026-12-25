import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A gauge that comes out where the pointer rests at the edge of the screen. Only on an empty desktop: with a window
// there it does not exist, so an edge is never in the way of a scroll bar.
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
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.right; left: !root.right }
    implicitWidth: 170 * unit
    implicitHeight: 760 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        visible: root.open
        width: 170; height: 760
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle {
            id: plate
            x: root.right ? 12 : 18; y: 20
            width: 140; height: 720
            color: root.c.bg
            border { width: 1; color: root.c.edge }
            Bracket { anchors { fill: parent; margins: -9 } ink: root.c.acc; arm: 28; thick: 3 }
            Mono { k: root.k; x: 21; y: 18; text: "// " + root.name; color: root.c.muted }
            Dash { k: root.k; x: 21; y: 48; width: 98 }
            Item {
                id: gauge
                visible: !root.note
                y: 64
                width: parent.width; height: 557
                // A ruler with a longer line at every quarter, and the cells beside it.
                Repeater {
                    model: 21
                    Rectangle { required property int index; x: 21; y: 27.75 * index; width: index % 5 ? 7 : 14; height: 2; color: index % 5 ? root.c.muted : root.c.fg }
                }
                Repeater {
                    model: 40
                    Rectangle { required property int index; x: 45; y: 13.95 * index; width: 74; height: 10; color: 40 - index <= Math.round(40 * root.value) ? root.dim ? root.c.muted : root.c.acc : root.c.track }
                }
                MouseArea {
                    id: drag
                    anchors.fill: parent
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - y / height))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => go(event.y)
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
            Mono { visible: root.note; k: root.k; x: 14; y: 300; width: 112; maximumLineCount: 6; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: root.note }
            Mono { visible: !root.note; k: root.k; y: 642; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.dim ? "off" : Math.round(100 * root.value) + "%"; color: root.dim ? root.c.muted : root.c.fg; font { pixelSize: 40; bold: true } }
        }
    }
}
