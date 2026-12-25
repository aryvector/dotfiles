import QtQuick
import QtQuick.Shapes

// A star with four points, a sticker by itself.
Shape {
    id: root
    required property var t
    property color color
    width: 120; height: width
    preferredRendererType: Shape.CurveRenderer
    readonly property string path: "M60 8Q66 48 112 60Q66 72 60 112Q54 72 8 60Q54 48 60 8Z"
    ShapePath { scale: Qt.size(root.width / 120, root.width / 120); strokeColor: root.t.dark.white; strokeWidth: 16; joinStyle: ShapePath.RoundJoin; fillColor: root.t.dark.white; PathSvg { path: root.path } }
    ShapePath { scale: Qt.size(root.width / 120, root.width / 120); strokeColor: root.t.dark.ink; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; fillColor: root.color; PathSvg { path: root.path } }
}
