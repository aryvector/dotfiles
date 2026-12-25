import QtQuick
import QtQuick.Shapes

// A dashed line over the width of the item.
Shape {
    id: root
    property color color
    property real weight: 2
    height: weight
    ShapePath {
        strokeColor: root.color
        strokeWidth: root.weight
        strokeStyle: ShapePath.DashLine
        capStyle: ShapePath.FlatCap
        dashPattern: [3, 2.2]
        fillColor: "transparent"
        startX: 0; startY: root.weight / 2
        PathLine { x: root.width; y: root.weight / 2 }
    }
}
