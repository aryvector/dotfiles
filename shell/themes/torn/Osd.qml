import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: so many cells, in the lower right corner for a second, smaller over a film. The mouse goes
// through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real side: 24 * (screen?.height ?? 1440) / 1440
    readonly property real edge: side + (Busy.on ? 0 : 46 * Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000))     // above the bar
    readonly property real unit: (screen?.height ?? 1440) / 1440 * (Busy.on ? 0.7 : 1)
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
    margins { bottom: edge; right: side }
    implicitWidth: 590 * unit
    implicitHeight: 90 * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { x: 13; y: 13; width: 576; height: 76; color: Look.light ? root.c.hot : "#000000" }
        Rectangle { width: 579; height: 79; color: root.c.plate }
        Slab { t: root.t; c: root.c; x: 3; y: 3; width: 573; height: 73 }
        Rectangle {
            x: 3; y: 3
            width: name.implicitWidth + 36; height: 73
            color: root.c.plate
            Dot { id: name; t: root.t; x: 16; height: parent.height; text: root.microphone ? "mic" : "vol"; color: root.c.onPlate; font.pixelSize: 48 }
        }
        Cells { visible: !root.microphone; x: 136; y: 29; c: root.c; tape: true; count: 20; tall: 22; value: Audio.volume / 100; off: root.off }
        Dot { t: root.t; x: 480; width: 82; height: 79; horizontalAlignment: Text.AlignRight; text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.off ? root.c.grey : root.c.onTape; font.pixelSize: 48 }
        Dot { visible: root.microphone; t: root.t; x: 136; height: 79; text: root.off ? "nobody can hear you" : "others can hear you"; color: root.c.grey; font.pixelSize: 32 }
    }
}
