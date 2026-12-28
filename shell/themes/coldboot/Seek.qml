import QtQuick
import qs.services

// Where the song is, in blocks. A click or a drag goes there, once the button is up.
Level {
    id: root
    readonly property var player: Media.player
    readonly property bool long: (player?.lengthSupported ?? false) && player.length > 0
    property real wants: -1
    high: false
    value: wants >= 0 ? wants : long ? player.position / player.length : 0
    MouseArea {
        anchors { fill: parent; margins: -6 }
        enabled: root.long && (root.player?.canSeek ?? false)
        preventStealing: true
        function go(x) { root.wants = Math.max(0, Math.min(1, (x - 9) / (root.width - 6))) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onReleased: { root.player.position = root.wants * root.player.length; root.wants = -1 }
        onCanceled: root.wants = -1
    }
}
