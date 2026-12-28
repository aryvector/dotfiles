import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services

// The strips of the tiled windows, in the gaps above them. The desktop is below every window, so nothing here can cover one.
// hypr.lua says where the windows are.
Item {
    id: root
    required property var k
    required property var screen
    required property var window   // the one of the desktop
    property var frames: []        // [address, x, y, w, h] with the border, from left to right and down
    property bool lively: false    // not for the strips that have just come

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
            root.frames = list.split(";").filter(f => f).map(f => f.split(",").map((n, i) => i ? +n : n)).sort((a, b) => a[1] - b[1] || a[2] - b[2]);
            settle.restart();
        }
    }
    Choices { id: choices; k: root.k; bar: root.window; below: true }
    Repeater {
        model: root.frames
        Strip {
            id: strip
            required property var modelData
            required property int index
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData[0]) ?? null
            readonly property var app: Apps.of(w)
            k: root.k
            number: index + 1
            active: w !== null && w === Windows.front
            lively: root.lively
            x: modelData[1] - (root.screen?.x ?? 0); y: modelData[2] - (root.screen?.y ?? 0) - height
            width: modelData[3]
            title: Apps.title(w) || app.name
            onChosen: Windows.go(w)
            onAsked: choices.ask(w, corner)
            Item { id: corner; x: 0; y: 0; width: 1; height: strip.height }
            // It floats, it is as large as the screen, it closes.
            buttons: [["tile", () => Windows.choices(w).find(choice => choice.name === "float or tile")?.run()], ["grow", () => Hyprland.dispatch(`hl.dsp.window.fullscreen({ mode = "maximized", window = "address:0x${modelData[0]}" })`)], ["close", () => Windows.close(w)]]
        }
    }
}
