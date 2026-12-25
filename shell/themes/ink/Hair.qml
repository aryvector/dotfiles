import QtQuick
import QtQuick.Shapes

// The one red hair, or another line of ink.
Shape {
    id: root
    property alias path: line.path
    property alias ink: stroke.strokeColor
    property alias thick: stroke.strokeWidth
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        id: stroke
        strokeColor: "#d61f2c"
        strokeWidth: 3.5
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathPolyline { id: line }
    }
}
