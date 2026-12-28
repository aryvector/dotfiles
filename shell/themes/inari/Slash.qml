import QtQuick
import QtQuick.Effects
import "cut.js" as Shapes

// One stroke of her blade, from (x1, y1) to (x2, y2): red with a white heart. `glow`: the light around it.
Item {
    id: root
    property real x1: 0
    property real y1: 0
    property real x2: 100
    property real y2: 0
    property real thick: 5
    property color ink: "#ff2a34"
    property bool glow: true
    property bool heart: true
    property color core: "#ffffff"    // of the heart; on a pale sheet: c.trail
    x: x1; y: y1
    width: Math.hypot(x2 - x1, y2 - y1); height: 0
    rotation: Math.atan2(y2 - y1, x2 - x1) * 180 / Math.PI
    transformOrigin: Item.TopLeft
    RectangularShadow { visible: root.glow && root.width > 4; x: root.width * 0.04; width: root.width * 0.92; y: -root.thick; height: 2 * root.thick; radius: root.thick; blur: root.thick * 3.4; color: root.ink; opacity: 0.55 }
    Cut { path: root.width > 0 ? Shapes.slash(root.width, root.thick) : ""; fill: root.ink }
    Cut { visible: root.heart; x: root.width * 0.1; path: root.width > 0 ? Shapes.slash(root.width * 0.8, Math.max(1, root.thick * 0.36)) : ""; fill: root.core; opacity: 0.9 }
}
