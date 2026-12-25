import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: a small leaf over the right end of the band, for a second. The mouse goes through it.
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
    anchors { bottom: true; right: true }
    // On an empty page under the tall band, else on top of the strip.
    margins { bottom: (Windows.bare.includes(screen?.name) ? 16 : 64) * unit; right: 20 * unit }
    implicitWidth: 400 * unit
    implicitHeight: 60 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Rectangle {
        width: 400
        height: 60
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.card
        border { width: 2; color: root.c.rule }
        Serif { id: name; t: root.t; x: 22; anchors.verticalCenter: parent.verticalCenter; text: root.microphone ? "Microphone" : "Volume"; color: root.c.fg; font { pixelSize: 24; italic: true } }
        Rectangle {
            id: track
            visible: !root.microphone
            anchors { left: name.right; leftMargin: 20; right: parent.right; rightMargin: 76; verticalCenter: parent.verticalCenter }
            height: 1
            color: root.c.muted
            readonly property real at: width * Math.min(1, Audio.volume / 100)
            Rectangle { y: -1; width: parent.at; height: 3; color: root.off ? root.c.muted : root.c.fg }
            Rectangle { x: parent.at - 4; y: -9; width: 9; height: 19; color: root.off ? root.c.muted : root.c.fg }
        }
        Mono {
            t: root.t
            anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
            text: root.off ? "off" : root.microphone ? "on" : Audio.volume
            color: root.off ? root.c.muted : root.c.acc
        }
    }
}
