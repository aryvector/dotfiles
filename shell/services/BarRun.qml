import QtQuick

// How far the song is, as the line along a bar. It takes a step every few seconds, and only while something plays.
Rectangle {
    id: root
    property real part: 0
    readonly property var player: Media.player
    function look() { part = Media.here && player?.lengthSupported && player.length > 0 ? Math.max(0, Math.min(1, player.position / player.length)) : 0 }
    width: parent.width * part
    visible: Media.here
    onPlayerChanged: look()
    Connections { target: root.player; function onTrackTitleChanged() { root.look() } function onPositionChanged() { root.look() } }
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: root.visible && Media.playing && !Busy.on; onTriggered: root.look() }
}
