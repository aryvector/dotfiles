import QtQuick

// Black tape with the grain of an empty recording: plates, the bar. By day its negative. `on`: a clean plate of light.
Rectangle {
    id: root
    property var t
    property var c
    property bool on: false
    color: on ? c.plate : c.tape
    Image {
        anchors.fill: parent
        visible: !root.on
        source: root.t.dir + (root.c.tape === root.t.dark.tape ? "art/slab.png" : "art/slab-light.png")
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
    }
}
