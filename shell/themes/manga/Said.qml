import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// What the last command did, as a caption in the lower right corner for two seconds. The mouse goes through it.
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
    margins { bottom: 40 * unit; right: 40 * unit }
    implicitWidth: (words.width + 60) * unit
    implicitHeight: 80 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { x: 10; y: 10; width: words.width + 48; height: 68; color: root.s.acc }
        Rectangle {
            width: words.width + 48; height: 68
            color: root.s.bg
            border { width: 4; color: root.s.fg }
            Row {
                id: words
                x: 24
                height: parent.height
                spacing: 16
                Dela { width: Math.min(implicitWidth, 480); anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; s: root.s; font.pixelSize: 26; text: root.word?.name ?? "" }
                Mono { anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.accText; font { pixelSize: 18; bold: true } text: root.word?.says ?? "" }
            }
        }
    }
}
