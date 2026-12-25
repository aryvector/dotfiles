import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What the last command did: "do not disturb: on", on a slip of paper at the top right for two seconds. The mouse goes
// through it.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Object.assign({}, t.dark, t.light) })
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
    anchors { top: true; right: true }
    margins { top: 56 * unit; right: (Notifs.shown.length ? 456 : 16) * unit }      // beside the notifications
    implicitWidth: plate.width * unit
    implicitHeight: plate.height * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Rectangle {
        id: plate
        width: row.width + 40; height: 64
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.k.c.bg
        border { width: 2; color: root.k.c.fg }
        Row {
            id: row
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16
            Brush { k: root.k; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 420); elide: Text.ElideRight; text: root.word?.name ?? ""; font.pixelSize: 24 }
            Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 700); text: root.word?.says ?? ""; color: root.k.c.muted; font.pixelSize: 16 }
        }
    }
}
