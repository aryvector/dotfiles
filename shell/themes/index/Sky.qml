import QtQuick
import "sky.js" as Sky

// A picture out of dots, from the rows of sky.js.
Image {
    id: root
    required property var s
    property var rows: Sky.GRID
    property real grid: 6
    width: rows[0].length * grid
    height: rows.length * grid
    source: Sky.draw(rows, grid, s.fg, s.light ? "#c4c0b4" : "#3a3a3a", s.acc)
    sourceSize: Qt.size(2 * width, 2 * height)      // sharp on a large screen too
}
