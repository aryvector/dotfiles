import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// The large sticker: a picture with a white die-cut edge and a hard shadow, in front of a chartreuse circle and dots.
// The picture is somebody's, see wallpapers/others/README.md. Without one blink stands there.
Item {
    id: root
    required property var t
    property string picture        // a file url or ""
    property bool light: false
    property real turn: -3         // degrees
    property real sun: 940         // the circle
    property point sunAt: Qt.point(134, 0)
    property point dotsAt: Qt.point(-76, 508)
    property real dots: 560
    property point at: Qt.point(0, 54)
    readonly property bool ready: figure.status !== Image.Loading
    readonly property bool drawn: figure.status === Image.Ready
    readonly property var c: t.dark
    width: 1216; height: 1010

    // One dot in a tile of 28, cut to a circle.
    Item {
        x: root.dotsAt.x; y: root.dotsAt.y
        width: root.dots; height: root.dots
        Repeater {
            model: {
                const n = Math.floor(root.dots / 28), all = [];
                for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) if (Math.hypot(i + .5 - n / 2, j + .5 - n / 2) < n / 2 + .15) all.push([i, j]);
                return all;
            }
            Rectangle { required property var modelData; x: 28 * modelData[0] + 7; y: 28 * modelData[1] + 7; width: 14; height: 14; radius: 7; color: root.c.pink }
        }
        layer.enabled: true
    }
    Rectangle { x: root.sunAt.x - 14; y: root.sunAt.y - 14; width: root.sun + 28; height: width; radius: width / 2; color: root.c.white }
    Rectangle { x: root.sunAt.x - 5; y: root.sunAt.y - 5; width: root.sun + 10; height: width; radius: width / 2; color: root.c.ink }
    Rectangle { x: root.sunAt.x; y: root.sunAt.y; width: root.sun; height: width; radius: width / 2; color: root.c.acc }

    Item {
        id: cut
        visible: root.drawn
        x: root.at.x - 30; y: root.at.y - 30
        width: 1276; height: 966
        rotation: root.turn
        antialiasing: true
        // Drawn once and kept: the copies behind it cost nothing after that.
        layer { enabled: root.drawn; smooth: true }
        Image {
            id: figure
            source: root.picture
            asynchronous: true
            visible: false
            anchors { fill: parent; margins: 30 }
            fillMode: Image.PreserveAspectFit
            verticalAlignment: Image.AlignBottom
            sourceSize: Qt.size(1600, 0)
        }
        component Copy: MultiEffect { source: figure; width: figure.width; height: figure.height }
        Repeater {
            model: root.drawn ? 8 : 0
            Copy { required property int index; x: 42 + 6 * Math.cos(index * Math.PI / 4); y: 42 + 6 * Math.sin(index * Math.PI / 4); brightness: -1 }
        }
        Repeater {
            model: root.drawn ? 12 : 0
            Copy { required property int index; x: 30 + 7 * Math.cos(index * Math.PI / 6); y: 30 + 7 * Math.sin(index * Math.PI / 6); brightness: 1 }
        }
        Copy { x: 30; y: 30 }
    }
    Blink { visible: !root.drawn && root.ready; t: root.t; light: root.light; mood: "idle"; x: 170; y: 90; width: 880; rotation: root.turn }
}
