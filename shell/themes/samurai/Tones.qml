import QtQuick
import qs.services

// How loud the last two seconds were, in leaning bars; what is played already is red.
Row {
    id: root
    required property var s
    property real tall: 48
    property var levels: Media.peaks
    height: tall
    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.1, 0, 5, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    Repeater {
        model: root.levels.length
        Item {
            required property int index
            width: root.width / root.levels.length; height: root.tall
            Rectangle { anchors.bottom: parent.bottom; width: parent.width * 0.55; height: 4 + (root.tall - 4) * Math.sqrt(root.levels[parent.index] ?? 0); antialiasing: true; color: Media.playing ? root.s.acc : root.s.rest }
        }
    }
}
