import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "gfx.js" as Gfx
import "skin.js" as Skin

// The volume after it changed, as a sound effect: a thud for louder, a swish for quieter, silence for muted. In the lower
// right corner, for a second, and the mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: (screen?.height ?? 1440) / 1440 * (Busy.on ? 0.7 : 1)       // small over a film
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted
    property int before: Audio.volume
    property string word: "ズンッ"

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            root.word = (ofMicrophone ? Audio.deaf : Audio.muted) ? "シーン" : !ofMicrophone && Audio.volume < root.before ? "スッ" : "ズンッ";
            root.before = Audio.volume;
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
    implicitWidth: 448 * unit
    implicitHeight: 240 * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 560
        height: 300
        scale: root.unit * 0.8
        transformOrigin: Item.TopLeft

        Lines { anchors.fill: parent; path: Gfx.shout; box: Qt.size(600, 300); ink: root.s.fg }
        Lines { anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: 10; bottomMargin: 10 } path: Gfx.shout; box: Qt.size(600, 300); ink: root.s.bg }
        Inked {
            x: 92
            y: 70
            rotation: -12
            s: root.s
            size: 62
            edge: 7
            ink: root.s.black
            fill: root.off ? root.s.paper : root.s.acc
            text: root.word
        }
        Dela {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: 34
            y: 84
            s: root.s
            color: root.off ? root.s.muted : root.s.fg
            font.pixelSize: root.off || root.microphone ? 84 : 112
            text: root.off ? "off" : root.microphone ? "on" : Audio.volume
        }
        Mono { visible: root.microphone; anchors.horizontalCenter: parent.horizontalCenter; y: 218; s: root.s; font { pixelSize: 22; bold: true } text: "microphone" }
        Rectangle {
            visible: !root.microphone
            anchors.horizontalCenter: parent.horizontalCenter
            y: 212
            width: 250; height: 20
            color: root.s.bg
            border { width: 3; color: root.s.fg }
            Rectangle { x: 3; y: 3; height: 14; width: 244 * Math.min(1, Audio.volume / 100); color: root.off ? root.s.muted : root.s.acc }
        }
    }
}
