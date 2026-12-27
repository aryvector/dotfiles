import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed, at the lower right: heart lights on a wire by night, a name tag with five hearts by day. Small over
// a film.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.62 : 1)
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted
    readonly property real loud: off ? 0 : microphone ? 1 : Math.min(1, Audio.volume / 100)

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
    margins { bottom: 24 * unit; right: 24 * unit }
    implicitWidth: 760 * size
    implicitHeight: 200 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 760; height: 200
        scale: root.size
        transformOrigin: Item.TopLeft
        Repeater {      // the light of the lamps
            model: Look.light ? 0 : 5
            Art { required property int index; visible: root.loud * 5 - index > 0.3; name: "halo"; x: lamps.xs[index] - 34; y: lamps.ys[index] - 34 }
        }
        Art { name: "volume"; paper: true; x: Look.light ? 60 : 0; y: Look.light ? 30 : 0 }
        Hand { size: 14; x: Look.light ? 124 : 52; y: Look.light ? 56 : 62; text: root.microphone ? "mic" : Look.light ? "vol" : "volume"; color: root.c.litFg }
        Hand { size: 24; x: Look.light ? 124 : 52; y: Look.light ? 86 : 90; text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.c.litFg }
        Repeater {
            id: lamps
            // Where the hearts hang: on the wire, or in a row that is not quite straight.
            readonly property var xs: [0, 1, 2, 3, 4].map(i => Look.light ? 256 + 80 * i : 2 * (138 + 46 * i))
            readonly property var ys: [0, 1, 2, 3, 4].map(i => Look.light ? 66 + i % 2 * 4 : 2 * Math.round(23 + 17.6 * Math.sin((141 + 46 * i) / 350 * Math.PI)))
            model: 5
            Hearts { required property int index; x: lamps.xs[index] - 4; y: lamps.ys[index] - 4; count: 1; size: 34; value: root.loud * 5 - index; paper: true }
        }
    }
}
