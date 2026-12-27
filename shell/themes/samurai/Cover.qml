import QtQuick
import QtQuick.Effects
import "kit.js" as Kit

// The sleeve of a record: its cover, or a red moon, cut once. It uses no service.
Item {
    id: root
    required property var s
    property string cover
    property color edge: s.cover
    readonly property bool found: picture.status === Image.Ready
    readonly property real by: width * 0.115
    readonly property var shape: [[by, 0], [width, 0], [width - by, height], [0, height]]
    Draw {
        anchors.fill: parent
        pad: 6
        on: [root.edge, root.width]
        draw: (c, s) => {
            const p = root.shape, C = Kit.C;
            Kit.poly(c, p, root.edge, root.edge, 7);
            Kit.within(c, p, () => {
                Kit.start(4);
                c.fillStyle = "#efece6"; c.fillRect(0, 0, s, s);
                c.beginPath(); c.arc(s * .56, s * .44, s * .33, 0, 7); c.fillStyle = C.red; c.fill();
                Kit.blade(c, s * 1.1, s * .12, -s * .05, s * .72, s * .1, -s * .06, "#efece6");
                Kit.blade(c, s * 1.1, s * .17, -s * .05, s * .76, s * .045, -s * .06, C.ink);
                Kit.poly(c, [[0, s], [0, s * .8], [s * .2, s * .7], [s * .34, s * .82], [s * .52, s * .64], [s * .74, s * .84], [s, s * .72], [s, s]], C.ink);
                Kit.dry(c, 0, s * .8, s, s * .2, C.red3, 16);
            });
        }
    }
    Image {
        id: picture
        anchors.fill: parent
        source: root.cover
        sourceSize: Qt.size(2 * width, 2 * height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false
        visible: false
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true     // switched on later it stays empty
        Lean { anchors.fill: parent; by: root.by; fill: "#ffffff" }
    }
    MultiEffect { visible: picture.status === Image.Ready; anchors.fill: parent; source: picture; maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
}
