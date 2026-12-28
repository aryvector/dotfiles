import QtQuick
import Quickshell.Services.Pipewire

// One line of sound: name, how loud, percent. A click on the name or the number mutes.
Item {
    id: root
    required property var t
    required property var c
    required property var node
    property string label
    property real side: 120
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? true
    width: parent?.width ?? 0
    height: 48
    visible: !!node

    PwObjectTracker { objects: root.node ? [root.node] : [] }
    Rectangle { visible: over.containsMouse; width: root.side - 8; height: parent.height; color: root.c.ghost }
    Mono { t: root.t; x: 4; anchors.verticalCenter: parent.verticalCenter; width: root.side - 14; text: root.label; color: root.c.fg }
    MouseArea { id: over; width: root.side - 8; height: parent.height; hoverEnabled: true; onClicked: if (root.audio) root.audio.muted = !root.muted }
    Track {
        t: root.t; c: root.c
        x: root.side
        width: parent.width - x - 92
        anchors.verticalCenter: parent.verticalCenter
        value: root.audio?.volume ?? 0
        dim: root.muted
        onMoved: v => { if (root.audio) { root.audio.volume = v; root.audio.muted = false } }
    }
    Mono { t: root.t; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } text: root.muted ? "muted" : Math.round(100 * (root.audio?.volume ?? 0)); color: root.muted ? root.c.hot : root.c.fg }
    MouseArea { anchors.right: parent.right; width: 88; height: parent.height; onClicked: if (root.audio) root.audio.muted = !root.muted }
}
