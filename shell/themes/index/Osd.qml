import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// The volume after it changed: the halftone of the player as a ramp, as far as it is loud. In the lower right corner, for a
// second, and the mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: (screen?.height ?? 1440) / 1440 * (Busy.on ? 0.7 : 1)       // small over a film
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
    margins { bottom: (Busy.on ? 14 : 70) * unit; right: 14 * unit }
    implicitWidth: 540 * unit
    implicitHeight: 196 * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 540
        height: 196
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { anchors.fill: parent; color: root.s.bg }
        Rectangle {
            x: 10; y: 10
            width: 520; height: 176
            color: root.s.card
            border { width: 1; color: root.s.line }
            Rectangle { width: 3; height: parent.height; color: root.off ? root.s.muted : root.s.acc }
            Section { x: 20; y: 14; width: 482; s: root.s; title: root.microphone ? "microphone" : "volume"; lit: !root.off; count: root.off ? "muted" : root.microphone ? "on" : Audio.volume > 100 ? "louder than full" : "" }
            // The digits stand on one line, not the old style ones of the clock.
            Serif { x: 20; y: 50; width: 140; height: 90; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.off ? root.s.muted : root.s.fg; font { pixelSize: root.off || root.microphone ? 54 : 76; features: { "lnum": 1 } } text: root.off ? "off" : root.microphone ? "on" : Audio.volume }
            Halftone {
                x: 142; y: 50
                ink: root.off ? root.s.muted : root.s.fg
                levels: Array.from({ length: 24 }, (_, i) => root.microphone ? (root.off ? 0 : 0.5) : 100 * i / 24 < Audio.volume ? 0.17 + 0.83 * i / 23 : 0)
            }
            Rectangle {
                x: 20; y: 152
                width: 482; height: 8
                visible: !root.microphone
                color: root.s.ghost
                Rectangle { height: 8; width: 482 * Math.min(1, Audio.volume / 100); color: root.off ? root.s.muted : root.s.acc }
            }
        }
    }
}
