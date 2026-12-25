import QtQuick

// A curve printed in halftone: one column of dots for each level, the last one in the accent. Two drawings of a dot, repeated,
// and one strip of the ground over what is not reached, so that sixty columns cost sixty rectangles.
Item {
    id: root
    required property var s
    property color ground: s.bg
    property color ink: s.fg
    property var levels: []          // from 0 to 1, oldest first
    property int rows: 6
    property real grid: 12
    width: levels.length * grid
    height: rows * grid

    component Dots: Image {
        property color tint
        property real part
        height: root.height
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        source: `data:image/svg+xml;utf8,<svg xmlns="http://www.w3.org/2000/svg" width="${root.grid}" height="${root.grid}"><circle cx="${root.grid / 2}" cy="${root.grid / 2}" r="${root.grid * part}" fill="${encodeURIComponent(tint)}"/></svg>`
    }
    Dots { width: root.width - root.grid; tint: root.ink; part: 0.42 }
    Dots { x: root.width - root.grid; width: root.grid; tint: root.s.acc; part: 0.42 }
    Repeater {
        model: root.levels.length
        Rectangle {
            required property int index
            x: index * root.grid
            width: root.grid; height: root.height - root.grid * Math.ceil(root.rows * Math.max(0, Math.min(1, root.levels[index] || 0)))
            color: root.ground
        }
    }
    Dots { width: root.width - root.grid; tint: root.ink; part: 0.09 }
    Dots { x: root.width - root.grid; width: root.grid; tint: root.s.acc; part: 0.09 }
}
