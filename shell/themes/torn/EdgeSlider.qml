import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A column of cells that comes out where the pointer rests at the edge of the screen. Only on an empty desktop: with a
// window there it does not exist, so an edge is never in the way of a scroll bar.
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
    readonly property real unit: (screen?.height ?? 1440) / 1440

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.right; left: !root.right }
    implicitWidth: 150 * unit
    implicitHeight: 760 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        visible: root.open
        width: 150; height: 760
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { anchors.fill: parent; color: root.c.plate }
        Slab { t: root.t; c: root.c; x: root.right ? 3 : 0; y: 59; width: 147; height: 698 }
        Dot { t: root.t; width: parent.width; height: 59; horizontalAlignment: Text.AlignHCenter; text: root.name; color: root.c.onPlate; font.pixelSize: 40 }
        Column {
            visible: !root.note
            x: 40; y: 84
            spacing: 5
            Repeater {
                model: 24
                Rectangle { required property int index; width: 70; height: 19; color: 24 - index <= Math.round(24 * root.value) ? root.dim ? root.c.grey : root.c.onTape : root.c.rim }
            }
        }
        MouseArea {
            id: drag
            enabled: !root.note
            x: 20; y: 84; width: 110; height: 571
            function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - y / height))) / 100) }
            onPressed: event => go(event.y)
            onPositionChanged: event => go(event.y)
            onReleased: rest.restart()
            onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
        Dot { visible: !!root.note; t: root.t; x: 14; y: 300; width: 122; maximumLineCount: 6; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.onTape }
        Dot { visible: !root.note; t: root.t; y: 668; width: parent.width; height: 80; horizontalAlignment: Text.AlignHCenter; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.grey : root.c.onTape; font.pixelSize: 48 }
    }
}
