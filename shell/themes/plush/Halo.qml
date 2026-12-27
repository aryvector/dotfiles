import QtQuick
import QtQuick.Shapes

// A number that lies on a fin or on the whale, with foam around it. Or a large word with a thick edge.
Big {
    id: root
    required property var c
    property color rim: c.foam
    property real thick: 8
    color: c.fg
    elide: Text.ElideNone
    font.pixelSize: 25
    TextMetrics { id: ink; font: root.font; text: root.text }
    Shape {
        z: -1
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: root.rim; strokeWidth: root.thick; joinStyle: ShapePath.RoundJoin; fillColor: root.rim; PathText { y: root.baselineOffset + ink.tightBoundingRect.y; font: root.font; text: root.text } }
    }
}
