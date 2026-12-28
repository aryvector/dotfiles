import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services

// The frames of the tiled windows, in the gaps around them. The desktop is below every window, so nothing here can cover one.
// hypr.lua says where the windows are.
Item {
    id: root
    required property var t
    required property var c
    required property var screen
    required property var window   // the one of the desktop
    property var frames: []        // [address, x, y, w, h] with the border
    property bool lively: false    // not for the frames that have just come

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
    Choices { id: choices; t: root.t; c: root.c; bar: root.window; below: true }
    // The first window that sleeps and has room for it: a cat waits on its edge.
    readonly property string perch: { const free = root.frames.find(f => f[3] > 700 && f[2] > 60 && !(Windows.front?.address === f[0])); return free ? free[0] : "" }
    Repeater {
        model: root.frames
        Win {
            required property var modelData
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData[0]) ?? null
            readonly property var app: Apps.of(w)
            t: root.t; c: root.c
            id: frame
            hollow: true
            lively: root.lively
            active: w !== null && w === Windows.front
            seed: parseInt(modelData[0].slice(-7, -1), 16) || 1
            x: modelData[1] - (root.screen?.x ?? 0) - rim; y: modelData[2] - (root.screen?.y ?? 0) - head
            width: modelData[3] + 2 * rim; height: modelData[4] + head + rim
            title: Apps.title(w) || app.name
            onHeld: choices.ask(w, corner)
            onMenu: Windows.go(w)
            Item { id: corner; parent: frame; x: 10; y: 0; width: 1; height: 54 }
            Beast { parent: frame; visible: root.perch === modelData[0] && frame.named < x - 20; name: "cat"; high: 66; ink: root.c.ink; x: frame.width - 250; y: frame.head - 6 - high }
            Reach { id: overName; parent: frame.tab; anchors.fill: parent; Binding { target: frame.grip; property: "parent"; value: overName.inside } }
            Reach { id: overEyes; parent: frame.look; anchors.fill: parent; Binding { target: frame.look.grip; property: "parent"; value: overEyes.inside } }
            // It floats, it is as large as the screen, it closes.
            buttons: [["min", () => run("float({ action = \"toggle\"")], ["max", () => run("fullscreen({ mode = \"maximized\"")], ["close", () => Windows.close(w)]]
            function run(what) { Hyprland.dispatch(`hl.dsp.window.${what}, window = "address:0x${modelData[0]}" })`) }
        }
    }
}
