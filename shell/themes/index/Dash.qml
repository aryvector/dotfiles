import QtQuick

// A dashed line: one drawing of six units, repeated.
Image {
    property color ink
    height: 1
    fillMode: Image.TileHorizontally
    horizontalAlignment: Image.AlignLeft
    source: `data:image/svg+xml;utf8,<svg xmlns="http://www.w3.org/2000/svg" width="6" height="1"><path d="M0 0h4v1H0z" fill="${encodeURIComponent(ink)}"/></svg>`
}
