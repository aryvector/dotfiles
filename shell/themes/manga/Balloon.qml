import QtQuick
import QtQuick.Shapes

// A speech balloon in this size, with its tail at `tip`. The rounder it is, the less text fits: 2 is an ellipse, 5 nearly a box.
Shape {
    id: root
    required property var s
    property real round: 2
    property var tip: null         // where the tail points, null for no tail
    property var from: null        // where the tail leaves the balloon: on the way to this point, or else to the tip
    property real edge: 5
    property color fill: s.paper
    property color ink: s.black
    preferredRendererType: Shape.CurveRenderer

    readonly property var line: {
        const a = width / 2, b = height / 2, out = [];
        const at = angle => {
            const co = Math.cos(angle), si = Math.sin(angle);
            return Qt.point(a + a * Math.sign(co) * Math.pow(Math.abs(co), 2 / round), b + b * Math.sign(si) * Math.pow(Math.abs(si), 2 / round));
        };
        const steps = 96, way = from ?? tip, toward = tip ? Math.atan2((way.y - b) / b, (way.x - a) / a) : 0, half = tip ? 0.17 : 0;
        for (let i = 0; i < (tip ? steps + 1 : steps); i++) out.push(at(toward + half + (2 * Math.PI - 2 * half) * i / steps));
        if (tip) out.push(Qt.point(tip.x, tip.y));
        out.push(out[0]);
        return out;
    }
    ShapePath {
        fillColor: root.fill
        strokeColor: root.ink
        strokeWidth: 2 * root.edge
        joinStyle: ShapePath.RoundJoin
        PathPolyline { path: root.line }
    }
    ShapePath {
        fillColor: root.fill
        strokeColor: "transparent"
        strokeWidth: -1
        PathPolyline { path: root.line }
    }
}
