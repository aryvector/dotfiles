import QtQuick
import Quickshell
import qs.core

// The moon as a clock: marks around its rim and two splinters of ice for the hands. On this desktop the moon is the one in the
// picture and only marks and hands are drawn; anywhere else it brings a moon of its own.
Item {
    id: root
    required property var t
    property bool own: true               // a moon of its own
    property real r: 472                  // its radius
    property var gap: [0, 0]              // from which minute to which something stands in front of the rim: no marks there
    readonly property real mid: r + 20
    implicitWidth: 2 * mid
    implicitHeight: 2 * mid
    transformOrigin: Item.TopLeft

    // Whole pixels of the drawing, two of the screen each, as all that is drawn here.
    function page(size, body) { return `data:image/svg+xml,` + encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='${size}' height='${size}' shape-rendering='crispEdges'>${body}</svg>`) }
    readonly property int half: Math.round(mid / 2)
    readonly property string marks: {
        let all = "";
        for (let i = 0; i < 60; i++) {
            if (gap[1] > gap[0] && i >= gap[0] && i <= gap[1]) continue;
            const a = i * Math.PI / 30, x = Math.round(half + Math.sin(a) * r / 2), y = Math.round(half - Math.cos(a) * r / 2), n = i % 5 ? 2 : 4;
            // a diamond of whole pixels, and the dark line around it
            for (const [m, ink] of [[n + 1, "#17245a"], [n, "#ffffff"]]) for (let k = -m; k <= m; k++) all += `<path d='M${x - (m - Math.abs(k))} ${y + k}h${2 * (m - Math.abs(k)) + 1}v1h-${2 * (m - Math.abs(k)) + 1}z' fill='${ink}'/>`;
        }
        return all;
    }
    function hand(minutes, l, b, one, two) {
        const a = minutes * Math.PI / 30, s = Math.sin(a), c = Math.cos(a), P = (u, v) => `${(half + s * u + c * v).toFixed(1)} ${(half - c * u + s * v).toFixed(1)}`;
        const tip = P(l, 0), side = P(l * .22, b), other = P(l * .22, -b), end = P(-l * .16, 0);
        return `<path d='M${tip}L${side}L${end}Z' fill='${one}'/><path d='M${tip}L${other}L${end}Z' fill='${two}'/><path d='M${tip}L${side}L${end}L${other}Z' fill='none' stroke='#17245a' stroke-width='2'/>`;
    }
    readonly property int now: clock.date.getHours() % 12 * 60 + clock.date.getMinutes()
    component Sheet: Image { anchors.fill: parent; sourceSize: Qt.size(2 * root.half, 2 * root.half); smooth: false; cache: false }

    Art { visible: root.own; anchors.centerIn: parent; name: root.own ? "moon" : ""; size: root.r / 236 }
    Sheet { source: root.page(2 * root.half, root.marks) }
    Sheet {
        readonly property real k: root.r / 472
        source: root.page(2 * root.half, root.hand(root.now / 12, 120 * k, 15 * k, "#ffffff", "#86c3f5") + root.hand(root.now % 60, 196 * k, 12 * k, "#bfe0ff", "#ffffff")
            + `<path d='M${root.half - 4} ${root.half - 4}h8v8h-8z' fill='#ff5f8f' stroke='#17245a' stroke-width='2'/>`)
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
