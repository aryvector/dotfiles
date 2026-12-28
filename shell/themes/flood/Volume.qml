import QtQuick
import Quickshell.Services.Pipewire
import qs.services

// How loud: the speaker, the microphone and each program that plays, and where the sound goes. A click on a name mutes it.
Column {
    id: root
    required property var t
    required property var c
    spacing: 4
    component Noise: Item {
        id: loud
        required property var node
        property string label
        readonly property var audio: node?.audio ?? null
        readonly property bool muted: audio?.muted ?? true
        visible: !!node
        width: root.width; height: 60
        PwObjectTracker { objects: loud.node ? [loud.node] : [] }
        Sheet { visible: over.containsMouse; x: -10; y: 4; width: 160; height: 52; fill: root.c.ghost; seed: 4 }
        Say { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: 140; text: loud.label; color: root.c.fg }
        MouseArea { id: over; width: 150; height: parent.height; hoverEnabled: true; onClicked: if (loud.audio) loud.audio.muted = !loud.muted }
        Track { t: root.t; c: root.c; x: 142; width: parent.width - x - 84; value: loud.audio?.volume ?? 0; dim: loud.muted; onMoved: v => { if (loud.audio) { loud.audio.volume = v; loud.audio.muted = false } } }
        Big { visible: !loud.muted; t: root.t; size: 28; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(100 * (loud.audio?.volume ?? 0)); color: root.c.fg }
        Say { visible: loud.muted; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "muted"; color: root.c.hot }
    }
    component Ends: Column {
        id: ends
        property var all: []
        property var used: null
        property string what
        width: root.width
        visible: all.length > 1
        Repeater { model: ends.all; Pick { required property var modelData; t: root.t; c: root.c; on: modelData === ends.used; text: Audio.name(modelData); onClicked: { Audio.use(modelData); Switches.say(ends.what + ": " + text) } } }
    }
    Noise { node: Audio.speaker; label: "sound" }
    Noise { node: Audio.microphone; label: "microphone" }
    Repeater { model: Audio.programs.slice(0, 5); Noise { required property var modelData; node: modelData; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 40).toLowerCase() } }
    Head { visible: Audio.speakers.length > 1; t: root.t; c: root.c; text: "plays on" }
    Ends { all: Audio.speakers; used: Audio.speaker; what: "sound" }
    Head { visible: Audio.microphones.length > 1; t: root.t; c: root.c; text: "listens with" }
    Ends { all: Audio.microphones; used: Audio.microphone; what: "microphone" }
}
