import QtQuick

// Diagonal lines: what floats, and room that belongs to nothing.
Image {
    property color ink
    property int thick: 2
    property int gap: 12
    fillMode: Image.Tile
    horizontalAlignment: Image.AlignLeft
    verticalAlignment: Image.AlignTop
    source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${gap}' height='${gap}'><path d='M-3 3L3 -3M0 ${gap}L${gap} 0M${gap - 3} ${gap + 3}L${gap + 3} ${gap - 3}' stroke='%23${String(ink).slice(-6)}' stroke-width='${thick}'/></svg>`
}
