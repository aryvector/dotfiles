import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services
import "ranks.js" as Ranks

// What stands around the tiled windows, in the gaps between them: a name plate on the upper edge, with the key that
// Super+Tab has for the window, and the blue layer behind the one in focus. The desktop is below every window, so
// nothing here can cover one or take a click. hypr.lua says where the windows are.
Item {
    id: root
    required property var t
    required property var c
    required property var screen
    property var frames: []         // [address, x, y, w, h] with the border
    readonly property int high: 20
    readonly property color rest: Look.light ? "#b9b5a3" : c.line      // the border of a window without the focus, see hypr.lua
    // The same letters as in party select.
    readonly property var keys: {
        const space = Hyprland.monitors.values.find(m => m.name === screen?.name)?.activeWorkspace;
        const team = Windows.teams.find(t => t.id === Windows.idOf(space));
        return Ranks.members(team?.windows ?? [], space === Hyprland.focusedWorkspace ? Windows.front : null);
    }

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

    Repeater {
        model: root.frames
        Item {
            id: frame
            required property var modelData
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData[0]) ?? null
            readonly property bool on: w !== null && w === Windows.front
            readonly property int place: root.keys.indexOf(w)
            x: modelData[1] - (root.screen?.x ?? 0); y: modelData[2] - (root.screen?.y ?? 0)
            width: modelData[3]; height: modelData[4]

            Rectangle { visible: frame.on; x: -7; y: 7; width: parent.width; height: parent.height; color: root.c.deep }
            // The stripes of the desktop, small.
            Slant { visible: frame.on; x: 6; y: -height; width: 4; height: root.high; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.fg } }
            Slant { visible: frame.on; x: 14; y: -height; width: 14; height: root.high; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.deep } }
            Slant {
                x: frame.on ? 32 : 6; y: -height
                width: label.width + 24; height: root.high
                Rectangle { anchors.fill: parent; antialiasing: true; color: frame.on ? root.c.acc : root.rest }
                Row {
                    id: label
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9
                    Display { t: root.t; visible: frame.place >= 0; text: "JKLMUIOP"[frame.place] ?? ""; font.pixelSize: 16; color: frame.on || Look.light ? root.t.now.black : root.c.acc }
                    Display { t: root.t; text: Apps.of(frame.w).name; textFormat: Text.PlainText; font.pixelSize: 16; color: frame.on ? root.t.now.black : root.c.fg }
                }
            }
        }
    }
}
