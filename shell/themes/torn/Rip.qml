import QtQuick

// The last lines of a band where it was torn off: dropouts, one every few hundred pixels. `from` says which part of them.
Item {
    id: root
    property var t
    property bool dark: false               // ink, for the pale tape of the day
    property int from: 0
    property int row: 0                     // 0 to 7
    clip: true
    height: 6
    Image {
        x: -(root.from % 2560); y: -6 * root.row
        width: root.width - x; height: 48
        source: root.t.dir + (root.dark ? "art/tear-light.png" : "art/tear.png")
        fillMode: Image.TileHorizontally
        horizontalAlignment: Image.AlignLeft
        smooth: false
    }
}
