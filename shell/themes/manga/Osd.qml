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
    readonly property real unit: (screen?.height ?? 1440) / 1440
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted
    property int before: Audio.volume
    property string word: "ズンッ"

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            root.word = (ofMicrophone ? Audio.deaf : Audio.muted) ? "シーン" : !ofMicrophone && Audio.volume < root.before ? "スッ" : "ズンッ";
            root.before = Audio.volume;
            if (Busy.on) return;
            root.microphone = ofMicrophone;
            if (!root.visible) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            stay.restart();
        }
    }
    Timer { id: stay; interval: 1000 }

    visible: stay.running && !Busy.on
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: 44 * unit; right: 44 * unit }
    implicitWidth: 448 * unit
    implicitHeight: 240 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 560
        height: 300
        scale: root.unit * 0.8
        transformOrigin: Item.TopLeft

        Lines { anchors.fill: parent; path: Gfx.shout; box: Qt.size(600, 300); ink: root.s.black }
        Lines { anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: 10; bottomMargin: 10 } path: Gfx.shout; box: Qt.size(600, 300); ink: root.s.paper }
        Inked {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 58
            rotation: -7
            s: root.s
            size: root.word === "シーン" ? 104 : 124
            edge: 9
            ink: root.s.black
            fill: root.off ? root.s.paper : root.s.acc
            text: root.word
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 44 }
            width: line.width + 32
            height: 42
            color: root.s.black
            Row {
                id: line
                x: 16
                height: parent.height
                spacing: 12
                Mono { height: parent.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.white; font { pixelSize: 22; bold: true } text: root.microphone ? "マイク" : "音量" }
                Rectangle {
                    visible: !root.microphone
                    anchors.verticalCenter: parent.verticalCenter
                    width: 160; height: 14
                    color: "transparent"
                    border { width: 2; color: root.s.white }
                    Rectangle { x: 2; y: 2; height: 10; width: 156 * Math.min(1, Audio.volume / 100); color: root.off ? root.s.muted : root.s.acc }
                }
                Mono { height: parent.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.white; font { pixelSize: 22; bold: true } text: root.off ? "off" : root.microphone ? "on" : Audio.volume + "%" }
            }
        }
    }
}
