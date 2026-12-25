import QtQuick
import QtQuick.Shapes

// A closed shape through these points, or a line through two.
Shape {
    id: root
    property var points: []       // [[x, y], ...]
    property color fill: "transparent"
    property color stroke: "transparent"
    property real thick: 0
    property bool dashed: false
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: root.fill
        strokeColor: root.thick ? root.stroke : "transparent"
        strokeWidth: root.thick || -1
        strokeStyle: root.dashed ? ShapePath.DashLine : ShapePath.SolidLine
        dashPattern: [3, 2]
        joinStyle: ShapePath.MiterJoin
        PathPolyline { path: root.points.length ? [...root.points, ...root.points.length > 2 ? [root.points[0]] : []].map(p => Qt.point(p[0], p[1])) : [] }
    }
}
