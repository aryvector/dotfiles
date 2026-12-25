import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// What the last command did, in the lower right corner for two seconds. The mouse goes through it.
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
    margins { bottom: 70 * unit; right: 14 * unit }
    implicitWidth: (words.width + 60) * unit
    implicitHeight: 80 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { width: words.width + 60; height: 80; color: root.s.bg }
        Rectangle {
            x: 10; y: 10
            width: words.width + 40; height: 60
            color: root.s.card
            border { width: 1; color: root.s.line }
            Rectangle { width: 3; height: parent.height; color: root.s.acc }
            Row {
                id: words
                x: 20
                height: parent.height
                spacing: 14
                Serif { width: Math.min(implicitWidth, 480); height: 58; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 24; text: root.word?.name ?? "" }
                Mono { height: 60; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; text: root.word?.says ?? "" }
            }
        }
    }
}
