import QtQuick
import QtQuick.Shapes

// A strip of washi tape: stripes, and ends that were torn off.
Shape {
    id: root
    property color color
    property color stripe: Qt.lighter(color, 1.16)
    height: 34
    opacity: 0.94
    preferredRendererType: Shape.CurveRenderer
    readonly property string torn: {
        const w = width, h = height, a = Math.min(18, w * 0.05);
        return `M0 0L${a} ${.18 * h}L0 ${.36 * h}L${a} ${.54 * h}L0 ${.72 * h}L${a} ${h}L${w - a} ${h}L${w} ${.82 * h}L${w - a} ${.64 * h}L${w} ${.46 * h}L${w - a} ${.28 * h}L${w} 0Z`;
    }
    readonly property string stripes: {
        const a = Math.min(18, width * 0.05), end = width - a, all = [];
        for (let x = a; x + height + 17 < end; x += 34) all.push(`M${x} ${height}L${x + height} 0H${x + height + 17}L${x + 17} ${height}Z`);
        return all.join("");
    }
    ShapePath { strokeColor: "transparent"; fillColor: root.color; PathSvg { path: root.torn } }
    ShapePath { strokeColor: "transparent"; fillColor: root.stripe; PathSvg { path: root.stripes } }
}
