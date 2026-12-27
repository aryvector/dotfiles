import QtQuick

// A dotted rule, two pixels wide, along whichever side is longer.
Image {
    id: root
    property color color
    readonly property bool flat: width > height
    fillMode: Image.Tile
    smooth: false
    source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${flat ? 8 : 2}' height='${flat ? 2 : 8}'><rect width='${flat ? 4 : 2}' height='${flat ? 2 : 4}' fill='%23${String(color).slice(-6)}'/></svg>`
}
