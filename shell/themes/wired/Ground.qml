import QtQuick

// The grid every picture here is made of, almost dark: the ground behind windows.
Image {
    required property var c
    fillMode: Image.Tile
    source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16' shape-rendering='crispEdges'><path fill='%23${String(c.empty).slice(1)}' d='M0 0h4v4h-4zM8 8h4v4h-4z'/></svg>`
}
