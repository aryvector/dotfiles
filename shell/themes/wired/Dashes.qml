import QtQuick

// A dashed rule, one pixel wide, along whichever side is longer.
Item {
    id: root
    property color color
    width: 1; height: 1
    Image {
        anchors.fill: parent
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
        source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${root.width > root.height ? 7 : 1}' height='${root.width > root.height ? 1 : 7}'><rect width='${root.width > root.height ? 4 : 1}' height='${root.width > root.height ? 1 : 4}' fill='%23${String(root.color).slice(-6)}'/></svg>`
    }
}
