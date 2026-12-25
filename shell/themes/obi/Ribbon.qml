import QtQuick
import QtQuick.Shapes

// The chartreuse bookmark. It points to the right, or hangs down.
Shape {
    id: root
    property color color
    property bool hangs: false
    width: 54; height: 44
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: "transparent"
        fillColor: root.color
        PathPolyline {
            path: root.hangs ? [Qt.point(0, 0), Qt.point(root.width, 0), Qt.point(root.width, root.height), Qt.point(root.width / 2, root.height - root.width * 0.4), Qt.point(0, root.height), Qt.point(0, 0)]
                : [Qt.point(0, 0), Qt.point(root.width, 0), Qt.point(root.width * 0.78, root.height / 2), Qt.point(root.width, root.height), Qt.point(0, root.height), Qt.point(0, 0)]
        }
    }
}
