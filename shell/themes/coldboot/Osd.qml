import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: a small window with the slider, at the lower right above the panel. Smaller over a film.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.5 : 1)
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
    margins { bottom: (Busy.on ? 24 : 64) * unit; right: 24 * unit }
    implicitWidth: 568 * size
    implicitHeight: 184 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 568; height: 184
        scale: root.size
        transformOrigin: Item.TopLeft
        Win {
            t: root.t; c: root.c
            active: true
            y: 16
            width: 560; height: 160
            title: root.microphone ? "Microphone" : "Volume"
            Art { x: 20; y: 24; size: 3; night: !!root.c.night; name: root.microphone ? "s-mic" : root.off ? "s-mute" : "s-vol" }
            Track { visible: !root.microphone; t: root.t; c: root.c; x: 82; y: 26; width: 380; value: Audio.volume / 100; dim: root.off }
            Mono { t: root.t; x: root.microphone ? 88 : 466; y: 28; width: root.microphone ? 430 : 64; horizontalAlignment: root.microphone ? Text.AlignLeft : Text.AlignRight; text: root.microphone ? root.off ? "nobody hears you" : "it hears you" : root.off ? "off" : Audio.volume; color: root.off ? root.c.hot : root.c.fg }
        }
    }
}
