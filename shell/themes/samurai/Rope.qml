import QtQuick
import qs.services
import "kit.js" as Kit

// The time line of a song: the red cord, as far as it is played. A click or a pull on it goes there.
Item {
    id: root
    required property var s
    property real thick: 12
    property bool tassel: false
    readonly property real value: Media.player?.lengthSupported && Media.player.length > 0 ? Math.max(0, Math.min(1, Media.player.position / Media.player.length)) : 0
    implicitHeight: thick + 8
    Rectangle { x: root.width * root.value; anchors.verticalCenter: parent.verticalCenter; width: root.width - x; height: root.thick / 3; color: root.s.rest }
    Item {
        x: -root.thick; width: root.width * root.value + root.thick; height: parent.height
        clip: true
        Draw { x: root.thick; width: root.width; height: parent.height; pad: 12; draw: (c, w, h) => Kit.cord(c, [0, h / 2], [w / 2, h / 2], [w, h / 2], root.thick) }
    }
    Draw {
        visible: !root.tassel
        x: root.width * root.value - 10; y: root.height / 2 - 14; width: 20; height: 28; pad: 2
        on: root.s
        draw: c => Kit.poly(c, [[10, 1], [20, 14], [10, 27], [0, 14]], Kit.C.gold, Kit.C.black, 3)
    }
    MouseArea {
        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
        enabled: Media.player?.canSeek ?? false
        function go(x) { Media.player.position = Media.player.length * Math.max(0, Math.min(1, x / width)) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
    }
}
