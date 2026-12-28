import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What just happened: "now playing", "caps lock: on". A slanted plate over the bar, for two seconds. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property var word: Command.word
    readonly property string sign: ({ "now playing": "tape", "caps lock": "key", "num lock": "key", keyboard: "key", microphone: "mic", bluetooth: "bt", "wi-fi": "net", "power profile": "bolt", "do not disturb": "quiet" })[word?.name] ?? ""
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
    margins.bottom: (Windows.bare.includes(screen?.name ?? "") ? 246 : 62) * unit      // the mask and the song of an empty desktop stay free
    implicitWidth: (paper.width + 12) * unit
    implicitHeight: 92 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        width: paper.width + 12; height: 92
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft
        Slab {
            id: paper
            x: 6; y: 6
            width: Math.ceil(words.width) + 64; height: 80
            fill: root.c.ground; ink: root.c.rim; thick: 2
            Row {
                id: words
                x: 32
                height: paper.height
                spacing: 18
                Sign { visible: !!root.sign; anchors.verticalCenter: parent.verticalCenter; name: root.sign; size: 38; ink: root.c.groundHot }
                Say { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 420); text: root.word?.name ?? ""; color: root.c.groundMuted }
                Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 1000); size: 32; text: root.word?.says ?? ""; color: root.c.onGround }
            }
        }
    }
}
