import QtQuick

// Halftone: one size of dots, or dots that grow toward the lower edge.
Image {
    id: root
    property color ink
    property bool grow: false
    property real most: 4          // the largest dot
    fillMode: Image.Tile
    verticalAlignment: Image.AlignBottom
    readonly property string dots: {
        const tall = grow ? Math.max(14, Math.ceil(height / 14) * 14) : 14;
        let out = `<svg xmlns='http://www.w3.org/2000/svg' width='14' height='${tall}' fill='%23${String(ink).slice(-6)}'>`;
        for (let y = 0; y <= tall; y += 7) {
            const r = (grow ? most * y / tall : most).toFixed(2);
            for (const x of y / 7 % 2 ? [7] : [0, 14]) out += `<circle cx='${x}' cy='${y}' r='${r}'/>`;
        }
        return out + "</svg>";
    }
    source: height > 0 ? "data:image/svg+xml," + dots : ""
}
