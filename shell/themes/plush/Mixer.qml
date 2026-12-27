import QtQuick
import Quickshell.Services.Pipewire

// How loud one device or one program is.
Level {
    id: root
    required property var node
    readonly property var audio: node?.audio ?? null
    visible: !!node
    mutes: true
    muted: audio?.muted ?? true
    value: audio?.volume ?? 0
    onMoved: v => { if (audio) { audio.volume = v; audio.muted = false } }
    onMute: if (audio) audio.muted = !audio.muted
    PwObjectTracker { objects: root.node ? [root.node] : [] }
}
