import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services

// Above a tiled window: its title on a label that was torn off, and the tape behind it, with a crack that opens to the right. In use a
// pale hand crawls out of it; asleep three finger tips are left on the lip. Under the mouse the signs stand in the hole: float,
// maximise, close. The pictures have one pixel for each cell of 2 by 2.
Item {
    id: root
    property var t
    property var c
    property var w: null
    readonly property bool on: w !== null && w === Windows.front
    readonly property bool open: over.containsMouse
    readonly property string look: (on ? "" : "-asleep") + (Look.light ? "-light" : "")
    readonly property int label: Math.floor((name.width + 62) / 4) * 4 - 14      // up to its torn end
    property real rip: 1              // how far the crack has run
    height: 46

    onOnChanged: if (on && Look.motion === "full" && !Busy.on) run.restart()
    NumberAnimation { id: run; target: root; property: "rip"; from: 0; to: 1; duration: 220; easing.type: Easing.InQuad }

    component Cells: Image { property string name; source: `strip/${name}.png`; smooth: false }
    component Tape: Item {
        id: tape
        property string look
        width: grid.width; height: 20
        clip: true
        Cells { visible: tape.width > 580; width: tape.width - 580; height: 20; fillMode: Image.TileHorizontally; horizontalAlignment: Image.AlignLeft; name: "tape" + tape.look }
        Cells { x: grid.width - 580; name: "crack" + tape.look }
    }
    Item {
        id: grid
        y: 6
        width: Math.ceil(root.width / 2); height: 20
        scale: 2
        transformOrigin: Item.TopLeft
        Tape { visible: !root.on || root.rip < 1; look: Look.light ? "-asleep-light" : "-asleep" }
        Tape { visible: root.on; width: Math.round(grid.width * root.rip); look: Look.light ? "-light" : "" }
        Cells { visible: root.on && !root.open; x: grid.width - 78 + Math.round(24 * Math.max(0, 4 * (1 - root.rip))); y: -3; name: "hand" }
        Cells { visible: !root.on && !root.open; x: grid.width - 40; y: 10; name: "tips" }
        Cells { visible: root.open; x: grid.width - 84; name: "hole-" + ["tile", "grow", "close"][over.at] + (Look.light ? "-light" : "") }
        Cells { width: root.label / 2; height: 20; fillMode: Image.TileHorizontally; horizontalAlignment: Image.AlignLeft; name: "label" + root.look }
        Cells { x: root.label / 2; name: "label-end" + root.look }
    }
    Dot {
        id: name
        t: root.t
        x: 18; y: 37 - baselineOffset
        width: Math.min(implicitWidth, Math.max(30, root.width - 270))
        text: Apps.title(root.w) || Apps.of(root.w).name
        color: root.on ? "#ffffff" : root.c.grey
        cast: root.on ? 3 : 0
        font.pixelSize: 32
    }
    Reach {
        y: 6; width: parent.width; height: 40
        MouseArea { anchors.fill: parent; onClicked: Windows.go(root.w) }
        MouseArea {
            id: over
            readonly property int at: Math.max(0, Math.min(2, Math.floor((mouseX - 6) / 52)))
            anchors.right: parent.right
            width: 168; height: 40
            hoverEnabled: true
            onClicked: {
                if (at === 0) Windows.choices(root.w).find(choice => choice.name === "float or tile").run();
                else if (at === 1) Hyprland.dispatch(`hl.dsp.window.fullscreen({ mode = "maximized", window = "address:0x${root.w.address}" })`);
                else Windows.close(root.w);
            }
        }
    }
}
