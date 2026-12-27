import QtQuick
import QtQuick.Shapes
import qs.core

// A switch: a square of water. A fin comes up out of it while it is on, a dot is all there is while it is off.
Item {
    id: root
    required property var t
    required property var c
    required property var one           // one of Switches.here
    property string sign
    property bool opens: false         // there is a list behind it
    signal clicked
    signal more
    width: 160; height: 186
    readonly property bool on: one.on
    readonly property string wave: "q14 -13 28 0q14 -13 28 0q14 -13 28 0q14 -13 28 0q14 -13 28 0"

    Shape {
        width: 160; height: 150
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: root.c.line; strokeWidth: 5; fillColor: over.containsMouse ? root.c.raised : root.on ? root.c.seaSky : root.c.calmSky; PathSvg { path: "M8 56Q8 16 48 16H112Q152 16 152 56V98Q152 138 112 138H48Q8 138 8 98z" } }
    }
    Rectangle { visible: !root.on; x: 73; y: 47; width: 14; height: 14; radius: 7; color: root.c.fg }
    Sewn { visible: root.on; t: root.t; light: Look.light; name: "fin"; x: 38; y: -3; width: 90; height: 80 }
    Shape {
        width: 160; height: 150
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: root.on ? root.c.sea : root.c.calm; PathSvg { path: `M10.500 76${root.wave}V98Q149.500 135.500 112 135.500H48Q10.500 135.500 10.500 98z` } }
        ShapePath { strokeColor: root.c.line; strokeWidth: 5; fillColor: "transparent"; PathSvg { path: "M10 76" + root.wave } }
    }
    Sign { x: 60; y: 82; size: 40; name: root.sign; color: "#ffffff" }
    Txt { t: root.t; x: -6; y: 142; width: 172; horizontalAlignment: Text.AlignHCenter; text: root.one.label; color: root.c.fg; font.pixelSize: 21 }
    Txt { t: root.t; x: 0; y: 167; width: 160; horizontalAlignment: Text.AlignHCenter; text: root.one.detail; color: root.c.muted; font.pixelSize: 17 }
    MouseArea { id: over; width: 160; height: 186; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : root.clicked() }
    // What is behind it.
    Rectangle {
        visible: root.opens
        x: 118; y: 104; width: 36; height: 36; radius: 18
        color: to.containsMouse ? root.c.acc : root.c.field
        border { width: 4; color: root.c.line }
        Sign { anchors.centerIn: parent; size: 20; weight: 4; name: "right"; color: to.containsMouse ? root.c.onAcc : root.c.fg }
        MouseArea { id: to; anchors { fill: parent; margins: -4 } hoverEnabled: true; onClicked: root.more() }
    }
}
