import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The volume after it changed: twenty cells on the wire for a second, and the mouse goes through them.
Strip {
    id: root
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted
    room: 460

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

    Mono { t: root.t; x: 20; anchors.verticalCenter: parent.verticalCenter; text: root.microphone ? "microphone" : "vol"; color: root.c.muted; font.pixelSize: 14 }
    Seg { visible: !root.microphone; x: 76; anchors.verticalCenter: parent.verticalCenter; c: root.c; lit: Math.min(20, Math.round(Audio.volume / 5)); ink: root.off ? root.c.muted : root.c.tone }
    Dot { t: root.t; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: root.off ? "off" : root.microphone ? "on" : Audio.volume; color: root.c.fg; font.pixelSize: 32 }
}
