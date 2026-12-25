import QtQuick

// The page without a picture: the name of the theme, held between two fields. By night it combs like a paused tape, by
// day it is ruled like a print. Drawn once.
Canvas {
    id: root
    required property var t
    required property var c
    property bool tape: true
    property real size: Math.min(width * 0.62, height * 0.52)
    property var word: [["コ", 0.42, 0.47], ["マ", 0.58, 0.94]]      // each letter, and where the middle of its foot stands
    onCChanged: requestPaint()
    onTapeChanged: requestPaint()
    onPaint: {
        const p = getContext("2d");
        p.reset();
        p.fillStyle = c.bg;
        p.fillRect(0, 0, width, height);
        p.font = `900 ${Math.round(size)}px "Noto Serif CJK JP"`;
        p.textAlign = "center";
        const print = (dx, ink) => { p.fillStyle = ink; for (const [letter, x, y] of word) p.fillText(letter, width * x + dx, height * y) };
        const rows = (first, tall, step, draw) => {
            p.save();
            p.beginPath();
            for (let y = first; y < height; y += step) p.rect(0, y, width, tall);
            p.clip();
            draw();
            p.restore();
        };
        if (!tape) return rows(0, 5, 8, () => print(0, c.fg));
        rows(0, 7, 16, () => print(0, c.fg));                                       // one dark line in every frame
        rows(8, 8, 16, () => { print(0, c.acc); print(30, c.fg) });                  // what the second field left behind is red
        // Wear: dry strokes along the lines.
        let s = 214;
        const next = () => (s = s * 16807 % 2147483647) / 2147483647;
        for (let i = 0; i < 260; i++) {
            const y = Math.floor(next() * height / 4) * 4, long = 20 + 180 * next() * next();
            p.globalAlpha = 0.15 + 0.5 * next();
            p.fillStyle = next() < 0.75 ? c.fg : c.bg;
            p.fillRect(next() * width, y, long, 1 + next());
        }
    }
}
