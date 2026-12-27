import QtQuick
import QtQuick.Shapes
import "words.js" as Words

// A small line drawing, see `signs` in words.js.
Item {
    id: root
    property string name
    property color color
    property real thick: 2.4        // of 24
    property real size: 28
    property bool solid: false
    width: size; height: size
    Shape {
        width: 24; height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.thick
            fillColor: root.solid ? root.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: Words.signs[root.name] ?? "" }
        }
    }
}
