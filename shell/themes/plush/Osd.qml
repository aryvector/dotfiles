import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: the shark gets longer, for a second. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.55 : 1)      // small over a film
    property bool microphone: false
    property int before: 0
    property bool up: true
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (!Audio.shows) return;
            root.up = Audio.volume >= root.before;
            root.before = Audio.volume;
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
    margins { bottom: 10 * unit; right: 24 * unit }        // 14 more are the shadow
    implicitWidth: 680 * size
    implicitHeight: 224 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 680; height: 224
        scale: root.size
        transformOrigin: Item.TopLeft
        Cushion {
            width: 680; height: 210
            c: root.c
            Sign { x: 60; y: 36; size: 42; name: root.microphone ? "mic" : root.off ? "mute" : "sound"; color: root.off ? root.c.muted : root.c.fg }
            Txt { t: root.t; x: 118; y: 42; text: root.microphone ? root.off ? "the microphone sleeps" : "the microphone listens" : root.off ? "shh, it sleeps" : root.up ? "louder, longer" : "softer, shorter"; color: root.c.fg; font.pixelSize: 25 }
            Big { t: root.t; anchors { right: parent.right; rightMargin: 56 } y: 24; text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.c.fg; font.pixelSize: 56 }
            Shark { t: root.t; c: root.c; light: Look.light; x: 60; y: 108; width: 564; height: 70; value: root.microphone ? root.off ? 0 : 1 : Audio.volume / 100; asleep: root.off }
        }
    }
}
