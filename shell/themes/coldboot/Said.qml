import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What just happened: "now playing", "caps lock: on". A field with snow on it above the lower panel, for two seconds. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property var word: Command.word
    readonly property string sign: ({ "now playing": "note", "caps lock": "key", "num lock": "key", keyboard: "key", microphone: "mic", bluetooth: "bt", "wi-fi": "wifi4", "power profile": "bolt", "do not disturb": "quiet" })[word?.name] ?? ""
    onWordChanged: {
        if (!word) return;
        if (!visible) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        stay.restart();
    }
    Timer { id: stay; interval: 2000 }

    visible: stay.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 64 * unit
    implicitWidth: (plate.width + 8) * unit
    implicitHeight: 80 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        width: plate.width + 8; height: 80
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle {
            id: plate
            y: 16
            width: Math.ceil((words.width + 40) / 2) * 2; height: 56
            color: root.c.bg
            border { width: 2; color: root.c.edge }
            Shade {}
            Lies {}
            Row {
                id: words
                x: 20
                height: plate.height
                spacing: 16
                Art { visible: !!root.sign; anchors.verticalCenter: parent.verticalCenter; size: 2; night: !!root.c.night; name: "s-" + (root.sign || "note") }
                Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 480); text: root.word?.name ?? ""; color: root.c.acc }
                Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 900); text: root.word?.says ?? ""; color: root.c.fg }
            }
        }
    }
}
