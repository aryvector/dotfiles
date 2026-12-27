import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin
import "sword.js" as Sword

// The volume after it changed: the sword has left its scabbard as far as it is loud, and has gone through the number.
// Above 100 both burn; muted it is tied shut. In the lower right corner, for a second, and the mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: (screen?.height ?? 1440) / 1440 * (Busy.on ? 0.7 : 1)       // small over a film
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted
    readonly property int volume: microphone ? Math.round(100 * (Audio.microphone?.audio?.volume ?? 0)) : Audio.volume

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
    margins.bottom: 18 * unit
    implicitWidth: 620 * unit
    implicitHeight: 256 * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 620; height: 256
        scale: root.unit
        transformOrigin: Item.TopLeft
        Draw {
            anchors.fill: parent
            on: [root.s, root.volume, root.off, root.visible]
            draw: c => {
                if (!root.visible) return;
                const s = root.s, v = root.volume, A = Sword.arc(168, 76, 4.5, 1900);
                Kit.start(7);
                Kit.claw(c, 660, 236, 30, 92, 44, -16); Kit.claw(c, 650, 60, 226, 18, 26, 10, [Kit.C.red4, Kit.C.red3, Kit.C.red2]);
                Kit.slab(c, [[26, 160], [650, 160], [650, 250], [2, 250], [8, 216]], { fill: s.plate, hi: [[30, 163], [640, 163]], hic: Kit.C.red, line: s.hair, tone: () => Kit.poly(c, [[240, 150], [660, 150], [660, 260], [204, 260]], s.plate2) });
                if (v > 100 && !root.off) Sword.fire(c, A, 400, v, .68);
                Sword.number(c, A, v, 598, 41, 172, root.off, s.light);
                Sword.sword(c, A, 400, v, root.off);
            }
        }
        Sign { x: 38; y: 183; width: 26; height: 26; name: root.microphone ? "mic" : root.off ? "mute" : "vol"; ink: root.off ? root.s.muted : root.s.fg }
        Mono { s: root.s; x: 73; base: 203; width: 130; font { pixelSize: 17; bold: true } text: root.microphone ? "microphone" : "speakers" }
        Mono {
            s: root.s; x: 38; base: 229
            readonly property bool loud: root.volume > 100
            color: root.off ? root.s.alarm : loud ? root.s.gold : root.s.sub
            font.bold: root.off || loud
            text: root.off ? "muted, tied shut" : loud ? "above full" : `volume, ${root.volume} %`
        }
    }
}
