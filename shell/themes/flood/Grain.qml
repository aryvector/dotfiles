import QtQuick

// The dust of the film, over a large area. A picture that stands still.
Image {
    property real much: 0.5
    source: Qt.resolvedUrl("art/grain.png")
    fillMode: Image.Tile
    horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
    opacity: much
}
