import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// What the last command did: "do not disturb: on", on a paper plate in the bar for two seconds. The mouse goes through it.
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

    Rectangle { width: 8; height: 48; color: root.red }
    Mono { id: name; t: root.t; x: 26; width: Math.min(implicitWidth, 420); anchors.verticalCenter: parent.verticalCenter; text: root.word?.name ?? ""; color: root.c.fg; font.bold: true }
    Serif { t: root.t; anchors { left: name.right; leftMargin: 16; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: root.word?.says ?? ""; color: root.c.fg }
}
