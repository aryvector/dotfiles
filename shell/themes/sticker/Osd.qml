import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: a card at the right above the dock, for a second. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.7 : 1)      // small over a film
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (!Audio.shows) return;
            root.microphone = ofMicrophone;
            if (!root.visible) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            stay.restart();
        }
    }
    Timer { id: stay; interval: Audio.stay }

    visible: stay.running && Audio.shows
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    // The shadow does not count: the card stands 24 from the edge and from the dock, over a film in the corner.
    margins { bottom: (Busy.on ? 16 : 134) * unit; right: 16 * unit }
    implicitWidth: 468 * size
    implicitHeight: 128 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 468
        height: 128
        scale: root.size
        transformOrigin: Item.TopLeft
        Card {
            y: 46; width: 460; height: 74
            t: root.t; c: root.c
            shadow: root.off ? root.c.shade : root.microphone ? root.t.dark.blue : root.t.dark.acc
            Mono { t: root.t; x: 80; width: 60; height: 34; verticalAlignment: Text.AlignVCenter; text: root.microphone ? "mic" : "sound"; color: root.c.muted }
            Track { visible: !root.microphone; c: root.c; x: 146; anchors.verticalCenter: parent.verticalCenter; width: 200; height: 22; value: Audio.volume / 100; tone: root.off ? root.c.line : root.t.dark.acc }
            Mono { t: root.t; anchors.right: parent.right; height: 34; verticalAlignment: Text.AlignVCenter; text: root.off ? "off" : root.microphone ? "it hears you" : Audio.volume + "%"; color: root.off ? root.c.muted : root.c.fg; font.bold: true }
        }
        Blink { t: root.t; light: Look.light; x: 14; y: 0; width: 92; mood: root.off ? "sleep" : root.microphone ? "look" : "music" }
    }
}
