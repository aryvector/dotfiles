import QtQuick

// The lines of the tape, almost dark: the ground behind windows.
Image {
    required property var c
    fillMode: Image.Tile
    source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16'><rect y='6' width='16' height='4' fill='%23${String(c.ghost).slice(1)}'/></svg>`
}
