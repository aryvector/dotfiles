import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin

// What the last command did, on a slab in the lower right corner for two seconds. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property var word: Command.word

    onWordChanged: {
        if (!word) return;
        if (!visible) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        stay.restart();
    }
    Timer { id: stay; interval: 2000 }

    visible: stay.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins.bottom: 24 * unit
    implicitWidth: (words.width + 190) * unit
    implicitHeight: 112 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        width: words.width + 190; height: 112
        scale: root.unit
        transformOrigin: Item.TopLeft
        Draw {
            anchors.fill: parent
            on: [root.s, words.width]
            draw: (c, w, h) => {
                Kit.claw(c, w + 20, 4, 14, 34, 30, -14);
                Kit.slab(c, [[56, 24], [w + 10, 24], [w + 10, 104], [66, 104], [34, 84]], { fill: root.s.plate, line: root.s.hair, hi: [[60, 27], [w, 27]], hic: Kit.C.red, tone: () => Kit.poly(c, [[56, 24], [104, 24], [80, 104], [20, 104]], Kit.C.red) });
            }
        }
        Sign { x: 52; y: 50; width: 26; height: 26; name: "tick"; ink: root.s.onRed }
        Row {
            id: words
            x: 120; y: 24
            height: 80
            spacing: 16
            Big { width: Math.min(implicitWidth, 520); height: 80; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 28; text: root.word?.name ?? "" }
            Mono { height: 82; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.gold; font.pixelSize: 17; text: root.word?.says ?? "" }
        }
    }
}
