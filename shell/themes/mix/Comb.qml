import QtQuick

// The edge of something that moved between the two fields of a frame: every second line sticks out. Drawn once.
Canvas {
    id: root
    property color ink
    property bool toLeft: false     // the teeth point to the left
    property int seed: 7
    onInkChanged: requestPaint()
    onPaint: {
        const p = getContext("2d");
        p.reset();
        p.fillStyle = ink;
        let s = seed;
        for (let y = 8; y < height; y += 16) {
            s = s * 16807 % 2147483647;
            const w = width * (0.55 + 0.45 * Math.sin(y / 170 + seed)) * (0.7 + 0.3 * s / 2147483647);
            p.fillRect(toLeft ? width - w : 0, y, w, Math.min(8, height - y));
        }
    }
}
