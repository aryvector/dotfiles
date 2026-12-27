import QtQuick
import QtQuick.Shapes
import "signs.js" as Signs

// A small round line drawing by its name in signs.js.
Shape {
    id: root
    property string name
    property color color
    property real size: 28
    property real weight: 2.6
    width: size; height: size
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        scale: Qt.size(root.size / 24, root.size / 24)
        strokeColor: root.color
        strokeWidth: root.weight
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        fillColor: "transparent"
        PathSvg { path: Signs.signs[root.name] ?? "" }
    }
}
