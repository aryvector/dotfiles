import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.core
import qs.services

// The hour and the minute, lit from the middle between them. In a very wide place they stand at either end of it, on both
// sides of the circle; anywhere else beside each other with the cross of the card between them.
Item {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real wide: parent && parent.height > 0 ? parent.width / Math.min(1, parent.height / 500) : 0       // what it gets, in its own size
    readonly property bool apart: wide > 2100
    implicitWidth: apart ? wide : 1240
    implicitHeight: 500
    transformOrigin: Item.TopLeft

    component Numerals: ShapePath {
        id: path
        property string text
        property real middle
        strokeColor: "transparent"
        fillGradient: RadialGradient {
            centerX: root.implicitWidth / 2; centerY: 250; focalX: centerX; focalY: centerY
            centerRadius: root.apart ? 1240 : 760
            GradientStop { position: 0; color: root.c.fg }
            GradientStop { position: root.apart ? 0.613 : 0.3; color: root.c.fg }
            GradientStop { position: 1; color: root.c.fade }
        }
        PathText {
            x: path.middle - ink.tightBoundingRect.width / 2 - ink.tightBoundingRect.x
            // Its y is the top of the digits; they stand on 499.
            y: 499 + ink.tightBoundingRect.y
            font: metrics.font
            text: path.text
        }
        property var ink: TextMetrics { font: metrics.font; text: path.text }
    }
    FontMetrics { id: metrics; font { family: root.t.fonts.display; pixelSize: 548 } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Numerals { text: Settings.hour(clock.date); middle: 280 }
        Numerals { text: Qt.formatTime(clock.date, "mm"); middle: root.implicitWidth - 280 }
    }
    Repeater {
        model: root.apart ? [] : [[-40, 0, 28, 2], [12, 0, 28, 2], [0, -40, 2, 28], [0, 12, 2, 28]]
        Rectangle { required property var modelData; x: root.implicitWidth / 2 + modelData[0]; y: 266 + modelData[1]; width: modelData[2]; height: modelData[3]; color: root.c.fg }
    }
    Mono { t: root.t; x: root.apart ? root.implicitWidth - 60 - width : (root.implicitWidth - width) / 2; y: root.apart ? -34 : 340; text: Settings.half(clock.date); color: root.c.fg; font { pixelSize: root.apart ? 28 : 64; bold: true } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
