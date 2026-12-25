import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: one panel of the page, bottom right. The sound is written into it as a manga writes it, from
// シーン, which is silence, to ドドド, and the red tape runs through its foot, played as far as it is loud. Small over a film.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.62 : 1)
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted
    readonly property real loud: off ? 0 : microphone ? 1 : Math.min(1, Audio.volume / 100)
    readonly property string sound: loud === 0 ? "シーン" : microphone ? "ハイ" : loud < 0.25 ? "ヒソ" : loud < 0.5 ? "ザワ" : loud < 0.75 ? "ドン" : "ドドド"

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
    margins { bottom: (Busy.on ? 24 : 88) * unit; right: 24 * unit }
    implicitWidth: 430 * size
    implicitHeight: 150 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 430; height: 150
        scale: root.size
        transformOrigin: Item.TopLeft

        Comb { width: 34; height: parent.height; toLeft: true; ink: root.c.acc }
        Rectangle { x: 30; width: 400; height: 150; color: root.c.bg; border { width: 4; color: root.c.fg } }

        // ---- the sound, and what the other field of the tape kept of it
        Item {
            id: word
            x: 52; y: 10
            width: 220; height: 88
            component Written: Kana { width: word.width; height: word.height; verticalAlignment: Text.AlignVCenter; text: root.sound; font.pixelSize: root.sound.length > 2 ? 62 : 52 + 28 * root.loud }
            Written { visible: root.loud > 0; x: 7; color: root.c.acc }
            Written { color: root.loud > 0 ? root.c.fg : root.c.muted }
        }
        Mono { t: root.t; anchors { right: parent.right; rightMargin: 22 } y: 14; text: root.microphone ? "microphone" : "vol"; color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
        Figure { t: root.t; anchors { right: parent.right; rightMargin: 20 } y: 32; text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.off ? root.c.muted : root.c.fg }

        // ---- the tape, from edge to edge of the panel
        Item {
            x: 34; y: 106
            width: 392; height: 32
            Rectangle { y: 14; width: parent.width; height: 4; color: root.c.back }
            Rectangle { y: 11; width: parent.width * root.loud; height: 10; color: root.c.acc }
            Rectangle { x: Math.max(0, parent.width * root.loud - 7); width: 7; height: 32; color: root.off ? root.c.muted : root.c.fg }
        }
    }
}
