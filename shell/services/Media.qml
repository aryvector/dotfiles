pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// The song that plays, or else the one that is paused, and how loud the last two seconds were.
Singleton {
    id: root
    property string chosen: ""      // the player picked on the dashboard, by its name on the bus
    readonly property var player: Mpris.players.values.find(p => p.dbusName === chosen) ?? Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values.find(p => p.trackTitle) ?? null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: (player?.trackTitle || player?.identity || "").replace(/\s+/g, " ")
    readonly property string time: {
        if (!player?.positionSupported) return "";
        const clock = s => String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(Math.floor(s % 60)).padStart(2, "0");
        return clock(player.position) + (player.lengthSupported ? " / " + clock(player.length) : "");
    }
    property var peaks: Array(24).fill(0)   // 0 to 1, oldest first

    property var wave: Array(64).fill(0)    // the same, longer, for the dashboard

    // Players do not say that time passes.
    Timer { interval: 1000; repeat: true; running: beat.running; onTriggered: root.player.positionChanged() }
    Timer {
        id: beat
        interval: 80
        repeat: true
        running: root.playing && (Windows.bare.length > 0 || Busy.looking)
        onTriggered: {
            // Quickshell divides the peak by the volume of the speaker, so a low volume would look loud.
            const now = Math.min(1, loud.peak * (Audio.speaker?.audio?.volume ?? 1)) || 0;
            root.peaks = [...root.peaks.slice(1), now];
            if (Busy.looking) root.wave = [...root.wave.slice(1), now];
        }
    }
    PwNodePeakMonitor { id: loud; node: Pipewire.defaultAudioSink; enabled: beat.running }
}
