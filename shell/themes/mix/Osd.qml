import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The volume after it changed: a paper plate in the bar for a second, and the mouse goes through it.
Strip {
    id: root
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (Busy.on) return;
            root.microphone = ofMicrophone;
            if (!root.visible) root.here();
            stay.restart();
        }
    }
    Timer { id: stay; interval: 1000 }
    visible: stay.running && !Busy.on
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Mono { id: name; t: root.t; x: 18; anchors.verticalCenter: parent.verticalCenter; text: root.microphone ? "microphone" : "vol"; color: root.c.fg; font.bold: true }
    // The track of a song, with the volume as the part that has played.
    Item {
        visible: !root.microphone
        anchors { left: name.right; leftMargin: 20; right: number.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
        height: 28
        Rectangle { y: 13; width: parent.width; height: 2; color: root.c.fg }
        Rectangle { y: 10; width: parent.width * Math.min(1, Audio.volume / 100); height: 8; color: root.off ? root.c.muted : root.c.fg }
        Rectangle { x: parent.width * Math.min(1, Audio.volume / 100) - 3; width: 6; height: 28; color: root.off ? root.c.muted : root.red }
    }
    Mono { id: number; t: root.t; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } width: 44; horizontalAlignment: Text.AlignRight; text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.c.fg; font { pixelSize: 22; bold: true } }
}
