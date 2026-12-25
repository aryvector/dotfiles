import QtQuick
import Quickshell.Services.Mpris
import qs.services

// The song in large, what it sounds like, and who plays it.
Item {
    id: root
    required property var t
    required property var g
    readonly property var c: t.dark
    readonly property var player: Media.player

    Item {
        width: 620; height: 660
        Rectangle { x: -22; y: 22; width: parent.width; height: parent.height; antialiasing: true; color: root.c.deep }
        Cover { t: root.t; anchors.fill: parent; source: /^(file:|data:image\/)/.test(root.player?.trackArtUrl ?? "") ? root.player.trackArtUrl : "" }
    }

    Item {
        x: 668
        width: parent.width - x; height: 660
        Row {
            spacing: 12
            Repeater {
                model: Mpris.players.values
                Press { required property var modelData; lean: 0; t: root.t; text: Notifs.clean(modelData.identity, 24).toLowerCase(); on: modelData === root.player; ground: root.g; onClicked: Media.chosen = modelData.dbusName }
            }
        }
        Display {
            t: root.t; y: 84
            width: parent.width; height: 300
            wrapMode: Text.Wrap; maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            lineHeight: 0.78
            text: Notifs.clean(Media.title, 90) || "silence"
            color: root.g.fg
            // As large as two lines allow; Qt cuts before it shrinks. A letter is about half as wide as it is high.
            font.pixelSize: Math.max(60, Math.min(170, 2600 / text.length))
        }
        Mono { t: root.t; up: true; y: 410; width: parent.width - 20; elide: Text.ElideRight; font.pixelSize: 22; color: root.g.fg; text: root.player ? Notifs.clean(root.player.trackArtist, 90) || "unknown artist" : "nothing playing" }
        Mono { t: root.t; up: true; y: 446; width: parent.width - 20; elide: Text.ElideRight; font.pixelSize: 16; color: root.g.muted; text: root.player ? Notifs.clean(root.player.trackAlbum, 90) : "start something, it shows up here" }
        Controls { visible: root.player; t: root.t; y: 530; size: 120 }
    }

    Item {
        visible: root.player
        y: 724
        width: parent.width; height: 70
        Seek { lean: 0; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 330; height: 44; count: 48; empty: root.g === root.t.dark ? root.c.line : "#cfccc2"; full: root.g === root.t.dark ? root.c.acc : root.c.deep }
        Display { t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Media.time.replace(/ /g, ""); color: root.g.fg; font.pixelSize: 56 }
    }

    // what came out of the speaker in the last five seconds
    Card {
        t: root.t
        on: Media.playing
        y: 836; width: parent.width; height: 386
        text: "the last 5 seconds"
        note: Audio.muted ? "muted" : Audio.volume + "%"
        Row {
            id: bars
            readonly property real pitch: (parent.width - 64) / 64
            x: 32
            anchors { bottom: parent.bottom; bottomMargin: 30 }
            Repeater {
                model: 64
                Item {
                    required property int index
                    width: bars.pitch; height: 290
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width - 7; height: 6 + 284 * Math.sqrt(Media.wave[parent.index]); antialiasing: true; color: Media.playing ? root.c.bg : root.c.line }
                }
            }
        }
    }
}
