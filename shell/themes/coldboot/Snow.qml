import QtQuick
import qs.core
import qs.services

// Pixel snow over the whole picture: three pieces that repeat, each with a pace of its own, a whole pixel at a time.
Item {
    id: root
    property bool falls: false
    property int at: 0
    clip: true
    Timer { interval: 160; repeat: true; running: root.falls && root.visible; onTriggered: root.at++ }
    Repeater {
        model: [[520, 1], [600, 2], [1120, 3]]      // height, and how many pixels of the drawing it falls in a step
        Image {
            required property var modelData
            required property int index
            y: 2 * modelData[1] * (root.at % Math.floor(modelData[0] / 2 / modelData[1])) - modelData[0]
            width: root.width; height: root.height + modelData[0]
            source: Qt.resolvedUrl(`art/flakes-${index + 1}.png`)
            fillMode: Image.Tile
            horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
            smooth: false
        }
    }
}
