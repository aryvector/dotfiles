import QtQuick
import QtQuick.Shapes

// One of the drawings in gfx.js, stretched to this size.
Shape {
    id: root
    property string path
    property size box
    property color ink
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        scale: Qt.size(root.width / root.box.width, root.height / root.box.height)
        fillColor: root.ink
        strokeColor: "transparent"
        strokeWidth: -1
        PathSvg { path: root.path }
    }
}
