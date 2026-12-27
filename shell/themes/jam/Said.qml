import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What the last command did: "do not disturb: on", at the bottom right for two seconds. The mouse goes through it.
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
    margins { bottom: 10 * unit; right: 10 * unit }
    implicitWidth: (card.width + 28) * unit
    implicitHeight: 200 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        width: card.width + 28; height: 200
        scale: root.unit
        transformOrigin: Item.TopLeft
        Paper {
            id: card
            x: 12; y: 84; height: 96
            width: 150 + name.width + says.width + 60
            c: root.c; seed: 91
            Big { id: name; t: root.t; x: 138; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 460); text: root.word?.name ?? ""; color: root.c.fg; font.pixelSize: 28 }
            Word { id: says; t: root.t; x: 156 + name.width; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 2 } width: Math.min(implicitWidth, 900); text: root.word?.says ?? ""; color: root.c.accText; font.pixelSize: 22 }
            Art { t: root.t; night: !Look.light; name: "bun"; x: own ? 36 : 18; y: own ? -48 : -50; width: own ? 60 : 98 }
        }
    }
}
