import QtQuick
import "kit.js" as Kit

// A slider: a bare blade in its groove, the guard is the handle.
Item {
    id: root
    required property var s
    property string name
    property string says
    property real value: 0           // 0 to 1
    property bool dim: false
    property bool usable: true
    property real step: 0.05
    signal moved(real value)
    implicitHeight: 54
    readonly property real reach: width - 24
    readonly property real at: reach * Math.max(0, Math.min(1, value))
    Mono { s: root.s; y: -5; width: parent.width - amount.width - 12; color: root.s.sub; font.pixelSize: 15; text: root.name }
    Mono { id: amount; s: root.s; y: -5; anchors.right: parent.right; color: root.dim ? root.s.muted : root.s.fg; font.bold: true; text: root.says }
    Draw {
        y: 24
        width: parent.width; height: 24
        visible: root.usable
        pad: 10
        on: [root.s, root.width]
        draw: (c, w) => Kit.poly(c, [[0, 4], [w - 8, 4], [w, 12], [w - 10, 20], [0, 20]], root.s.well, root.s.hair, 1.6)
    }
    Item {
        visible: root.usable
        y: 28; width: root.at; height: 16
        clip: true
        Draw {
            width: root.width; height: 16
            on: [root.s, root.dim]
            draw: (c, w) => {
                Kit.poly(c, [[0, 0], [w, 0], [w, 16], [0, 16]], root.dim ? "#8d8788" : root.s.light ? "#dfe5ea" : "#eef1f5");
                Kit.poly(c, [[0, 9], ...Array.from({ length: 9 }, (_, i) => [w * (i + 1) / 9, 9 + (i % 2 ? 3 : 0) - (i % 3 ? 0 : 1)]), [w, 16], [0, 16]], root.dim ? "#6d6769" : "#93a6b3");
                Kit.line(c, [[0, 1], [w, 1]], "#ffffff", 1.5);
            }
        }
    }
    Draw {
        visible: root.usable
        x: root.at; y: 24; width: 16; height: 24
        pad: 14
        on: root.dim
        draw: c => {
            const p = [[-1, -8], [13, -10], [15, 32], [1, 34]], gold = root.dim ? "#a39d9f" : Kit.C.gold;
            Kit.poly(c, p, gold, Kit.C.black, 5, true);
            Kit.poly(c, [[8, -9], [13, -10], [15, 32], [10, 33]], root.dim ? "#6d6769" : Kit.C.gold2);
        }
    }
    MouseArea {
        enabled: root.usable
        anchors { fill: parent; topMargin: 14; bottomMargin: -6; leftMargin: -8; rightMargin: -8 }
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, (x - 16) / root.reach))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? root.step : -root.step))))
    }
}
