import QtQuick
import QtQuick.Shapes
import Quickshell.Hyprland
import qs.core
import qs.services
import "ranks.js" as Ranks

// What stands around the tiled windows, in the gaps between them: a name plate on the upper edge, with the key that
// Super+Tab has for the window, a blow that runs out along the edge, and whose turn it is. Under the mouse that turns into three
// tiles: float, maximise, close. The desktop is below every window, so nothing here can cover one. hypr.lua says where they are.
Item {
    id: root
    required property var t
    required property var c
    required property var screen
    property var frames: []         // [address, x, y, w, h] with the border
    property bool lively: false     // not for the frames that have just come
    readonly property real k: 0.2126                                   // the lean, see Slant.qml
    readonly property string look: Look.light ? "-light" : ""
    readonly property color rest: Look.light ? "#b9b5a3" : c.line      // the border of a window without the focus, see hypr.lua
    // The same letters as in party select.
    readonly property var keys: {
        const space = Hyprland.monitors.values.find(m => m.name === screen?.name)?.activeWorkspace;
        const team = Windows.teams.find(t => t.id === Windows.idOf(space));
        return Ranks.members(team?.windows ?? [], space === Hyprland.focusedWorkspace ? Windows.front : null);
    }

    // Windows slide to a new place. What is around them comes when they are there.
    visible: false
    Timer { id: settle; interval: 300; onTriggered: { root.visible = true; Qt.callLater(() => root.lively = Qt.binding(() => root.visible && Look.motion === "full" && !Busy.on)) } }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell frames ")) return;
            const [, , name, list = ""] = event.data.split(" ");
            if (name !== root.screen?.name) return;
            root.visible = false;
            root.lively = false;
            root.frames = list.split(";").filter(f => f).map(f => f.split(",").map((n, i) => i ? +n : n));
            settle.restart();
        }
    }

    // A slab that leans: its foot, its width, and how far its foot and its top are above the edge.
    function slab(x, w, low, high) { return `M${x + low * k} ${40 - low}h${w}L${x + w + high * k} ${40 - high}h${-w}Z` }
    // The slabs that lose their force on their way through `room`: [chartreuse, white, their shadow].
    function blow(room) {
        const all = ["", "", ""];
        for (let x = 8, i = 0; x < Math.min(room - 20, 520); i++) {
            const left = 1 - x / 540, w = 3 + 30 * left ** 1.6, h = 9 + 27 * left ** .8;
            if (i % 3 === 1) all[2] += slab(x + 5, w, 0, h - 1);
            all[i % 3 === 1 ? 1 : 0] += slab(x, w, 3, h + 2);
            x += w + 7 + 5 * left;
        }
        return all;
    }
    component Cut: ShapePath { property var at; strokeWidth: -1; PathPolyline { path: [...at, at[0]].map(p => Qt.point(p[0], 40 + p[1])) } }
    component Line: ShapePath { property alias d: way.path; strokeWidth: -1; PathSvg { id: way } }
    component Word: Text { property real base; y: base - baselineOffset; textFormat: Text.PlainText; font { family: "Menu Lean"; capitalization: Font.AllUppercase } }

    Repeater {
        model: root.frames
        Item {
            id: frame
            required property var modelData
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData[0]) ?? null
            readonly property bool on: w !== null && w === Windows.front
            readonly property bool open: over.containsMouse
            readonly property string key: "JKLMUIOP"[root.keys.indexOf(w)] ?? ""
            readonly property real named: name.x + name.width + (on ? 26 : 24)      // where the name plate ends
            readonly property real room: width - named - (on ? 12 : 0) - (on ? 158 : 140)      // from there to whose turn it is
            property real run: 1
            x: modelData[1] - (root.screen?.x ?? 0); y: modelData[2] - (root.screen?.y ?? 0) - 40
            width: modelData[3]; height: modelData[4] + 40

            onOnChanged: if (on && root.lively) hit.restart()
            NumberAnimation { id: hit; target: frame; property: "run"; from: 0; to: 1; duration: 260; easing.type: Easing.OutQuint }

            Rectangle { visible: frame.on; x: -7; y: 47; width: parent.width; height: parent.height - 40; color: root.c.deep }

            // ---- the edge
            Item {
                visible: frame.on && frame.room > 42
                x: frame.named + 12; y: -10
                width: Math.max(0, frame.room) * frame.run; height: 50
                clip: frame.run < 1
                Shape {
                    id: slabs
                    readonly property var all: root.blow(frame.room)
                    y: 10
                    preferredRendererType: Shape.CurveRenderer
                    Cut { fillColor: root.c.deep; at: [[0, -1], [5, -9], [frame.room, -2], [frame.room, 0], [0, 0]] }
                    Line { fillColor: root.c.deep; d: slabs.all[2] }
                    Line { fillColor: root.c.acc; d: slabs.all[0] }
                    Line { fillColor: root.c.fg; d: slabs.all[1] }
                }
                Rectangle { y: 47; width: parent.width; height: 3; color: Look.light ? root.c.fg : root.c.acc }
            }
            Shape {
                visible: !frame.on && frame.room > 42
                x: frame.named
                preferredRendererType: Shape.CurveRenderer
                Line { fillColor: root.rest; d: Array.from({ length: Math.max(0, Math.floor((frame.room - 20) / 13)) }, (_, i) => root.slab(6 + i * 13, 3, 0, 12)).join("") }
            }

            // ---- the name
            Shape {
                readonly property real w: frame.named
                visible: frame.on
                preferredRendererType: Shape.CurveRenderer
                id: plate
                Cut { fillColor: root.c.deep; at: [[2, 3], [9, -31], [plate.w + 1, -38], [plate.w - 10, 3]] }
                Cut { fillColor: root.c.fg; at: [[3, 0], [12, -40], [plate.w + 15, -45], [plate.w + 2, 0]] }
                Cut { fillColor: root.c.acc; at: [[8, 0], [15, -36], [plate.w + 9, -40.5], [plate.w - 2, 0]] }
                // Her key, on a tile of its own that stands a little crooked.
                Cut { fillColor: frame.key ? root.c.black : "transparent"; at: [[14, 0], [18, -41], [52, -37], [46, 0]] }
            }
            Shape {
                visible: !frame.on
                preferredRendererType: Shape.CurveRenderer
                Line { fillColor: Look.light ? root.c.ghost : "#242424"; d: root.slab(8, frame.named - 16, 0, 32) }
                Line { fillColor: !frame.key ? "transparent" : Look.light ? root.rest : "#3a3a38"; d: root.slab(8, 34, 0, 32) }
            }
            Word { x: frame.on ? 26 : 22; base: frame.on ? 35 : 34.5; text: frame.key; color: frame.on ? root.c.acc : root.c.fg; font.pixelSize: frame.on ? 30 : 22 }
            Word {
                id: name
                x: frame.key ? (frame.on ? 58 : 60) : 24; base: frame.on ? 34.5 : 35
                // A narrow window has no blow, so the name gets its place.
                width: Math.min(implicitWidth, Math.max(30, frame.width - (frame.width > 760 ? 440 : 290)))
                elide: Text.ElideRight
                text: Apps.title(frame.w) || Apps.of(frame.w).name
                color: frame.on ? root.c.black : Look.light ? root.c.muted : "#aeaca5"
                font { pixelSize: frame.on ? 29 : 25; letterSpacing: 0.5 }
            }

            // ---- whose turn it is
            Shape {
                visible: !frame.on && !frame.open
                x: frame.width - 128
                preferredRendererType: Shape.CurveRenderer
                Line { fillColor: Look.light ? root.c.ghost : "#242424"; d: root.slab(0, 118, 0, 26) }
                Line { fillColor: Look.light ? root.rest : "#4a4a48"; d: root.slab(0, 5, 0, 26) + [0, 1, 2].map(i => root.slab(70 + i * 11, 6, 9, 17)).join("") }
            }
            Word { visible: !frame.on && !frame.open; x: frame.width - 104; base: 34.5; text: "wait"; color: root.c.muted; font { pixelSize: 18; letterSpacing: 1.5 } }
            Image {
                visible: frame.on && !frame.open
                x: frame.width - 206; y: -14
                width: 222; height: 54
                sourceSize: Qt.size(width, height)
                source: `strip/burst${root.look}.svg`
                scale: 0.6 + 0.4 * frame.run
            }
            Image {
                visible: frame.open
                x: frame.width - 176; y: -2
                width: 180; height: 42
                sourceSize: Qt.size(width, height)
                source: `strip/tiles-${["tile", "grow", "close"][over.at]}.svg`
            }

            Reach {
                width: parent.width; height: 40
                MouseArea { anchors.fill: parent; onClicked: Windows.go(frame.w) }
                MouseArea {
                    id: over
                    readonly property int at: Math.max(0, Math.min(2, Math.floor((mouseX - 22 - root.k * (20 - mouseY)) / 48)))
                    anchors.right: parent.right
                    width: 176; height: 40
                    hoverEnabled: true
                    onClicked: {
                        if (at === 0) Windows.choices(frame.w).find(choice => choice.name === "float or tile").run();
                        else if (at === 1) Hyprland.dispatch(`hl.dsp.window.fullscreen({ mode = "maximized", window = "address:0x${frame.w.address}" })`);
                        else Windows.close(frame.w);
                    }
                }
            }
        }
    }
}
