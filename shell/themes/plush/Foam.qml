import QtQuick
import QtQuick.Shapes

// The foam along the top edge, as wide as its place.
Shape {
    id: foam
    required property var c
    height: 100
    preferredRendererType: Shape.CurveRenderer
    function edge(down) {
        const n = Math.max(1, Math.round(width / 80)), s = width / n;
        let d = `M0 0H${width}V${66 + down}`;
        for (let i = 0; i < n; i++) { const x = width - i * s; d += `C${x - s / 4} ${88 + down} ${x - 3 * s / 4} ${88 + down} ${x - s} ${66 + down}`; }
        return d + "z";
    }
    ShapePath { strokeColor: "transparent"; fillColor: Qt.alpha(foam.c.drop, 0.28); PathSvg { path: foam.edge(8) } }
    ShapePath { strokeColor: foam.c.line; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; fillColor: foam.c.foam; PathSvg { path: foam.edge(0) } }
}
