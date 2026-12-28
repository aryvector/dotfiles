import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services

// The strips of the tiled windows, in the gaps above them. The desktop is below every window, so nothing here can cover one.
// hypr.lua says where the windows are.
Item {
    id: root
    required property var s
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
    Choices { id: choices; s: root.s; bar: root.window; under: true }
    Repeater {
        model: root.frames
        Strip {
            id: strip
            required property var modelData
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData[0]) ?? null
            readonly property var program: Apps.of(w)
            readonly property string named: Apps.title(w)
            s: root.s
            active: w !== null && w === Windows.front
            x: modelData[1] - (root.screen?.x ?? 0); y: modelData[2] - (root.screen?.y ?? 0) - height
            width: modelData[3]
            app: named ? program.name.toLowerCase() : ""
            title: named || program.name
            onChosen: Windows.go(w)
            onAsked: choices.ask(w, corner)
            Item { id: corner; x: 0; y: 0; width: 1; height: strip.height }
            // It floats, it is as large as the screen, it closes.
            buttons: [["tile", () => Windows.choices(w).find(choice => choice.name === "float or tile")?.run()], ["grow", () => Hyprland.dispatch(`hl.dsp.window.fullscreen({ mode = "maximized", window = "address:0x${modelData[0]}" })`)], ["close", () => Windows.close(w)]]
        }
    }
}
