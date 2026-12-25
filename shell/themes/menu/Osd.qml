import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// The volume after it changed: in the lower right corner, for a second, and the mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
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
    margins { bottom: 8 * unit; right: 15 * unit }
    implicitWidth: 415 * unit
    implicitHeight: 104 * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 415
        height: 104
        scale: root.unit
        transformOrigin: Item.TopLeft

        Plate {
            x: 30; y: 4
            width: 376; height: 84
            t: root.s
            Display {
                x: 26
                anchors.verticalCenter: parent.verticalCenter
                t: root.s
                text: root.microphone ? "mic" : "vol"
                color: root.c.muted
                font.pixelSize: 30
            }
            Display {
                x: 84
                anchors.verticalCenter: parent.verticalCenter
                width: 108
                horizontalAlignment: Text.AlignRight
                t: root.s
                text: root.off ? "off" : root.microphone ? "on" : Audio.volume
                color: root.off ? root.c.muted : root.c.fg
                font.pixelSize: 62
            }
            Track { visible: !root.microphone; lean: 0; t: root.s; x: 212; width: 142; anchors.verticalCenter: parent.verticalCenter; height: 26; count: 10; fixed: true; dim: root.off; value: Audio.volume / 100 }
        }
    }
}
