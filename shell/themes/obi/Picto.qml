import QtQuick
import QtQuick.Shapes

// A small line drawing on a field of 22.
Shape {
    id: root
    property string path
    property color color
    property bool solid: false
    property real field: 22
    width: 22; height: 22
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        scale: Qt.size(root.width / root.field, root.height / root.field)
        strokeColor: root.solid ? "transparent" : root.color
        strokeWidth: 1.6
        fillColor: root.solid ? root.color : "transparent"
        PathSvg { path: root.path }
    }
}
