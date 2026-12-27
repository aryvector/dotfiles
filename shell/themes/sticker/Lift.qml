import QtQuick
import QtQuick.Shapes

// The lower right corner of a label that comes off. `ground` is what shows under it.
Shape {
    id: root
    property color ground
    property color fold: "#c9bda3"
    property real size: 44
    width: size; height: size
    preferredRendererType: Shape.CurveRenderer
    component Piece: ShapePath { property string d; strokeColor: "transparent"; scale: Qt.size(root.size / 100, root.size / 100); PathSvg { path: d } }
    Piece { fillColor: root.ground; d: "M101 -1V101H-1z" }
    Piece { fillColor: "#3814183a"; d: "M94 -4C78 26 34 16 8 12C18 40 24 80 -6 96z" }
    Piece { fillColor: "#fbf6ea"; d: "M100 0C80 26 44 26 22 22C26 44 26 80 0 100z" }
    Piece { fillColor: root.fold; d: "M100 0C80 40 40 80 0 100C30 70 70 30 100 0z" }
}
