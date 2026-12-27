import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: the bar code fills up on a small label, for a second. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.55 : 1)      // small over a film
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
    margins.bottom: 0
    implicitWidth: 528 * size         // 24 of them round the label, below and beside it
    implicitHeight: 144 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 528; height: 144
        scale: root.size
        transformOrigin: Item.TopLeft
        RectangularShadow { x: 24; y: 16; width: 480; height: 104; offset.y: 6; blur: 16; color: "#7714183a" }
        Rectangle {
            x: 24; y: 16; width: 480; height: 104
            color: root.c.paper
            Code {
                visible: !root.microphone
                x: 24; y: 22; width: 283; height: 60
                path: [...Array(26).keys()].map(i => `M${11 * i} ${[0, 6, 0, 10][i % 4]}h${[7, 4, 8, 5][i % 4]}v${[60, 48, 60, 40][i % 4]}h${-[7, 4, 8, 5][i % 4]}z`).join("")
                part: root.off ? 0 : Audio.volume / 100
                ink: root.c.orange; rest: root.c.lost
            }
            Sign { visible: root.microphone; x: 24; y: 27; size: 50; name: "mic"; color: root.c.ink }
            Txt { visible: root.microphone; t: root.t; x: 90; height: 104; verticalAlignment: Text.AlignVCenter; text: "microphone"; color: root.c.ink; font.pixelSize: 28 }
            Big { t: root.t; anchors { right: parent.right; rightMargin: 22 } width: 148; height: 104; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.c.ink; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 30; font.pixelSize: 56 }
        }
    }
}
