import QtQuick
import qs.services

// How loud the last seconds were, the newest at the right.
Row {
    id: root
    property var c
    property int count: 12
    property color ink: c.onTape
    property bool cast: false
    property color shade: c.cut
    property real wide: 6
    height: 28
    spacing: 3
    Repeater {
        model: root.count
        Rectangle {
            required property int index
            readonly property real loud: Media.playing ? Media.peaks[Media.peaks.length - root.count + index] ?? 0 : 0
            anchors.bottom: parent.bottom
            width: root.wide; height: 4 + Math.round((root.height - 4) * loud)
            color: root.ink
            Rectangle { visible: root.cast; z: -1; x: 2; y: 2; width: parent.width; height: parent.height; color: root.shade }
        }
    }
}
