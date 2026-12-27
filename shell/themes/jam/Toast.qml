import QtQuick
import QtQuick.Shapes
import "words.js" as Words

// Bread: a slice with two bumps, or with `square` one with soft corners. The crumb is a tile without seams.
Item {
    id: root
    required property var t
    required property var c
    property bool light: false
    property bool square: false
    property bool casts: true
    property int seed: 8
    property color edge: c.line
    default property alias content: inside.data
    readonly property var points: square ? Words.wob(width, height, 90, 5, seed) : Words.slice(width, height)
    readonly property string cut: Words.line(points)
    readonly property string crumb: Words.line(square ? Words.wob(width - 36, height - 36, 76, 5, seed + 1).map(([x, y]) => [x + 18, y + 18]) : Words.inner(points, width, height, 21))
    Image { id: tile; visible: false; source: root.t.dir + (root.light ? "art/toast.jpg" : "art/toast-night.jpg"); width: 1024; height: 512; asynchronous: false }
    ShaderEffectSource { id: face; sourceItem: tile; wrapMode: ShaderEffectSource.Repeat; live: false; visible: false; width: 1024; height: 512; Connections { target: tile; function onStatusChanged() { face.scheduleUpdate() } } }
    Shape {
        visible: root.casts
        x: 8; y: 15
        width: root.width; height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: root.c.cast; PathSvg { path: root.cut } }
    }
    Shape {
        width: root.width; height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: root.edge; strokeWidth: 6; joinStyle: ShapePath.RoundJoin; fillColor: root.c.crust; PathSvg { path: root.cut } }
        ShapePath { strokeColor: root.c.glow; strokeWidth: 5; fillColor: root.c.toast; fillItem: face; PathSvg { path: root.crumb } }
    }
    Item { id: inside; anchors.fill: parent }
}
