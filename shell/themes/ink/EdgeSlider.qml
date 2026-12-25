import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A comb of ink that comes out where the pointer rests at the edge of the screen: a stroke for every two in a hundred,
// heavy up to the level, and the red hair lies on it. Only on an empty desktop: with a window there it does not exist,
// so an edge is never in the way of a scroll bar.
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
    readonly property real unit: (screen?.height ?? 1440) / 1440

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
            x: root.right ? 20 : -2; y: 0
            width: 152; height: 760
            color: root.c.bg
            border { width: 2; color: root.c.fg }
            Mono { k: root.k; y: 20; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.name; color: root.c.muted }
            Item {
                id: comb
                visible: !root.note
                y: 64
                width: parent.width; height: 600
                // The strokes grow from the edge of the screen, no two of the same length.
                Repeater {
                    model: 50
                    Rectangle {
                        required property int index
                        readonly property bool on: 50 - index <= Math.round(50 * root.value)
                        x: root.right ? parent.width - width : 0; y: 12 * index + (12 - height) / 2
                        width: (index % 5 ? 74 : 100) + 14 * Math.sin(index * 2.4); height: on ? 7 : 1
                        color: on && root.dim ? root.c.line : root.c.fg
                    }
                }
                Hair {
                    readonly property real at: Math.round(comb.height * (1 - Math.min(1, root.value)))
                    anchors.fill: parent
                    visible: !root.dim
                    path: Array.from({ length: 20 }, (_, i) => Qt.point(6 + 7.4 * i, at + 3 * Math.sin(i / 2.3) + Math.sin(i * 1.3)))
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
            Mono { visible: root.note; k: root.k; x: 16; y: 300; width: 120; maximumLineCount: 6; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: root.note }
            Brush { visible: !root.note; k: root.k; y: 684; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.dim ? "off" : Math.round(100 * root.value) + "%"; color: root.dim ? root.c.muted : root.c.fg; font.pixelSize: 42 }
        }
    }
}
