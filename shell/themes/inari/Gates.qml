import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services

// The way to her shrine, on the upper edge of a tiled window: gates that grow towards her, lit while the window is in use, and at their
// end she herself, or curled up while it is not. Under the mouse three gates stand there: float, maximise, close.
Item {
    id: root
    required property var w
    property bool on: false
    property real rise: 1             // from 0 to 1 when the window comes into use
    property real foot: 0             // the edge they stand on
    property real from: 0             // how far the name reaches
    readonly property bool open: over.containsMouse
    readonly property real middle: width - (open ? 184 : on ? 126 : 110) - 26      // of the last gate
    // How many gates there are pictures of, and how wide: the most that fit beside the three gates.
    readonly property var row: [[25, 728], [16, 576], [10, 423], [6, 287], [3, 163]].find(([, wide]) => wide < width - from - 150) ?? null

    Image {
        visible: root.on && !!root.row
        opacity: root.rise
        x: root.middle - 124 - 260; y: root.foot - 40
        width: 520; height: 40
        sourceSize: Qt.size(width, height)
        source: "strip/glow.svg"
    }
    Item {
        visible: !!root.row
        x: root.middle + 30 - gates.width; y: root.foot - 42
        width: gates.width * (root.on ? root.rise : 1); height: 42
        clip: root.on && root.rise < 1
        Image {
            id: gates
            width: root.row?.[1] ?? 0; height: 42
            sourceSize: Qt.size(width, height)
            source: root.row ? `strip/gates-${root.row[0]}${root.on ? "" : Look.light ? "-asleep-light" : "-asleep"}.svg` : ""
        }
    }
    Image { visible: root.on && !root.open; x: root.width - 126; y: root.foot - 50; width: 112; height: 50; sourceSize: Qt.size(width, height); source: "strip/fox.svg" }
    Image { visible: !root.on && !root.open; x: root.width - 108; y: root.foot - 32; width: 82; height: 32; sourceSize: Qt.size(width, height); source: "strip/fox-asleep.svg" }
    Image { visible: root.open; x: root.width - 194; y: root.foot - 45; width: 192; height: 45; sourceSize: Qt.size(width, height); source: `strip/gate-${["tile", "grow", "close"][over.at]}.svg` }

    Reach {
        anchors.right: parent.right
        y: root.foot - 46; width: 194; height: 46
        MouseArea {
            id: over
            readonly property int at: Math.max(0, Math.min(2, Math.floor((mouseX - 15) / 54)))
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (at === 0) Windows.choices(root.w).find(choice => choice.name === "float or tile").run();
                else if (at === 1) Hyprland.dispatch(`hl.dsp.window.fullscreen({ mode = "maximized", window = "address:0x${root.w.address}" })`);
                else Windows.close(root.w);
            }
        }
    }
}
