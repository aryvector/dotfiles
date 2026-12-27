import QtQuick
import Quickshell.Services.Pipewire

// One line of sound: name, how loud, percent. A click on the name or the number mutes.
Item {
    id: root
    required property var t
    required property var c
    required property var node
    property string label
    property real side: 64
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? true
    width: parent?.width ?? 0
    height: 40
    visible: !!node

    PwObjectTracker { objects: root.node ? [root.node] : [] }
    Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: root.side - 10; text: root.label; color: over.containsMouse || root.side < 100 ? root.c.fg : root.c.muted }
    MouseArea { id: over; width: root.side - 8; height: parent.height; hoverEnabled: true; onClicked: if (root.audio) root.audio.muted = !root.muted }
    Track {
        t: root.t; c: root.c
        x: root.side
        width: parent.width - x - 76
        anchors.verticalCenter: parent.verticalCenter
        value: root.audio?.volume ?? 0
        dim: root.muted
        onMoved: v => { if (root.audio) { root.audio.volume = v; root.audio.muted = false } }
    }
    Mono { t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.muted ? "muted" : Math.round(100 * (root.audio?.volume ?? 0)); color: root.c.muted }
    MouseArea { anchors.right: parent.right; width: 74; height: parent.height; onClicked: if (root.audio) root.audio.muted = !root.muted }
}
