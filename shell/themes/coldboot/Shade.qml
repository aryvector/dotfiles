import QtQuick

// The hard shadow: every other pixel, eight pixels to the right and down.
Image {
    z: -1
    x: 8; y: 8
    width: parent?.width ?? 0; height: parent?.height ?? 0
    source: Qt.resolvedUrl("art/shade.png")
    fillMode: Image.Tile
    horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
    smooth: false
}
