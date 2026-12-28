import QtQuick
import qs.core
import qs.services

// The song, in a plate that was cut out of the ground: its name over the edge, the words that are sung (or who plays) in it.
Item {
    id: root
    required property var t
    required property var c
    readonly property var player: Media.player
    readonly property bool long: (player?.lengthSupported ?? false) && player.length > 0
    signal opened
    function clock(s) { return `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}` }
    width: 900; height: 118
    // Players do not tell where they are.
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.visible && Media.playing && !Busy.on; onTriggered: root.player?.positionChanged() }
    Slab { x: 8; y: 52; width: 880; height: 66; fill: root.c.red }
    Slab { y: 44; width: 880; height: 66; fill: root.c.bg }
    Big { t: root.t; x: 44; width: 790; size: 52; text: Media.title; color: root.c.hot; style: Text.Outline; styleColor: Look.light ? "#fdf6e6" : "#a0000000" }
    MouseArea { width: 880; height: 110; onClicked: root.opened() }
    Say { id: words; t: root.t; x: 44; y: 58; width: keys.x - 60; size: 29; text: Lyrics.here && Lyrics.line || Media.artist; color: root.c.fg }
    Row {
        id: keys
        x: 850 - width; y: 50
        Repeater {
            model: [["prev", Media.canPrevious, () => Media.previous()], [Media.playing ? "pause" : "play", true, () => Media.toggle()], ["next", Media.canNext, () => Media.next()]]
            MouseArea {
                id: key
                required property var modelData
                width: 46; height: 54
                enabled: modelData[1]
                opacity: enabled ? 1 : 0.45
                hoverEnabled: true
                onClicked: modelData[2]()
                Sign { anchors.centerIn: parent; name: key.modelData[0]; size: 22; ink: key.containsMouse ? root.c.acc : root.c.fg }
            }
        }
        Say { visible: root.long; t: root.t; size: 24; leftPadding: 14; anchors.verticalCenter: parent.verticalCenter; text: root.clock(root.player?.position ?? 0) + " / " + root.clock(root.player?.length ?? 0); color: root.c.muted }
    }
    Slash { visible: root.long && width > 6; x1: 2; y1: 110; x2: 2 + 852 * Math.max(0, Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1))); y2: y1; thick: 5 }
}
