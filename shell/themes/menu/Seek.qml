import qs.services

// Where the song is. A click or a drag goes there, once the button is up.
Track {
    id: root
    readonly property var player: Media.player
    value: player?.lengthSupported && player.length > 0 ? player.position / player.length : 0
    fixed: !player?.canSeek || !player?.lengthSupported
    onMoved: v => player.position = v * player.length
}
