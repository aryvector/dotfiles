import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin

// A blade that comes out where the pointer rests at the edge of the screen. Only on an empty desktop: with a window there it does not
// exist, so an edge is never in the way of a scroll bar.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    property string name
    property string on             // the name of its screen: `screen` itself changes when the window shows
    property bool end: false       // at the right edge
    property real value: 0
    property bool dim: false
    property string note           // stands there instead of a number that nobody knows
    property bool usable: true
    property bool open: false
    signal moved(real value)
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)

    visible: usable && !Busy.on && !Busy.looking && Windows.bare.includes(on)
    onVisibleChanged: open = false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { right: root.end; left: !root.end }
    implicitWidth: 190 * unit
    implicitHeight: 640 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-edge"
    mask: Region { x: root.open || !root.end ? 0 : root.width - 3; width: root.open ? root.width : 3; height: root.height }

    HoverHandler { id: hover; onHoveredChanged: rest.restart() }
    Timer { id: rest; interval: root.open ? 400 : 150; onTriggered: root.open = hover.hovered || drag.pressed }

    Item {
        id: sheet
        width: 190; height: 640
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.open
        readonly property real tall: 420
        readonly property real level: tall * Math.max(0, Math.min(1, root.value))
        Draw {
            anchors.fill: parent
            on: [root.s, root.open]
            draw: (c, w, h) => {
                if (!root.end) { c.translate(w, 0); c.scale(-1, 1) }
                Kit.claw(c, 200, 630, 18, 560, 40, -14); Kit.claw(c, 196, 60, 10, 24, 30, 10, Kit.SEAS);
                Kit.sheet(c, [[46, 30], [210, 14], [210, 622], [58, 610], [36, 560], [30, 300], [40, 270], [28, 240]], root.s.sheet, () => Kit.poly(c, [[120, 14], [210, 14], [210, 300]], root.s.sheet3));
            }
        }
        Item {
            x: root.end ? 40 : 0; width: 150; height: 640
            Mono { mid: 75; base: 66; s: root.s; color: root.s.accText; font.bold: true; text: "// " + root.name }
            Big { visible: !root.note; mid: 75; base: 118; s: root.s; color: root.dim ? root.s.muted : root.s.fg; font.pixelSize: 46; text: root.dim ? "off" : Math.round(100 * root.value) }
            Mono { visible: !!root.note; x: 12; y: 200; width: 126; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; s: root.s; text: root.note }
            Item {
                visible: !root.note
                x: 63; y: 150; width: 24; height: sheet.tall
                Draw { anchors.fill: parent; pad: 10; on: root.s; draw: (c, w, h) => Kit.poly(c, [[4, 0], [12, -8], [20, 0], [20, h], [4, h]], root.s.well, root.s.hair, 1.6) }
                Item {
                    anchors.bottom: parent.bottom
                    x: 4; width: 16; height: sheet.level
                    clip: true
                    Draw {
                        anchors.bottom: parent.bottom
                        width: 16; height: sheet.tall
                        on: root.dim
                        draw: (c, w, h) => {
                            Kit.poly(c, [[0, 0], [w, 0], [w, h], [0, h]], root.dim ? "#8d8788" : "#eef1f5");
                            Kit.poly(c, [[9, 0], ...Array.from({ length: 9 }, (_, i) => [9 + (i % 2 ? 3 : 0) - (i % 3 ? 0 : 1), h * (i + 1) / 9]), [16, h], [16, 0]], root.dim ? "#6d6769" : "#93a6b3");
                        }
                    }
                }
                Draw {
                    x: -10; y: sheet.tall - sheet.level - 8; width: 44; height: 16
                    pad: 6
                    on: root.dim
                    draw: c => { Kit.poly(c, [[0, 1], [43, -1], [44, 14], [1, 15]], root.dim ? "#a39d9f" : Kit.C.gold, Kit.C.black, 5, true); Kit.poly(c, [[1, 9], [44, 8], [44, 14], [1, 15]], root.dim ? "#6d6769" : Kit.C.gold2) }
                }
                MouseArea {
                    id: drag
                    anchors { fill: parent; margins: -20; leftMargin: -60; rightMargin: -60 }
                    function go(y) { root.moved(Math.round(100 * Math.max(0, Math.min(1, 1 - (y - 20) / sheet.tall))) / 100) }
                    onPressed: event => go(event.y)
                    onPositionChanged: event => go(event.y)
                    onReleased: rest.restart()
                    onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                }
            }
        }
    }
}
