import QtQuick

// One dark line in four, as on a screen of glass.
Image {
    property real strength: 0.3
    fillMode: Image.Tile
    horizontalAlignment: Image.AlignLeft
    verticalAlignment: Image.AlignTop
    smooth: false
    source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='16' height='4'><rect width='16' height='1' fill='black' fill-opacity='${strength}'/></svg>`
}
