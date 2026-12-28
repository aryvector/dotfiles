import QtQuick
import qs.services

// The song, on the picture: its name as in the opening titles, and a fuse that burns down with it.
Column {
    id: root
    required property var t
    required property var c
    required property color ink
    property color rest: c.ink            // the part of the fuse that is still to come
    readonly property var player: Media.player
    readonly property bool long: (player?.lengthSupported ?? false) && player.length > 0
    signal opened
    function clock(s) { return `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}` }
    width: 600
    // Players do not tell where they are.
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.visible && Media.playing && !Busy.on; onTriggered: root.player?.positionChanged() }

    Say { t: root.t; size: 24; height: 38; text: Media.playing ? "now playing" : "paused"; color: root.ink; font.letterSpacing: 1; MouseArea { anchors { fill: parent; margins: -6 } onClicked: root.opened() } }
    Big {
        id: name
        t: root.t
        readonly property bool much: Media.title.length > 36
        size: much ? 44 : 60
        width: root.width
        wrapMode: Text.Wrap; maximumLineCount: much ? 3 : 2
        lineHeightMode: Text.FixedHeight; lineHeight: much ? 52 : 70
        text: Media.title; color: root.ink
        MouseArea { anchors.fill: parent; onClicked: Media.toggle() }
    }
    Say { visible: text; t: root.t; size: 32; width: root.width; height: 44; text: Media.artist; color: root.ink }
    Item {
        visible: root.long
        width: root.width; height: 66
        Seek { id: seek; c: root.c; y: 48; width: root.width; ground: root.rest; ink: root.c.eye }
        Flame { c: root.c; high: false; value: 1; width: 56; height: 72; x: root.width * Math.max(0, Math.min(1, seek.value)) - width / 2; y: 60 - height }
    }
    Item {
        width: root.width; height: 56
        Say { visible: root.long; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.clock(seek.value * (root.player?.length ?? 0)); color: root.ink }
        Say { visible: root.long; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.clock(root.player?.length ?? 0); color: root.ink }
        Row {
            x: root.long ? (root.width - width) / 2 : -10
            Repeater {
                model: [["prev", Media.canPrevious, () => Media.previous()], [Media.playing ? "pause" : "play", true, () => Media.toggle()], ["next", Media.canNext, () => Media.next()]]
                MouseArea {
                    id: key
                    required property var modelData
                    width: 56; height: 56
                    enabled: modelData[1]
                    opacity: enabled ? 1 : 0.45
                    hoverEnabled: true
                    onClicked: modelData[2]()
                    Sign { anchors.centerIn: parent; name: key.modelData[0]; size: key.containsMouse ? 38 : 32; thick: 2.8; ink: root.ink }
                }
            }
        }
    }
}
