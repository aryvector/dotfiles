import QtQuick
import QtQuick.Effects

// The picture as the deck sees it: one grey feed with a grid over it, and in colour only inside `hole`.
Item {
    id: root
    required property var k
    required property bool light
    property string source
    property rect hole                 // no width: nothing is in colour
    readonly property bool there: picture.status === Image.Ready
    readonly property bool settled: picture.status !== Image.Loading
    property size pixels: Qt.size(width, height)

    Rectangle { anchors.fill: parent; color: root.light ? root.k.c.bg : "#0a0a0a" }
    component Picture: Image {
        source: root.source
        width: root.width; height: root.height
        fillMode: Image.PreserveAspectCrop
        sourceSize: root.pixels
        asynchronous: true
    }
    // Kept as a texture: the clock beside it moves every second.
    Item {
        anchors.fill: parent
        visible: root.there
        layer.enabled: visible
        opacity: root.light ? 0.55 : 1
        Picture { id: picture; visible: false }
        MultiEffect {
            anchors.fill: parent
            source: picture
            // Grey, and by night a little green, as in the tubes of a control room.
            colorization: 1
            colorizationColor: root.light ? "white" : "#f6ffd6"
            contrast: root.light ? 0.05 : 0.2
            brightness: root.light ? 0.2 : 0
        }
        Rectangle { visible: !root.light; anchors.fill: parent; color: root.k.c.feed }
    }
    Image {
        anchors.fill: parent
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128'><path d='M0 64.5H128M0.5 0V128' stroke='%23${root.light ? "1a1a1a' stroke-opacity='.07" : "e8e6df' stroke-opacity='.05"}'/></svg>`
    }
    Item {
        x: root.hole.x; y: root.hole.y
        width: root.hole.width; height: root.hole.height
        visible: width > 0 && root.there
        clip: true
        Picture { source: root.there ? root.source : ""; x: -root.hole.x; y: -root.hole.y }
    }
}
