import QtQuick
import QtQuick.Effects
import "cut.js" as Shapes

// The light on the blade. It stands on the point (x, y).
Item {
    id: root
    property real r: 20
    property color light: "#ff3a3a"
    property color ink: "#ffffff"      // on a pale sheet: c.trail
    RectangularShadow { x: -root.r * 0.5; y: x; width: root.r; height: width; radius: width / 2; blur: root.r * 0.8; color: root.light; opacity: 0.7 }
    Cut { rotation: -7; transformOrigin: Item.TopLeft; path: Shapes.star(root.r); fill: root.ink }
}
