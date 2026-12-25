import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What the last command did: "do not disturb: on", above the dock for two seconds. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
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
    margins { bottom: 134 * unit; right: 16 * unit }
    implicitWidth: (card.width + 8) * unit
    implicitHeight: 128 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Card {
            id: card
            y: 46; width: 80 + name.width + says.width + 66; height: 74
            t: root.t; c: root.c
            shadow: root.t.dark.acc
            Mono { id: name; t: root.t; x: 80; width: Math.min(implicitWidth, 420); height: 34; verticalAlignment: Text.AlignVCenter; text: root.word?.name ?? ""; color: root.c.fg; font.bold: true }
            Mono { id: says; t: root.t; x: 98 + name.width; width: Math.min(implicitWidth, 900); height: 34; verticalAlignment: Text.AlignVCenter; text: root.word?.says ?? ""; color: root.c.accText }
        }
        Blink { t: root.t; light: Look.light; x: 14; y: 0; width: 92; mood: "idle" }
    }
}
