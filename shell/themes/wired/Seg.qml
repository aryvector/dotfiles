import QtQuick

// A row of twenty cells, so many of them lit.
Item {
    id: root
    required property var c
    property int count: 20
    property int lit: 0
    property color ink: c.tone
    implicitWidth: 14 * count - 4
    implicitHeight: 12
    component Cells: Image {
        property color of
        height: parent.height
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='14' height='12'><rect width='10' height='12' fill='%23${String(of).slice(-6)}'/></svg>`
    }
    Cells { x: 14 * root.lit; width: root.width - x; visible: root.lit < root.count; of: root.c.empty }
    Cells { width: Math.max(0, 14 * root.lit - 4); visible: root.lit > 0; of: root.ink }
}
