import QtQuick
import QtQuick.Shapes

// A cushion: its corners stick out a little and its sides are drawn in. A seam runs around it.
Item {
    id: root
    required property var c
    property bool pink: false
    property color high: pink ? c.pink0 : c.cloth0
    property color low: pink ? c.pink1 : c.cloth1
    property color seam: pink ? c.pinkSeam : c.seam
    property real pull: 10          // how far the sides go in
    property real corner: 46
    property real line: 6
    property bool stops: false      // a click beside its buttons is not a click elsewhere
    default property alias content: inside.data

    function outline(i, down) {
        const w = width, h = height, r = Math.min(corner, w / 2 - i, h / 2 - i), b = pull;
        const y = n => n + (down ?? 0);
        return `M${r + i} ${y(i)}Q${w / 2} ${y(b + i)} ${w - r - i} ${y(i)}Q${w - i} ${y(i)} ${w - i} ${y(r + i)}Q${w - b - i} ${y(h / 2)} ${w - i} ${y(h - r - i)}Q${w - i} ${y(h - i)} ${w - r - i} ${y(h - i)}Q${w / 2} ${y(h - b - i)} ${r + i} ${y(h - i)}Q${i} ${y(h - i)} ${i} ${y(h - r - i)}Q${b + i} ${y(h / 2)} ${i} ${y(r + i)}Q${i} ${y(i)} ${r + i} ${y(i)}z`;
    }
    Shape {
        width: root.width; height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: Qt.alpha(root.c.drop, 0.3); PathSvg { path: root.outline(1, 12) } }
    }
    Shape {
        width: root.width; height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.c.line; strokeWidth: root.line
            joinStyle: ShapePath.RoundJoin
            fillGradient: LinearGradient { y2: root.height; GradientStop { position: 0; color: root.high } GradientStop { position: 1; color: root.low } }
            PathSvg { path: root.outline(root.line / 2) }
        }
        ShapePath {
            strokeColor: root.seam; strokeWidth: 3.5
            strokeStyle: ShapePath.DashLine
            dashPattern: [3.7, 2.6]
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            PathSvg { path: root.outline(17) }
        }
    }
    MouseArea { anchors.fill: parent; enabled: root.stops }
    Item { id: inside; anchors.fill: parent }
}
