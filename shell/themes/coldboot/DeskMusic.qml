import QtQuick
import qs.services

// The song: its cover, how far it is, the keys, and how loud it was in the last two seconds.
Win {
    id: root
    title: "Music"
    width: 596; height: 276
    BarRun { id: run; height: 0; color: "transparent" }
    Field {
        c: root.c
        x: 6; y: 8; width: 92; height: 92
        Art { anchors.centerIn: parent; name: "folder-note"; visible: cover.status !== Image.Ready }
        Image { id: cover; anchors.fill: parent; source: Media.cover; sourceSize: Qt.size(42, 42); smooth: false; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    }
    Mono { t: root.t; bold: true; x: 114; y: 8; width: root.width - 146; text: Media.player ? Media.title : "nothing plays"; color: root.c.fg }
    Mono { t: root.t; x: 114; y: 44; width: root.width - 146; text: Media.player ? Media.artist : "start any player"; color: root.c.muted }
    Level { c: root.c; x: 114; y: 82; width: root.width - 146; height: 18; value: run.part; high: false }
    Row {
        x: 8; y: 124
        spacing: 8
        Repeater {
            model: [["s-prev", Media.canPrevious, () => Media.previous()], [Media.playing ? "s-pause" : "s-play", !!Media.player, () => Media.toggle()], ["s-next", Media.canNext, () => Media.next()]]
            Press { required property var modelData; t: root.t; c: root.c; width: 62; height: 76; art: modelData[0]; usable: modelData[1]; onClicked: modelData[2]() }
        }
    }
    Field {
        id: field
        c: root.c
        x: 226; y: 108; width: root.width - 252; height: 96
        Row {
            anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter }
            spacing: 2
            Repeater {
                model: 22
                Image {
                    required property int index
                    anchors.bottom: parent.bottom
                    source: Qt.resolvedUrl("art/column.png")
                    height: 8 * Math.max(Media.playing ? 1 : 0, Math.round(Math.min(1, 1.2 * (Media.peaks[index + 2] ?? 0)) * 10)); width: 12
                    fillMode: Image.Pad
                    verticalAlignment: Image.AlignBottom
                    smooth: false
                }
            }
        }
    }
}
