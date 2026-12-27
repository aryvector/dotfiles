import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: more jam or less, at the bottom right for a second. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.62 : 1)      // small over a film
    property bool microphone: false
    property int before: 0
    property bool more: true
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (!Audio.shows) return;
            root.microphone = ofMicrophone;
            if (Audio.volume !== root.before) root.more = Audio.volume > root.before;
            root.before = Audio.volume;
            if (!root.visible) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            stay.restart();
        }
    }
    Component.onCompleted: before = Audio.volume
    Timer { id: stay; interval: Audio.stay }

    visible: stay.running && Audio.shows
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: 8 * unit; right: 8 * unit }       // the card stands 24 from the edges, its shadow does not count
    implicitWidth: 612 * size
    implicitHeight: 252 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 612; height: 252
        scale: root.size
        transformOrigin: Item.TopLeft
        Paper {
            x: 14; y: 18
            width: 580; height: 214
            rotation: -1
            c: root.c; seed: 81
            Sign { x: 40; y: 40; name: root.microphone ? root.off ? "deaf" : "mic" : root.off ? "mute" : "vol"; size: 42; thick: 2.6; color: root.c.fg }
            Word { t: root.t; x: 98; y: 45; text: root.microphone ? "microphone" : root.off ? "no jam" : root.more ? "more jam" : "less jam"; color: root.c.fg; font.pixelSize: 24 }
            Big { t: root.t; anchors { right: parent.right; rightMargin: 40 } y: 24; text: root.microphone ? root.off ? "off" : "on" : root.off ? "off" : Audio.volume; color: root.c.fg; font.pixelSize: 54 }
            JamBar { id: jam; t: root.t; c: root.c; x: 40; y: 114; width: 500; height: 46; value: root.microphone ? root.off ? 0 : 1 : Audio.volume / 100; dry: root.off }
            Art { visible: !root.off; t: root.t; night: !Look.light; name: "berry"; x: Math.min(500 - 20, 40 + jam.part * 500 - 62 + (own ? 14 : 0)); y: 92; width: own ? 62 : 92; rotation: -8 }
        }
    }
}
