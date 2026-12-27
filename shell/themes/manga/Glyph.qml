import QtQuick
import QtQuick.Shapes

// The drawings on the keys of the player.
Shape {
    id: root
    property string name
    property color ink
    property bool full: false      // filled instead of drawn
    readonly property var paths: ({
        previous: "M4 4h3v17H4zM21 4v17L9 12.500z",
        next: "M17 4h3v17h-3zM3 4v17l12-8.500z",
        pause: "M5 4h5v17H5zM14 4h5v17h-5z",
        play: "M5 3v19l16-9.500z"
    })
    width: 24; height: 24
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        scale: Qt.size(root.width / 24, root.height / 24)
        fillColor: root.full ? root.ink : "transparent"
        strokeColor: root.full ? "transparent" : root.ink
        strokeWidth: root.full ? -1 : 2.4 * root.width / 24
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: root.paths[root.name] ?? "" }
    }
}
