import QtQuick
import QtQuick.Shapes

// Digits like pillows: fat and white with a dark edge, and the shadow they cast on the wall. `half` is am or pm.
Item {
    id: root
    required property var t
    required property var c
    required property string time
    property string half
    readonly property font face: Qt.font({ family: t.fonts.display, pixelSize: 500, letterSpacing: 4 })
    readonly property rect ink: size.tightBoundingRect
    implicitWidth: ink.width + 36
    implicitHeight: ink.height + 56
    transformOrigin: Item.TopLeft
    TextMetrics { id: size; font: root.face; text: root.time }

    component Digits: ShapePath {
        id: digits
        property real down: 0
        joinStyle: ShapePath.RoundJoin
        PathText { x: 18 - root.ink.x; y: 18 - root.ink.height - root.ink.y + digits.down; font: root.face; text: root.time }
    }
    Shape {
        width: root.implicitWidth; height: root.implicitHeight
        preferredRendererType: Shape.CurveRenderer
        opacity: 0.35
        Digits { down: 18; strokeColor: root.c.drop; strokeWidth: 32; fillColor: root.c.drop }
    }
    Shape {
        width: root.implicitWidth; height: root.implicitHeight
        preferredRendererType: Shape.CurveRenderer
        Digits { strokeColor: root.c.line; strokeWidth: 32; fillColor: root.c.line }
        Digits { strokeColor: "transparent"; strokeWidth: 0; fillColor: root.c.digit }
    }
    // "pm" on a small patch, over the end of the last digit.
    Rectangle {
        visible: root.half
        x: root.implicitWidth - width; y: root.implicitHeight - height - 14
        width: pm.implicitWidth + 44; height: 84; radius: 42
        color: root.c.acc
        border { width: 8; color: root.c.line }
        Big { id: pm; t: root.t; anchors.centerIn: parent; text: root.half; color: root.c.onAcc; font.pixelSize: 52 }
    }
}
