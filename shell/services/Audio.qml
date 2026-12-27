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
    readonly property var programs: Pipewire.nodes.values.filter(n => n.audio && n.isStream && n.isSink && n.name !== "aryshell-sound")
    // The program that hears the microphone, "" for none. By its links: one that records what the speakers play is not meant.
    readonly property var ear: Pipewire.linkGroups.values.find(link => link.source?.audio && !link.source.isSink && !link.source.isStream && link.target?.isStream)?.target ?? null
    readonly property string listener: ear ? Notifs.clean(ear.properties["application.name"] || ear.description || ear.name, 40).toLowerCase() || "a program" : ""
    readonly property int volume: Math.round((speaker?.audio?.volume ?? 0) * 100)
    readonly property bool muted: speaker?.audio?.muted ?? false
    readonly property bool deaf: microphone?.audio?.muted ?? false

    signal changed(bool ofMicrophone)
    // The display of it: not while others see the screen or it is filmed. Over a film or a game yes, small and short.
    readonly property bool shows: !Busy.shared && !Film.on
    readonly property int stay: Busy.on ? 600 : 1000      // ms

    function step(by) {
        if (speaker?.audio) speaker.audio.volume = Math.max(0, Math.min(Math.max(1, speaker.audio.volume), Math.round(volume + by) / 100));
        if (by > 0 && muted) speaker.audio.muted = false;
    }
    // The wheel over a sound sign. Everywhere else on a bar it is for the workspaces (shell.qml).
    function wheel(event) { event.accepted = true; step(event.angleDelta.y > 0 ? 2 : -2) }
    function use(node) { if (node.isSink) Pipewire.preferredDefaultAudioSink = node; else Pipewire.preferredDefaultAudioSource = node }
    function name(node) { return Notifs.clean(node?.nickname || node?.description || node?.name || "", 60) }
    function mute() { if (speaker?.audio) speaker.audio.muted = !muted }

    // Another device, or the first values after the start, are not a change the owner made.
    onSpeakerChanged: settle.restart()
    onMicrophoneChanged: settle.restart()
    property int before: 0
    onVolumeChanged: {
        // Louder is meant to be heard, whoever turned it up: a slider or the key of the keyboard.
        if (!settle.running && volume > before && muted) speaker.audio.muted = false;
        before = volume;
        if (!settle.running) changed(false);
    }
    onMutedChanged: if (!settle.running) changed(false)
    // Not the volume of the microphone: calls turn it up and down all the time.
    onDeafChanged: if (!settle.running) changed(true)
    Timer { id: settle; interval: 1000; running: true }

    PwObjectTracker { objects: [root.speaker, root.microphone, root.ear].filter(node => node) }
}
