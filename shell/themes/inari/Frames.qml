import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services

// The frames of the tiled windows, in the gaps around them, and the way to her shrine on the edge of each. The desktop is below every window, so
// nothing here can cover one. hypr.lua says where the windows are.
Item {
    id: root
    required property var t
    required property var c
    required property var screen
    required property var window   // the one of the desktop
    property var frames: []        // [address, x, y, w, h]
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
    Repeater {
        model: root.frames
        Win {
            id: frame
            required property var modelData
            readonly property var app: Apps.of(w)
            w: Hyprland.toplevels.values.find(w => w.address === modelData[0]) ?? null
            t: root.t; c: root.c
            hollow: true
            lively: root.lively
            active: w !== null && w === Windows.front
            x: modelData[1] - (root.screen?.x ?? 0) - rim; y: modelData[2] - (root.screen?.y ?? 0) - head
            width: modelData[3] + 2 * rim; height: modelData[4] + head + rim
            title: Apps.title(w) || app.name
            onHeld: choices.ask(w, corner)
            Item { id: corner; parent: frame; x: 10; y: 0; width: 1; height: 48 }
            onMenu: Windows.go(w)
            end: 190
            Gates { parent: frame; visible: frame.width > 330; foot: frame.upper; from: frame.named; width: frame.width - 8; w: frame.w; on: frame.active; rise: frame.rise }
        }
    }
}
