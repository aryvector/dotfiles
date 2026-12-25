import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A grey wedge on end that comes out where the pointer rests at the edge of the screen. Only on an empty desktop: with a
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

    Rectangle {
        visible: root.open
        width: 150; height: 760
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.slab
        Rectangle { x: root.right ? 3 : 0; y: 3; width: 147; height: 754; color: root.c.bg }
        Anton { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 20; text: root.name; color: root.c.fg; font { pixelSize: 40; capitalization: Font.AllUppercase } }
        Item {
            id: wedge
            visible: !root.note
            x: 25; y: 80
            width: 100; height: 584
            component Eight: Column { Repeater { model: 8; Rectangle { required property int index; width: 100; height: 73; color: root.t.wedge[Look.light ? "light" : "dark"][7 - index] } } }
            Eight { opacity: 0.22 }
            Item { y: parent.height - height; width: 100; height: parent.height * Math.max(0, Math.min(1, root.value)); clip: true; opacity: root.dim ? 0.35 : 1; Eight { y: parent.height - 584 } }
            Rectangle { x: -8; y: wedge.height * (1 - Math.min(1, root.value)) - 3; width: 116; height: 6; color: root.c.accText }
            MouseArea {
                id: drag
                anchors { fill: parent; margins: -14 }
                function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 14) / 584))) / 100) }
                onPressed: event => go(event.y)
                onPositionChanged: event => go(event.y)
                onReleased: rest.restart()
                onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
        Mono { visible: !!root.note; t: root.t; x: 14; y: 300; width: 122; maximumLineCount: 6; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.fg }
        Anton { visible: !root.note; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 688; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg; font.pixelSize: 52 }
    }
}
