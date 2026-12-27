import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A jar of jam that comes out where the pointer rests at the edge of the screen: how full it is, is the volume or the light.
// Only on an empty desktop: with a window there it does not exist, so an edge is never in the way of a scroll bar.
PanelWindow {
    id: root
    required property var t
    property string name
    property string sign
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

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.right; left: !root.right }
    implicitWidth: 240 * unit
    implicitHeight: 700 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Paper {
        visible: root.open
        x: (root.right ? 40 : 24) * root.unit; y: 14 * root.unit
        width: 170; height: 660
        scale: root.unit
        transformOrigin: Item.TopLeft
        c: root.c; seed: 111
        Sign { anchors.horizontalCenter: parent.horizontalCenter; y: 28; name: root.sign; size: 44; color: root.c.fg }
        // the same strip as everywhere, on its end
        JamBar { id: jam; visible: !root.note; t: root.t; c: root.c; width: 460; height: 54; rotation: -90; x: 85 - 230; y: 86 + 230 - 27; value: root.value; dry: root.dim }
        MouseArea {
            id: drag
            visible: !root.note
            x: 30; y: 72; width: 110; height: 488
            preventStealing: true
            function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 14) / 460))) / 100) }
            onPressed: event => go(event.y)
            onPositionChanged: event => go(event.y)
            onReleased: rest.restart()
            onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
        Word { visible: root.note; t: root.t; x: 16; y: 220; width: 138; text: root.note; color: root.c.fg; wrapMode: Text.WordWrap; maximumLineCount: 6; horizontalAlignment: Text.AlignHCenter }
        Big { visible: !root.note; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 574; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.muted : root.c.fg; font.pixelSize: 46 }
    }
}
