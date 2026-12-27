import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What the last command did: "do not disturb: on", at the bottom right for two seconds. The mouse goes through it.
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
    anchors { bottom: true; right: true }
    implicitWidth: (card.width + 48) * unit
    implicitHeight: 144 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        RectangularShadow { x: 24; y: 16; width: card.width; height: 104; offset.y: 6; blur: 16; color: "#7714183a" }
        Rectangle {
            id: card
            x: 24; y: 16
            width: words.width + 60; height: 104
            color: root.c.paper
            Rectangle { width: 10; height: parent.height; color: root.c.orange }
            Row {
                id: words
                x: 34; height: 104
                spacing: 16
                Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 460); text: root.word?.name ?? ""; color: root.c.ink; font.pixelSize: 28 }
                Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 800); text: root.word?.says ?? ""; color: root.c.ink; font.pixelSize: 24 }
            }
        }
    }
}
