import QtQuick
import QtQuick.Shapes

// A key cap with cut corners.
Item {
    id: root
    required property var s
    property string text
    property bool on: false          // on something red
    property color fill: on ? s.onRed : s.light ? "#171415" : "#f3f1ee"
    property color ink: on || s.light ? "#fdfcf8" : "#171415"
    implicitWidth: Math.max(28, word.implicitWidth + 20)
    implicitHeight: 28
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "#080607"; strokeWidth: 2; fillColor: root.fill; joinStyle: ShapePath.RoundJoin
            PathPolyline { path: [Qt.point(6, 0), Qt.point(root.width, 0), Qt.point(root.width, root.height - 6), Qt.point(root.width - 6, root.height), Qt.point(0, root.height), Qt.point(0, 6), Qt.point(6, 0)] }
        }
    }
    Mono { id: word; anchors.centerIn: parent; s: root.s; color: root.ink; font { pixelSize: 15; bold: true } text: root.text }
}
