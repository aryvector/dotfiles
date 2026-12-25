import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// What the last command did: "do not disturb: on", at the end of the wire for two seconds. The mouse goes through it.
Strip {
    id: root
    readonly property var word: Command.word
    onWordChanged: {
        if (!word) return;
        if (!visible) here();
        stay.restart();
    }
    Timer { id: stay; interval: 2000 }
    visible: stay.running
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Dot { id: arrow; t: root.t; x: 20; anchors.verticalCenter: parent.verticalCenter; text: ">"; color: root.c.acc; font.pixelSize: 32 }
    Mono { id: name; t: root.t; anchors { left: arrow.right; leftMargin: 12; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 300); text: root.word?.name ?? ""; color: root.c.fg }
    Mono { t: root.t; anchors { left: name.right; leftMargin: 16; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: root.word?.says ?? ""; color: root.c.acc }
}
