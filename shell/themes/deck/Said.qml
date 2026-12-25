import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What the last command did: "do not disturb: on", above the status line on the right for two seconds. The mouse goes
// through it.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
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
    margins { bottom: 68 * unit; right: 24 * unit }
    implicitWidth: plate.width * unit
    implicitHeight: plate.height * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Rectangle {
        id: plate
        width: row.width + 48; height: 72
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.k.c.bg
        border { width: 1; color: root.k.c.edge }
        Bracket { anchors.fill: parent; ink: root.k.c.acc; arm: 16; thick: 2 }
        Row {
            id: row
            x: 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18
            Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 420); text: root.word?.name ?? ""; font { pixelSize: 20; bold: true } }
            Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 760); text: root.word?.says ?? ""; color: root.k.c.accText; font.pixelSize: 18 }
        }
    }
}
