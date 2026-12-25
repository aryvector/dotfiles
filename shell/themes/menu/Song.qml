import QtQuick
import qs.services

// Cover, title and the buttons of the player.
Card {
    id: root
    // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
    readonly property url cover: /^(file:|data:image\/)/.test(Media.player?.trackArtUrl ?? "") ? Media.player.trackArtUrl : ""
    text: Media.player ? Notifs.clean(Media.player.identity, 30).toLowerCase() : "listen"
    note: Media.time

    Item {
        x: 32; y: 66
        width: 270; height: root.height - 96
        clip: true
        Cover { t: root.t; anchors.fill: parent; source: root.cover }
    }
    Display { t: root.t; x: 336; y: 74; width: root.width - 366; height: 84; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 36; elide: text.length > 40 ? Text.ElideRight : Text.ElideNone; textFormat: Text.PlainText; text: Notifs.clean(Media.title, 80) || "silence"; color: root.ink; font.pixelSize: 84 }
    Mono { t: root.t; up: true; x: 336; y: 170; width: root.width - 380; elide: Text.ElideRight; text: Media.player ? Notifs.clean([Media.player.trackArtist, Media.player.trackAlbum].filter(s => s).join(" · "), 120) : "nothing playing"; color: root.faint; font.pixelSize: 16 }
    Seek { lean: 0; visible: Media.player; t: root.t; x: 336; y: 212; width: root.width - 366; height: 26; count: 30 }
    Controls { visible: Media.player; t: root.t; x: 336; y: root.height - 104; size: 70 }
}
