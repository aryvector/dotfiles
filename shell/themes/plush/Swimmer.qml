import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.core
import qs.services

// A window in the school: a cushion with its name on it and the whole window below. The one that is meant is the shark.
Item {
    id: root
    required property var t
    required property var c
    required property var w
    required property var cell          // of school.js
    property string letter
    property bool on: false
    property bool here: false          // the one we came from
    property bool capture: true
    readonly property string app: Apps.of(w).name.toLowerCase()
    readonly property color ink: on ? c.onFur : c.fg
    width: cell.cell; height: cell.h + 74

    Sewn { visible: root.on; t: root.t; light: Look.light; name: "win-back"; x: 0.56 * parent.width; y: -44; width: 126; height: 60 }
    Sewn { visible: root.on; t: root.t; light: Look.light; name: "win-tail"; x: parent.width - 16; y: 0.5 * parent.height - 56; width: 78; height: 114 }
    Sewn { visible: root.on; t: root.t; light: Look.light; name: "win-side"; x: -42; y: parent.height - 110; width: 62; height: 84 }
    Rectangle { x: 0; y: 10; width: parent.width; height: parent.height; radius: 36; color: root.c.drop; opacity: 0.3 }
    Rectangle {
        anchors.fill: parent
        radius: 36
        border { width: 6; color: root.c.line }
        gradient: Gradient { GradientStop { position: 0; color: root.on ? root.c.fur0 : root.c.cloth0 } GradientStop { position: 1; color: root.on ? root.c.fur1 : root.c.cloth1 } }
    }
    // Its face, as on a floating window.
    Shape {
        id: face
        visible: root.on
        x: 22; y: 12; width: 66; height: 40
        preferredRendererType: Shape.CurveRenderer
        component Blush: ShapePath { property real at; strokeColor: "transparent"; fillColor: Qt.alpha("#ff8f84", 0.8); PathAngleArc { centerX: at; centerY: 25; radiusX: 8; radiusY: 7; sweepAngle: 360 } }
        Blush { at: 9 }
        Blush { at: 57 }
        ShapePath { strokeColor: root.c.line; strokeWidth: 5.5; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M11 14l13-7M55 14l-13-7" } }
        ShapePath { strokeColor: root.c.line; strokeWidth: 3.6; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M23 22q5 6 10 0q5 6 10 0" } }
    }
    Toy { id: toy; visible: !root.on; x: 18; y: 11; width: 40; t: root.t; c: root.c; w: root.w }
    Big {
        id: name
        t: root.t
        x: root.on ? 98 : 68; height: 60
        verticalAlignment: Text.AlignVCenter
        width: Math.min(implicitWidth, key.x - x - 10)
        text: root.app
        color: root.ink
        font.pixelSize: 26
    }
    Txt { t: root.t; visible: width > 60; anchors { left: name.right; leftMargin: 12; right: key.left; rightMargin: 12 } height: 62; verticalAlignment: Text.AlignVCenter; text: Apps.title(root.w); color: root.ink; font.pixelSize: 21 }
    Rectangle {
        id: key
        anchors { right: parent.right; rightMargin: root.letter ? 16 : 0 }
        y: 11; width: root.letter ? 40 : 0; height: 40; radius: 20
        color: root.on ? root.c.acc : root.c.field
        border { width: root.letter ? 4 : 0; color: root.c.line }
        Big { t: root.t; anchors.centerIn: parent; text: root.letter.toLowerCase(); color: root.on ? root.c.onAcc : root.c.fg; font.pixelSize: 25 }
    }
    ClippingRectangle {
        x: root.cell.x - root.cell.left; y: 58
        width: root.cell.w; height: root.cell.h
        radius: 18
        color: root.c.card
        WindowView { id: view; anchors.fill: parent; w: root.w; capture: root.capture }
        Toy { visible: !view.hasContent; anchors.centerIn: parent; width: Math.min(140, 0.6 * parent.height); t: root.t; c: root.c; w: root.w }
    }
    Rectangle { visible: root.here && root.cell.w > 200; x: root.cell.x - root.cell.left + 14; y: 58 + root.cell.h - 48; width: said.implicitWidth + 28; height: 34; radius: 17; color: root.c.navy; border { width: 3; color: root.c.line } Txt { id: said; t: root.t; anchors.centerIn: parent; text: "you are here"; color: root.c.onNavy; font { pixelSize: 18; weight: Font.DemiBold } } }
}
