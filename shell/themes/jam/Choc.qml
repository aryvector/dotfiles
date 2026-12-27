import QtQuick
import QtQuick.Shapes
import "words.js" as Words

// The chocolate that runs down from the upper edge of the screen.
Item {
    id: chocolate
    required property var c
    property real most: 44      // how long the longest drip is
    readonly property string cut: width > 100 ? Words.drips(width, most) : ""
    height: 110
    Shape {
        x: 5; y: 9; width: parent.width; height: 110
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: "#595b2314"; PathSvg { path: chocolate.cut } }
    }
    Shape {
        width: parent.width; height: 110
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: chocolate.c.chocEdge; strokeWidth: 4
            fillGradient: LinearGradient { y1: 0; y2: 96; GradientStop { position: 0; color: chocolate.c.choc } GradientStop { position: 1; color: chocolate.c.chocLow } }
            PathSvg { path: chocolate.cut }
        }
        ShapePath { strokeColor: "#a8a86d57"; strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: `M20 58C300 64 520 56 760 60M900 60c200 3 420 -3 610 0M1660 59c260 5 ${chocolate.width - 2040} -4 ${chocolate.width - 1700} 1` } }
    }
}
