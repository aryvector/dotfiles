import QtQuick
import Quickshell.Services.Pipewire

// One line of sound: a name, how loud, the number. A click on the name or the number mutes.
Item {
    id: root
    required property var t
    required property var c
    required property var node
    property string label
    property real side: 118
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? true
    width: parent?.width ?? 0
    height: 46
    visible: !!node

    PwObjectTracker { objects: root.node ? [root.node] : [] }
    Mono { t: root.t; y: 0; width: root.side - 6; text: root.label; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: if (root.audio) root.audio.muted = !root.muted } }
    Track {
        t: root.t; c: root.c
        x: root.side
        width: parent.width - x - 56
        value: root.audio?.volume ?? 0
        dim: root.muted
        onMoved: v => { if (root.audio) { root.audio.volume = v; root.audio.muted = false } }
    }
    Mono { t: root.t; anchors.right: parent.right; text: root.muted ? "off" : Math.round(100 * (root.audio?.volume ?? 0)); color: root.muted ? root.c.muted : root.c.fg; MouseArea { anchors { fill: parent; margins: -4 } onClicked: if (root.audio) root.audio.muted = !root.muted } }
}
