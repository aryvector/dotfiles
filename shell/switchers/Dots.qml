import QtQuick
import qs.core

// The change of on air: dots of the new desktop grow through a picture of the old one, from the top left.
Item {
    id: root
    required property var change
    property bool full: true

    function look() { full = change.full; wipe.began = Date.now(); wipe.start() }
    function open() { change.end() }
    // By the time of day: the clock of Qt's animations jumps when a window has just come.
    FrameAnimation {
        id: wipe
        property real began
        onTriggered: {
            holes.progress = (Date.now() - began) / (root.full ? 600 : 240);
            if (holes.progress >= 1) { stop(); root.change.end() }
        }
    }
    Frozen {
        id: old
        anchors.fill: parent
        captureSource: root.change.screen
        onTaken: Themes.covered = true
    }
    DotWipe { id: holes; anchors.fill: parent; from: old }
}
