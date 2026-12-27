import QtQuick
import QtQuick.Shapes
import "signs.js" as Signs

// One of the signs of signs.js, upright on what leans.
Slant {
    id: root
    property string name
    property color ink
    lean: -0.2126
    width: 24; height: width
    Shape {
        width: 24; height: 24
        scale: root.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: root.ink; fillRule: ShapePath.OddEvenFill; PathSvg { path: Signs.SIGNS[root.name] ?? "" } }
    }
}
