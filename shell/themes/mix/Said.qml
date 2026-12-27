import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What the last command did: "do not disturb: on", on a lit plate under the bar for two seconds. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: t.dark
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
    anchors.top: true
    margins.top: 40 * unit
    implicitWidth: (plate.width + 48) * unit
    implicitHeight: 96 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Rectangle {
        id: plate
        x: 24 * root.unit; y: 24 * root.unit
        width: words.width + 44; height: 48
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.lit
        Glow { z: -1; lit: true }
        Row {
            id: words
            x: 20
            height: 48
            spacing: 14
            Hearts { anchors.verticalCenter: parent.verticalCenter; count: 1; size: 11; value: 1; on: "lit" }
            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 480); text: root.word?.name ?? ""; color: root.c.ink }
            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 700); text: root.word?.says ?? ""; color: root.c.litSoft }
        }
    }
}
