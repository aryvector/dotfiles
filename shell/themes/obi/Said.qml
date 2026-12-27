import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// What the last command did: "do not disturb: on", over the right end of the band for two seconds. The mouse goes through it.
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
    // Under the tall band of an empty page, else on top of the strip.
    margins { bottom: (Windows.empty.includes(screen?.name) ? 24 : 66) * unit; right: 24 * unit }
    implicitWidth: leaf.width * unit
    implicitHeight: 60 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Rectangle {
        id: leaf
        width: name.width + says.width + 62; height: 60
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.card
        border { width: 2; color: root.c.rule }
        Serif { id: name; t: root.t; x: 22; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 420); height: 30; text: Words.title(root.word?.name ?? ""); color: root.c.fg; font { pixelSize: 24; italic: true } }
        Mono { id: says; t: root.t; anchors { left: name.right; leftMargin: 18; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 900); text: root.word?.says ?? ""; color: root.c.acc }
    }
}
