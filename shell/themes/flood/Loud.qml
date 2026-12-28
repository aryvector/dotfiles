import QtQuick
import Quickshell.Services.Pipewire

// One line of sound: a name, how loud, the number. A click on the name or the number mutes.
Item {
    id: root
    required property var t
    required property var c
    required property var node
    property string label
    property real side: 76
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? true
    width: parent?.width ?? 0
    height: 52
    visible: !!node

    PwObjectTracker { objects: root.node ? [root.node] : [] }
    Say { t: root.t; y: 16; width: root.side; text: root.label; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: if (root.audio) root.audio.muted = !root.muted } }
    Track {
        t: root.t; c: root.c
        x: root.side; y: -4
        width: parent.width - x - 68
        value: root.audio?.volume ?? 0
        dim: root.muted
        onMoved: v => { if (root.audio) { root.audio.volume = v; root.audio.muted = false } }
    }
    Big { t: root.t; size: 25; anchors.right: parent.right; y: 17; text: root.muted ? "off" : Math.round(100 * (root.audio?.volume ?? 0)); color: root.muted ? root.c.muted : root.c.fg; MouseArea { anchors { fill: parent; margins: -4 } onClicked: if (root.audio) root.audio.muted = !root.muted } }
}
