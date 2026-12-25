import QtQuick
import Quickshell.Services.Pipewire
import qs.services

// One line of sound: name, segments, percent. A click on the name or the number mutes.
Item {
    id: root
    required property var t
    required property var node
    property string label
    property real side: 56
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? true
    width: parent?.width ?? 0
    height: 34
    visible: !!node

    PwObjectTracker { objects: root.node ? [root.node] : [] }
    Mono {
        t: root.t
        anchors.verticalCenter: parent.verticalCenter
        width: root.side - 10
        elide: Text.ElideRight
        text: root.label
        color: over.containsMouse ? root.t.dark.fg : root.t.dark.muted
        MouseArea { id: over; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: if (root.audio) root.audio.muted = !root.muted }
    }
    Track {
        t: root.t
        anchors { left: parent.left; leftMargin: root.side; right: parent.right; rightMargin: 104; verticalCenter: parent.verticalCenter }
        count: Math.round(width / 22)
        value: root.audio?.volume ?? 0
        dim: root.muted
        onMoved: v => { if (root.audio) { root.audio.volume = v; root.audio.muted = false } }
    }
    Mono {
        t: root.t
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: root.muted ? "muted" : Math.round(100 * (root.audio?.volume ?? 0)) + "%"
        color: root.muted ? root.t.dark.muted : root.t.dark.fg
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: if (root.audio) root.audio.muted = !root.muted }
    }
}
