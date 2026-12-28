import QtQuick
import "cut.js" as Shapes

// Two layers of flat flames around a sheet of this size. They stand still; `rise` lets them grow for a moment.
Item {
    id: root
    required property var c
    property int seed: 1
    property real high: 60
    property real wide: 19
    property real rise: 1
    transform: Scale { origin { x: root.width / 2; y: root.height } xScale: 0.985 + 0.015 * root.rise; yScale: 1 - (1 - root.rise) * root.high / Math.max(1, root.height) }
    Cut { width: root.width; height: root.height; fill: root.c.flame; path: Shapes.flames(width, height, root.high, root.wide, 74, root.seed) }
    Cut { width: root.width; height: root.height; fill: root.c.flame2; path: Shapes.flames(width, height, root.high * 0.6, root.wide * 0.55, 58, root.seed + 7) }
}
