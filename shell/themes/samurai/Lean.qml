import QtQuick
import QtQuick.Shapes

// A field that leans like the sword: its upper edge is `by` further to the right. `tail`: the darker end of a chosen one.
Item {
    id: root
    property real by: 12
    property color fill: "transparent"
    property color tail: "transparent"
    property real tailed: 26
    property color edge: "transparent"
    property real line: 1.6
    property color ink: "transparent"        // an ink edge outside
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.ink; strokeWidth: root.ink.a > 0 ? 6 : -1; fillColor: root.ink; joinStyle: ShapePath.RoundJoin
            PathPolyline { path: [Qt.point(root.by, 0), Qt.point(root.width, 0), Qt.point(root.width - root.by, root.height), Qt.point(0, root.height), Qt.point(root.by, 0)] }
        }
        ShapePath {
            strokeColor: root.edge; strokeWidth: root.edge.a > 0 ? root.line : -1; fillColor: root.fill
            PathPolyline { path: [Qt.point(root.by, 0), Qt.point(root.width, 0), Qt.point(root.width - root.by, root.height), Qt.point(0, root.height), Qt.point(root.by, 0)] }
        }
        ShapePath {
            strokeWidth: -1; fillColor: root.tail
            PathPolyline { path: [Qt.point(root.width - root.tailed, 0), Qt.point(root.width, 0), Qt.point(root.width - root.by, root.height), Qt.point(root.width - root.tailed - root.by, root.height), Qt.point(root.width - root.tailed, 0)] }
        }
    }
    // Only where it is drawn.
    containmentMask: QtObject { function contains(p: point): bool { return p.y >= 0 && p.y <= root.height && p.x >= root.by * (1 - p.y / root.height) && p.x <= root.width - root.by * p.y / root.height } }
}
