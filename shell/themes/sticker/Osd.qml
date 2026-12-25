import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: a card above the dock, for a second. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: (screen?.height ?? 1440) / 1440
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (Busy.on) return;
            root.microphone = ofMicrophone;
            if (!root.visible) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            stay.restart();
        }
    }
    Timer { id: stay; interval: 1000 }

    visible: stay.running && !Busy.on
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 146 * unit
    implicitWidth: 468 * unit
    implicitHeight: 128 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 468
        height: 128
        scale: root.unit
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
