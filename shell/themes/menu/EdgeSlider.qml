import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// A slider that comes out where the pointer rests at the edge of the screen. Only on an empty desktop: with a window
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
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property real unit: (screen?.height ?? 1440) / 1440

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.right; left: !root.right }
    implicitWidth: 330 * unit
    implicitHeight: 760 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        width: 330; height: 760
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        Slant {
            id: plate
            x: root.right ? 120 : 90
            width: 120; height: 720
            y: 14
            Rectangle { x: -14; y: 14; width: parent.width; height: parent.height; antialiasing: true; color: root.c.deep }
            Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.bg; border { width: 4; color: root.c.fg } }
            Display { t: root.s; anchors.horizontalCenter: parent.horizontalCenter; y: 22; text: root.name; color: root.c.fg; font.pixelSize: 40 }
            Item {
                visible: !root.note
                x: 26; y: 82
                width: 68; height: 540
                Repeater {
                    model: 20
                    Rectangle {
                        id: seg
                        required property int index
                        readonly property real part: Math.max(0, Math.min(1, root.value * 20 - (19 - index)))
                        y: index * 27
                        width: 68; height: 22
                        antialiasing: true
                        color: root.c.line
                        Rectangle { visible: seg.part > 0; anchors.bottom: parent.bottom; width: parent.width; height: parent.height * seg.part; antialiasing: true; color: root.dim ? root.c.muted : root.c.full }
                    }
                }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -14 }
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 14) / 540))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => go(event.y)
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
            Mono { visible: root.note; t: root.s; up: true; x: 20; y: 300; width: 80; text: root.note; wrap: Text.WordWrap; align: Text.AlignHCenter }
            Display { visible: !root.note; t: root.s; anchors.horizontalCenter: parent.horizontalCenter; y: 646; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg; font.pixelSize: 52 }
        }
    }
}
