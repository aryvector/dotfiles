import QtQuick
import QtQuick.Shapes
import "words.js" as Words

// A card cut by hand with an inked edge. In the dark look it is a bar of chocolate with a line of icing.
Item {
    id: root
    required property var c
    property int seed: 5
    property real r: 24
    property bool casts: true
    property bool stops: false          // a click on it is not a click on what is behind
    property color edge: c.line
    property color high: c.paper
    property color low: c.paperLow
    default property alias content: inside.data
    readonly property string cut: width > 60 && height > 40 ? Words.line(Words.wob(width, height, r, 3, seed)) : ""
    MouseArea { anchors.fill: parent; enabled: root.stops; visible: enabled; acceptedButtons: Qt.AllButtons; onWheel: event => event.accepted = true }
    Shape {
        visible: root.casts
        x: 5; y: 9
        width: root.width; height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: root.c.cast; PathSvg { path: root.cut } }
    }
    Shape {
        width: root.width; height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.edge; strokeWidth: 4; joinStyle: ShapePath.RoundJoin
            fillGradient: LinearGradient { x1: 0; y1: 0; x2: root.width * .3; y2: root.height; GradientStop { position: 0; color: root.high } GradientStop { position: 1; color: root.low } }
            PathSvg { path: root.cut }
        }
        ShapePath { strokeColor: root.c.rim; strokeWidth: 2; fillColor: "transparent"; PathSvg { path: root.cut ? Words.line(Words.wob(root.width, root.height, root.r, root.c.rim === root.c.line ? 4.5 : 9, root.seed + (root.c.rim === root.c.line ? 9 : 0))) : "" } }
    }
    Item { id: inside; anchors.fill: parent }
}
