import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// A bar code that comes out where the pointer rests at the edge of the screen. Only on an empty desktop: with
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
    implicitWidth: 200 * unit
    implicitHeight: 780 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.right ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered }

    Item {
        width: 200; height: 780
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        Label {
            x: root.right ? 36 : 24; y: 20
            width: 140; height: 736
            t: root.t; c: root.c
            Sign { anchors.horizontalCenter: parent.horizontalCenter; y: 21; size: 34; name: root.sign; color: root.c.onStrip }
            Big { t: root.t; visible: !root.note; width: parent.width; horizontalAlignment: Text.AlignHCenter; y: 660; text: root.asleep ? "off" : Math.round(100 * root.value); color: root.c.fg; font.pixelSize: 42 }
            Txt { t: root.t; visible: root.note; x: 14; y: 280; width: 112; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 4; text: root.note; color: root.c.fg; font.pixelSize: 20 }
            Code { visible: !root.note; x: 30; y: 644; width: 552; height: 80; rotation: -90; transformOrigin: Item.TopLeft; seed: 9; part: root.value; ink: root.asleep ? root.c.muted : root.c.acc; rest: root.c.rest }
            MouseArea {
                visible: !root.note
                x: 16; y: 92; width: 108; height: 552
                function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - y / height))) / 100) }
                onPressed: event => go(event.y)
                onPositionChanged: event => go(event.y)
                onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
    }
}
