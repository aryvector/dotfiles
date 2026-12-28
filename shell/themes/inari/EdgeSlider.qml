import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// An upright cut that comes out where the pointer rests at the edge of the screen: the light on it is as high as the value. Only on
// an empty desktop: with a window there it does not exist, so an edge is never in the way of a scroll bar.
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
        Item {
            id: rail
            readonly property int way: 420      // of the light
            readonly property real at: 40 + way * (1 - root.part)
            visible: !root.note
            x: 25; width: 120; height: way + 80
            opacity: root.dim ? 0.6 : 1
            Rectangle { x: 57; y: 34; width: 6; height: rail.way + 12; radius: 3; color: root.c.ground; opacity: 0.7 }
            Rectangle { x: 59; y: 40; width: 2; height: rail.way; color: root.c.onGround; opacity: 0.6 }
            Slash { visible: root.part > 0.01; x1: 60; y1: 40 + rail.way; x2: 60; y2: rail.at; thick: 11 }
            Star { x: 60; y: rail.at; r: drag.containsMouse || drag.pressed ? 34 : 29 }
            MouseArea {
                id: drag
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 40) / rail.way))) / 100) }
                onPressed: event => go(event.y)
                onPositionChanged: event => { if (pressed) go(event.y) }
                onReleased: rest.restart()
                onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
        // What it is, and how much.
        Slab { visible: !root.note; x: 15; y: 511; width: 146; height: 60; lean: 18; fill: root.c.red }
        Slab {
            visible: !root.note
            x: 9; y: 505; width: 146; height: 60
            lean: 18
            fill: root.c.ground
            Sign { x: 28; y: 15; size: 30; name: root.name === "light" ? "sun" : root.dim ? "mute" : "vol"; ink: root.c.onGround; hole: root.c.ground }
            Big { t: root.t; size: 38; x: 60; width: 74; height: 58; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: root.dim ? "off" : Math.round(100 * root.value); color: root.dim ? root.c.groundMuted : root.c.groundHot }
        }
        Item {
            visible: root.note
            x: 8; y: 200; width: 154; height: words.height + 76
            Sheet { anchors.fill: parent; cut: 18; fill: root.c.bg; ink: root.c.rim; thick: 2 }
            Sign { x: 60; y: 18; size: 34; name: root.name === "light" ? "sun" : "vol"; ink: root.c.fg; hole: root.c.bg }
            Say { id: words; t: root.t; size: 24; x: 10; y: 60; width: parent.width - 20; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.fg }
        }
    }
}
