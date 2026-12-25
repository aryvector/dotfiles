import QtQuick

Image {
    required property var k
    height: 1
    fillMode: Image.Tile
    horizontalAlignment: Image.AlignLeft
    source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='6' height='1'><rect width='4' height='1' fill='%23${String(k.c.line).slice(1)}'/></svg>`
}
