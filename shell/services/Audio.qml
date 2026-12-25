pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// The speaker and the microphone in use.
Singleton {
    id: root
    readonly property var speaker: Pipewire.defaultAudioSink
    readonly property var microphone: Pipewire.defaultAudioSource
    // What can be chosen, and the programs that play. The names of the devices come from their makers.
    readonly property var speakers: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var microphones: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    readonly property var programs: Pipewire.nodes.values.filter(n => n.audio && n.isStream && n.isSink)
    readonly property int volume: Math.round((speaker?.audio?.volume ?? 0) * 100)
    readonly property bool muted: speaker?.audio?.muted ?? false
    readonly property bool deaf: microphone?.audio?.muted ?? false

    signal changed(bool ofMicrophone)

    function step(by) {
        if (speaker?.audio) speaker.audio.volume = Math.max(0, Math.min(Math.max(1, speaker.audio.volume), Math.round(volume + by) / 100));
    }
    function use(node) { if (node.isSink) Pipewire.preferredDefaultAudioSink = node; else Pipewire.preferredDefaultAudioSource = node }
    function name(node) { return Notifs.clean(node?.nickname || node?.description || node?.name || "", 60) }
    function mute() { if (speaker?.audio) speaker.audio.muted = !muted }

    // Another device, or the first values after the start, are not a change the owner made.
    onSpeakerChanged: settle.restart()
    onMicrophoneChanged: settle.restart()
    onVolumeChanged: if (!settle.running) changed(false)
    onMutedChanged: if (!settle.running) changed(false)
    // Not the volume of the microphone: calls turn it up and down all the time.
    onDeafChanged: if (!settle.running) changed(true)
    Timer { id: settle; interval: 1000; running: true }

    PwObjectTracker { objects: [root.speaker, root.microphone].filter(node => node) }
}
