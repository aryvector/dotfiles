import QtQuick
import QtQuick.Shapes
import qs.core
import qs.services

// A readout of the two lines: the sign and its number. What cannot wait stands on a hatched plate, `soft` only turns its colour.
BarMark {
    id: root
    required property var k
    property bool soft: false
    readonly property bool plate: mark.hot && !soft
    readonly property bool hatched: plate && mark.value !== ""
    from: Qt.resolvedUrl("signs/")
    pad: hatched ? 24 : plate ? 13 : 0
    pale: Look.light && !plate
    paint: plate ? k.c.onWarn : mark.hot ? k.c.warn : "transparent"
    ink: plate ? k.c.onWarn : mark.hot ? k.c.warn : k.c.fg
    font { family: k.fonts.mono; pixelSize: 16; bold: true }
    Rectangle { z: -1; visible: root.containsMouse && !root.plate; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 34; color: root.k.c.ghost }
    Shape {
        z: -1
        visible: root.plate
        x: root.gap / 2; anchors.verticalCenter: parent.verticalCenter
        width: root.width - root.gap - (root.hatched ? 11 : 0); height: 34
        preferredRendererType: Shape.CurveRenderer
        readonly property real from: root.hatched ? 17 : 0
        ShapePath { strokeColor: "transparent"; fillColor: root.k.c.warn; PathSvg { path: root.hatched ? "M0 17V8L8 0H9V8ZM0 26L9 17V26L1 34H0ZM12 5L17 0V9L12 14ZM12 23L17 18V27L12 32Z" : "" } }
        ShapePath {
            strokeColor: "transparent"; fillColor: root.k.c.warn
            PathPolyline { readonly property real a: root.hatched ? 17 : 0; readonly property real b: root.width - root.gap - (root.hatched ? 11 : 0); path: [Qt.point(root.hatched ? a : 8, 0), Qt.point(b, 0), Qt.point(b, 26), Qt.point(b - 8, 34), Qt.point(a, 34), Qt.point(a, root.hatched ? 0 : 8), Qt.point(root.hatched ? a : 8, 0)] }
        }
    }
}
