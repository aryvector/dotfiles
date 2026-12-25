import QtQuick
import QtQuick.Shapes

// A dashed or dotted line over the width of the item, or its height when it stands.
Shape {
    id: root
    property color color
    property var pattern: [4, 4]
    property real weight: 1
    property bool upright: false
    height: 1
    ShapePath {
        strokeColor: root.color
        strokeWidth: root.weight
        strokeStyle: ShapePath.DashLine
        capStyle: ShapePath.FlatCap
        dashPattern: root.pattern
        fillColor: "transparent"
        startX: 0.5; startY: 0.5
        PathLine { x: root.upright ? 0.5 : root.width; y: root.upright ? root.height : 0.5 }
    }
}
