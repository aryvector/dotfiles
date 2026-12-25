import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed, bottom right: what is under power is as loud as the signal behind the socket is strong. Muted
// means the plug is out. The microphone shows a voice in place of the signal. Small over a film.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.62 : 1)
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted
    readonly property int lit: off ? 0 : microphone ? 20 : Math.min(20, Math.ceil(Audio.volume / 5))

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
    implicitWidth: 484 * size
    implicitHeight: 124 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Rectangle {
        width: 484; height: 124
        scale: root.size
        transformOrigin: Item.TopLeft
        color: root.c.bg
        border { width: 2; color: root.off ? root.c.muted : root.c.tone }

        // ---- the cable with its plug, and the socket
        Item {
            id: plug
            readonly property color ink: root.off ? root.c.muted : root.c.tone
            x: root.off ? 34 : 54; y: 42
            width: 30; height: 40
            Rectangle { x: 2 - plug.x; y: 19; width: plug.x - 2; height: 2; color: plug.ink }
            Rectangle { x: -10; y: 14; width: 10; height: 12; color: plug.ink }
            Rectangle { width: 24; height: 40; color: plug.ink; Repeater { model: 3; Rectangle { required property int index; x: 6 + 5 * index; y: 10; width: 2; height: 20; color: root.c.bg } } }
            Rectangle { x: 24; y: 8; width: 14; height: 4; color: root.c.fg }
            Rectangle { x: 24; y: 28; width: 14; height: 4; color: root.c.fg }
        }
        Rectangle {
            x: 78; y: 30
            width: 24; height: 64
            color: root.c.bg
            border { width: 2; color: plug.ink }
            Rectangle { x: 2; y: 18; width: 10; height: 8; color: root.off ? root.c.empty : root.c.tone }
            Rectangle { x: 2; y: 38; width: 10; height: 8; color: root.off ? root.c.empty : root.c.tone }
        }
        Rectangle { x: 102; y: 93; width: 246; height: 2; color: plug.ink }

        // ---- the signal
        Repeater {
            model: 20
            Rectangle {
                required property int index
                x: 122 + 11 * index
                width: 8; height: root.microphone ? root.off ? 4 : [8, 14, 26, 18, 38, 22, 46, 30, 16, 34, 48, 26, 42, 20, 32, 12, 24, 16, 10, 6][index] : 8 + 3 * index
                y: 88 - height
                color: index < root.lit ? root.c.tone : root.c.empty
            }
        }
        Mono { t: root.t; x: 120; y: 13; text: root.microphone ? "// microphone" : "// vol"; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
        Dot { t: root.t; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.off ? root.c.muted : root.c.fg; font.pixelSize: 64 }
    }
}
