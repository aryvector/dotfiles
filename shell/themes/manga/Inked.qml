import QtQuick
import QtQuick.Shapes

// Large type with a thick ink edge around it, and a hard shadow if asked for.
Item {
    id: root
    required property var s
    property string text
    property real size: 100
    property real edge: 8          // how far the ink reaches out
    property color fill: s.fg
    property color ink: s.bg
    property real drop: 0          // the shadow, to the lower right
    property color shade: s.acc
    readonly property font face: Qt.font({ family: /[^\u0000-\u024f]/.test(text) ? s.display : s.digits, pixelSize: size, letterSpacing: -0.01 * size })
    implicitWidth: metrics.advanceWidth
    implicitHeight: size
    TextMetrics { id: metrics; font: root.face; text: root.text }
    // PathText puts the ink itself at x and y, so give it back the room that the line of the font has around it.
    readonly property real dx: metrics.tightBoundingRect.x
    readonly property real dy: 0.936 * size + metrics.tightBoundingRect.y

    component Layer: ShapePath {
        strokeColor: "transparent"
        strokeWidth: -1
        joinStyle: ShapePath.MiterJoin
        fillRule: ShapePath.WindingFill
    }
    Shape {
        preferredRendererType: Shape.CurveRenderer
        Layer {
            fillColor: root.drop ? root.ink : "transparent"; strokeColor: fillColor; strokeWidth: root.drop ? 2 * root.edge : -1
            PathText { x: root.dx + root.drop; y: root.dy + root.drop; font: root.face; text: root.drop ? root.text : "" }
        }
        Layer {
            fillColor: root.ink; strokeColor: root.ink; strokeWidth: 2 * root.edge
            PathText { x: root.dx; y: root.dy; font: root.face; text: root.text }
        }
        Layer {
            fillColor: root.shade
            PathText { x: root.dx + root.drop; y: root.dy + root.drop; font: root.face; text: root.drop ? root.text : "" }
        }
        Layer {
            fillColor: root.fill
            PathText { x: root.dx; y: root.dy; font: root.face; text: root.text }
        }
    }
}
