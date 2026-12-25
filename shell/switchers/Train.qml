import QtQuick
import Quickshell
import qs.core

// The change of loop line: a train crosses from right to left. Ahead of it is a picture of the old desktop, behind it and
// through its windows the new one. With less motion only the stripe at its nose passes.
Item {
    id: root
    required property var change
    readonly property real lean: 0.0833
    readonly property var t: Themes.json(Themes.now.theme)
    readonly property real start: width + lean * height
    property real nose: start
    property bool full: true

    function look() { full = change.full; ride.began = Date.now(); ride.start() }
    function open() { change.end() }
    // By the time of day: the clock of Qt's animations jumps when a window has just come.
    FrameAnimation {
        id: ride
        property real began
        // The train with its speed lines is 1560 long, and the bottom of the picture lies further left than its top.
        readonly property real end: root.full ? -1560 : -16
        onTriggered: {
            root.nose = root.start - (Date.now() - began) * (root.full ? 4.9 : (root.start - end) / 300);
            if (root.nose <= end) { stop(); root.change.end() }
        }
    }

    Item {
        width: Math.max(0, root.nose); height: root.height
        clip: true
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        Frozen {
            width: root.width; height: root.height
            captureSource: root.change.screen
            onTaken: Themes.covered = true
            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, root.lean, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        }
    }
    Item {
        visible: ride.running
        x: root.nose
        height: root.height
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        Repeater {
            // x, y, width, height, colour. The windows are what is left open between them.
            model: root.full ? [
                // speed lines behind the tail
                [1240, 96, 150, 6, "#e8e6df"], [1240, 250, 220, 12, "#e8e6df"], [1240, 418, 90, 4, "#e8e6df"], [1240, 596, 180, 8, "#e8e6df"], [1240, 1010, 240, 14, "#e8e6df"], [1240, 1118, 110, 5, "#e8e6df"],
                [1240, 800, 200, 56, "#c6ff00"], [1464, 800, 48, 56, "#c6ff00"], [1536, 800, 20, 56, "#c6ff00"],
                // above the roof, below the floor
                [0, 0, 1240, 150, "#2a2a2a"], [50, 1204, 300, 236, "#2a2a2a"], [890, 1204, 300, 236, "#2a2a2a"], [0, 1180, 1240, 24, "#2a2a2a"],
                // the body round its windows and doors
                [0, 150, 1240, 180, "#e8e6df"], [0, 330, 80, 430, "#e8e6df"], [340, 330, 60, 430, "#e8e6df"], [660, 330, 85, 430, "#e8e6df"], [815, 330, 30, 430, "#e8e6df"], [915, 330, 85, 430, "#e8e6df"],
                [720, 330, 220, 30, "#e8e6df"], [720, 700, 220, 60, "#e8e6df"], [1180, 330, 60, 430, "#e8e6df"], [0, 760, 1240, 420, "#e8e6df"],
                [0, 796, 1240, 64, "#0e0e0e"], [0, 800, 1240, 56, "#c6ff00"], [0, 150, 1240, 6, "#0e0e0e"],
                [718, 156, 4, 1024, "#0e0e0e"], [828, 156, 4, 1024, "#0e0e0e"], [938, 156, 4, 1024, "#0e0e0e"],
                [80, 930, 420, 92, "#0e0e0e"], [0, 0, 16, 1204, "#c6ff00"]
            ] : [[0, 0, 16, 1440, "#c6ff00"]]
            Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: modelData[4]; antialiasing: true }
        }
        Repeater {
            model: root.full ? [[80, 330, 260, 430], [400, 330, 260, 430], [745, 360, 70, 340], [845, 360, 70, 340], [1000, 330, 180, 430]] : []
            Rectangle { required property var modelData; x: modelData[0] - 4; y: modelData[1] - 4; width: modelData[2] + 8; height: modelData[3] + 8; color: "transparent"; border { width: 8; color: "#0e0e0e" } antialiasing: true }
        }
        Item {
            visible: root.full
            Sign { x: 104; y: 976 - height / 2; width: 372; text: root.t.name + " ゆき"; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; color: "#c6ff00"; font.pixelSize: 44 }
            Sign { x: 80; y: 1066; text: Quickshell.env("USER") + " loop line"; color: "#0e0e0e"; font.pixelSize: 30 }
            Mono { x: 1080; y: 946; text: Switch.number(root.t); color: "#0e0e0e"; font { pixelSize: 56; bold: true } }
        }
    }
}
