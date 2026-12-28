import QtQuick
import QtQuick.Shapes
import "signs.js" as Signs

// A sign, `size` pixels wide and high. `ink` is its colour, `hole` what shows through it, `spot` its red. A large one is cut by
// the blade like all else.
Item {
    id: root
    property string name
    property color ink
    property color hole: ink.hslLightness > 0.45 ? "#0c0608" : "#fbf3e0"
    property color spot: "#ff2a34"
    property int size: 28
    property bool sliced: size >= 40
    readonly property var layers: Signs.all[name] ?? []
    implicitWidth: size; implicitHeight: size
    width: size; height: size
    component Layer: ShapePath {
        property int at: 0
        readonly property var one: root.layers[at] ?? ["c", "", 0]
        readonly property color dye: one[0] === "b" ? root.hole : one[0] === "a" ? root.spot : root.ink
        fillColor: one[2] ? "transparent" : dye
        strokeColor: one[2] ? dye : "transparent"
        strokeWidth: one[2] || -1
        joinStyle: ShapePath.MiterJoin
        capStyle: ShapePath.FlatCap
        PathSvg { path: root.visible ? one[1] : "" }
    }
    Shape {
        width: 24; height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        Layer { at: 0 }
        Layer { at: 1 }
        Layer { at: 2 }
        Layer { at: 3 }
    }
    Rectangle { visible: root.sliced; antialiasing: true; width: root.size * 1.2; height: Math.max(1.5, root.size * 0.045); anchors.centerIn: parent; rotation: -21; color: root.hole }
}
