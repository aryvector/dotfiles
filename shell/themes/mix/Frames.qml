import QtQuick
import Quickshell.Hyprland
import qs.services
import "signs.js" as Signs

// The title strips of the tiled windows (Strip.qml), in the gap above each, and the glow around the one in use. The desktop is below every
// window, so nothing here can cover one. hypr.lua says where the windows are.
Item {
    id: root
    required property var t
    required property var c
    required property var screen
    required property var window   // the one of the desktop
    property var frames: []        // [address, x, y, w, h] with the border

    // Windows slide to a new place. What is around them comes when they are there.
    visible: false
    Timer { id: settle; interval: 300; onTriggered: root.visible = true }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell frames ")) return;
            const [, , name, list = ""] = event.data.split(" ");
            if (name !== root.screen?.name) return;
            root.visible = false;
            root.frames = list.split(";").filter(f => f).map(f => f.split(",").map((n, i) => i ? +n : n));
            settle.restart();
        }
    }
    Choices { id: choices; t: root.t; c: root.c; bar: root.window; below: true }
    Repeater {
        model: root.frames
        Win {
            id: frame
            required property var modelData
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData[0]) ?? null
            readonly property var app: Apps.of(w)
            t: root.t; c: root.c
            bare: true
            active: w !== null && w === Windows.front
            x: modelData[1] - (root.screen?.x ?? 0); y: modelData[2] - (root.screen?.y ?? 0) - 46
            width: modelData[3]; height: modelData[4] + 46
            Strip {
                parent: frame
                width: parent.width
                t: root.t; c: root.c
                active: frame.active
                seed: parseInt(frame.modelData[0].slice(-7, -1), 16) || 1
                title: Apps.title(frame.w) || frame.app.name.toLowerCase()
                icon: Signs.of(frame.app)
                onMenu: Windows.go(frame.w)
                onHeld: choices.ask(frame.w, corner)
                Item { id: corner; width: 340; height: 44 }
                // It floats, it is as large as the screen, it closes.
                buttons: [["min", () => run("float({ action = \"toggle\"")], ["max", () => run("fullscreen({ mode = \"maximized\"")], ["close", () => Windows.close(frame.w)]]
                function run(what) { Hyprland.dispatch(`hl.dsp.window.${what}, window = "address:0x${frame.modelData[0]}" })`) }
            }
        }
    }
}
