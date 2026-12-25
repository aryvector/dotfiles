import QtQuick
import Quickshell.Services.Pipewire
import qs.services

// One line of sound: name, cells, percent. A click on the name or the number mutes.
Item {
    id: root
    required property var t
    required property var node
    property string label
    property real side: 80
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? true
    width: parent?.width ?? 0
    height: 40
    visible: !!node

    PwObjectTracker { objects: root.node ? [root.node] : [] }
    component Word: Dot {
        t: root.t
        height: root.height
        cast: root.t.dark.cast
        Rectangle { visible: over.containsMouse; y: parent.height - 5; width: parent.contentWidth; height: 3; color: parent.color }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: if (root.audio) root.audio.muted = !root.muted }
    }
    Word { width: root.side - 10; text: root.label; color: root.t.dark.muted }
    Fader {
        t: root.t
        x: root.side; width: parent.width - x - 90
        anchors.verticalCenter: parent.verticalCenter
        value: root.audio?.volume ?? 0
        dim: root.muted
        onMoved: v => { if (root.audio) { root.audio.volume = v; root.audio.muted = false } }
    }
    Word { anchors.right: parent.right; text: root.muted ? "muted" : Math.round(100 * (root.audio?.volume ?? 0)) + "%"; color: root.muted ? root.t.dark.muted : root.t.dark.fg }
}
