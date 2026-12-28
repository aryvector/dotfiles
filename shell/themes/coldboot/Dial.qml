import QtQuick
import Quickshell

// The clock of a picture without a moon: a small window, as xclock was.
Win {
    id: root
    title: "xclock"
    width: 300; height: 348
    Field {
        id: field
        c: root.c
        x: 2; y: 6
        width: root.width - 24; height: width
        Image {
            readonly property int n: Math.floor((field.width - 8) / 2)
            readonly property real m: n / 2
            readonly property int now: clock.date.getHours() % 12 * 60 + clock.date.getMinutes()
            function at(minutes, far, b = 0) { const a = minutes * Math.PI / 30, s = Math.sin(a), c = Math.cos(a); return `${(m + s * far + c * b).toFixed(1)} ${(m - c * far + s * b).toFixed(1)}` }
            function hand(minutes, l, b, ink) { return `<path d='M${at(minutes, l)}L${at(minutes, -b * 1.5, b)}L${at(minutes, -b * 1.5, -b)}Z' fill='${ink}' stroke='${root.c.fg}'/>` }
            anchors.fill: parent
            smooth: false; cache: false
            sourceSize: Qt.size(n, n)
            source: "data:image/svg+xml," + encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='${n}' height='${n}' shape-rendering='crispEdges'>`
                + Array.from({ length: 60 }, (_, i) => `<path d='M${at(i, m * (i % 5 ? .92 : .84))}L${at(i, m * .97)}' stroke='${root.c.fg}' stroke-width='${i % 5 ? 1 : 2}'/>`).join("")
                + hand(now / 12, m * .52, 5, root.c.fg) + hand(now % 60, m * .8, 4, root.c.acc) + "</svg>")
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
