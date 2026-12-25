import QtQuick
import QtQuick.Shapes

// The line drawings of the bar and the player.
Shape {
    id: root
    property string name
    property color ink
    property bool full: false      // filled instead of drawn
    readonly property var paths: ({
        net: "M8 20V5M4 9l4-4 4 4M16 4v15M12 15l4 4 4-4",
        vpn: "M12 3l8 3v6c0 5-3.5 8-8 9.5C7.5 20 4 17 4 12V6zM8.5 12l2.500 2.500 4.500-5",
        open: "M12 3l8 3v6c0 5-3.5 8-8 9.5C7.5 20 4 17 4 12V6z",
        sound: "M3 9h4l6-5v16l-6-5H3zM17 8a6 6 0 0 1 0 8",
        silent: "M3 9h4l6-5v16l-6-5H3zM17 9l5 6M22 9l-5 6",
        bell: "M6 17v-6a6 6 0 0 1 12 0v6l2 2H4zM10 21.5h4",
        quiet: "M6 17v-6a6 6 0 0 1 12 0v6l2 2H4zM10 21.5h4M3 3l18 18",
        clock: "M12 3a9 9 0 1 0 0.010 0zM12 7v5.500l4 2.500",
        power: "M2 8h17v9H2zM22 11v3M5 12.500h6",
        update: "M12 4v12M6.500 11l5.500 5.500 5.500-5.500M4 21h16",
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
