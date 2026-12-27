import QtQuick
import QtQuick.Shapes
import "kit.js" as Kit

// One of the signs of kit.js.
Item {
    id: root
    property string name
    property color ink: "#fdfcf8"
    implicitWidth: 24
    implicitHeight: 24
    Shape {
        width: 24; height: 24
        scale: root.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: root.ink; fillRule: ShapePath.OddEvenFill; PathSvg { path: Kit.SIGNS[root.name] ?? "" } }
    }
}
