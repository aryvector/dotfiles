import QtQuick
import QtQuick.Shapes

// One shape of cut.js, sharp at every size. It is drawn once and then stands still.
Shape {
    id: root
    property string path
    property color fill: "transparent"
    property color ink: "transparent"
    property real thick: 0
    property var shade: null          // a gradient in place of `fill`
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: root.fill
        fillGradient: root.shade
        strokeColor: root.thick > 0 ? root.ink : "transparent"
        strokeWidth: root.thick > 0 ? root.thick : -1
        joinStyle: ShapePath.MiterJoin
        capStyle: ShapePath.FlatCap
        // A window that hides loses its drawings and does not make them again by itself: a new path does. So each says `visible: root.visible`
        // on what is in it. Not asked of the window here: the lock screen draws with this, and must not reach one.
        PathSvg { path: root.visible ? root.path : "" }
    }
}
