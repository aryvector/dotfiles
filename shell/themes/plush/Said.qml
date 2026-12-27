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
    margins { bottom: 10 * unit; right: 24 * unit }
    implicitWidth: card.width * unit
    implicitHeight: 124 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Cushion {
            id: card
            width: words.width + 168; height: 110
            c: root.c
            pull: 6; corner: 40
            Sewn { t: root.t; light: Look.light; name: "fin"; x: 34; y: 30; width: 58; height: 51 }
            Row {
                id: words
                x: 112; height: 108
                spacing: 16
                Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 460); text: root.word?.name ?? ""; color: root.c.fg }
                Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 800); text: root.word?.says ?? ""; color: root.c.fg; font.pixelSize: 24 }
            }
        }
    }
}
