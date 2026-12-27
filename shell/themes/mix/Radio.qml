import QtQuick
import qs.services

// The song comes from the radio by the bed: the needle runs over the dial as the song goes on, and the first knob is the volume.
Item {
    id: root
    required property var t
    required property var c
    readonly property var player: Media.player
    readonly property bool long: Media.here && (player?.lengthSupported ?? false) && player.length > 0
    function clock(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
    signal opened
    width: 632; height: 332
    Art { name: "song" }
    BarRun { id: run; height: 0; color: "transparent" }
    Item {       // the glass of the dial
        x: 36; y: 56
        width: 552; height: 80
        Rectangle { x: 2 * Math.round((32 + run.part * 488) / 2); y: 2; width: 4; height: 24; color: root.c.shade }
        Sign { x: 2 * Math.round((32 + run.part * 488) / 2) - 4; y: 64; name: "up"; ink: root.c.shade; size: 2; height: 14 }
        Mono { t: root.t; x: 12; y: 48; visible: root.long; text: root.long ? root.clock(run.part * root.player.length) : ""; color: root.c.ink }
        Mono { t: root.t; x: 540 - width; y: 48; visible: root.long; text: root.long ? root.clock(root.player.length) : ""; color: root.c.litSoft }
        MouseArea { anchors.fill: parent; enabled: root.long && (root.player?.canSeek ?? false); onClicked: event => root.player.position = Math.max(0, Math.min(1, (event.x - 32) / 488)) * root.player.length }
    }
    Mono { t: root.t; x: 188; y: 156; width: 400; text: Media.here || Media.player ? Media.title || "nothing on the air" : "nothing on the air"; color: root.c.fg }
    Mono { t: root.t; x: 188; y: 188; width: 400; text: Media.player ? Media.artist : "start any player"; color: root.c.muted }
    MouseArea { x: 20; y: 150; width: 570; height: 62; onClicked: root.opened(); onWheel: event => Audio.wheel(event) }
    Round { x: 198; y: 236; visible: Media.canPrevious; what: "prev"; c: root.c; onClicked: Media.previous() }
    Round { x: 258; y: 236; visible: !!Media.player; what: Media.playing ? "pause" : "play"; c: root.c; onClicked: Media.toggle() }
    Round { x: 318; y: 236; visible: Media.canNext; what: "ahead"; c: root.c; onClicked: Media.next() }
    Repeater {
        model: [Audio.muted ? 0 : Math.min(1, Audio.volume / 100), run.part]
        Item {
            required property real modelData
            required property int index
            x: 492 + 72 * index; y: 266
            rotation: -135 + 270 * modelData
            Rectangle { x: -2; y: -20; width: 4; height: 14; color: root.c.fg }
        }
    }
    MouseArea { x: 460; y: 234; width: 140; height: 64; onClicked: Audio.mute(); onWheel: event => Audio.wheel(event) }
}
