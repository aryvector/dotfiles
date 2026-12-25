import QtQuick
import QtQuick.Shapes
import "Words.js" as Words

// The cutting mat: a fine and a coarse grid, and rays behind the figure when there is one.
Rectangle {
    id: root
    required property var c
    property var from: null        // where the rays come from: [x, y, distance]
    color: c.bg
    Image {
        y: -100
        width: parent.width; height: parent.height + 100
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
        opacity: 0.75
        source: `data:image/svg+xml;utf8,<svg xmlns="http://www.w3.org/2000/svg" width="160" height="160"><path d="M32.500 0V160M64.5 0V160M96.5 0V160M128.5 0V160M0 32.500H160M0 64.5H160M0 96.5H160M0 128.5H160" stroke="${root.c.grid}" stroke-width="1"/><path d="M1 0V160M0 1H160" stroke="${root.c.grid}" stroke-width="2"/></svg>`.replace(/#/g, "%23")
    }
    Loader {
        active: !!root.from
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "transparent"; fillColor: root.c.burst; PathSvg { path: Words.burst(root.from[0], root.from[1], root.from[2], 2600) } }
        }
    }
}
