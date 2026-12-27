import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A shark that comes out where the pointer rests at the edge of the screen and swims upwards. Only on an empty desktop: with
// a window there it does not exist, so an edge is never in the way of a scroll bar.
PanelWindow {
    id: root
    required property var t
    property string label
    property string sign
    property string on              // the name of its screen: `screen` itself changes when the window shows
    property bool right: true
    property real value: 0
    property bool asleep: false
    property string note            // stands there instead of a number that nobody knows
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
    implicitWidth: 330 * unit
    implicitHeight: 780 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered }

    Item {
        width: 330; height: 780
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        Cushion {
            x: root.right ? 136 : 30; y: 16
            width: 164; height: 736
            c: root.c
            Sign { anchors.horizontalCenter: parent.horizontalCenter; y: 44; size: 44; name: root.sign; color: root.c.fg }
            Big { t: root.t; visible: !root.note; anchors.horizontalCenter: parent.horizontalCenter; y: 636; text: root.asleep ? "off" : Math.round(100 * root.value); color: root.c.fg; font.pixelSize: 46 }
            Txt { t: root.t; visible: root.note; x: 26; y: 280; width: 112; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 4; text: root.note; color: root.c.fg; font.pixelSize: 21 }
            // Turned to swim up: its mouse area turns with it, so a click lands where the shark is drawn.
            Shark { visible: !root.note; t: root.t; c: root.c; light: Look.light; x: 45; y: 620; width: 504; height: 74; rotation: -90; transformOrigin: Item.TopLeft; value: root.value; asleep: root.asleep; slides: true; onMoved: v => root.moved(v) }
        }
    }
}
