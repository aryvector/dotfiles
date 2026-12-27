import QtQuick
import "room.js" as Room

// The room without its picture: she has gone out, her headphones hang where she stood. Drawn once, in the units of the page.
Canvas {
    id: root
    required property var s
    required property var plan          // Room.plan
    readonly property bool day: s.bg !== s.black
    width: Math.max(2560, plan.W); height: Math.max(1440, plan.H)
    x: (2560 - width) / 2
    onSChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), black = "#0a0a0a", white = root.s.sheet, D = Room.RAD;
        const line = (r1, a1, r2, a2) => { const p = Room.at(r1, a1), q = Room.at(r2, a2); c.moveTo(p[0], p[1]); c.lineTo(q[0], q[1]) };
        const ring = r => { for (let a = -30; a <= 30; a++) { const p = Room.at(r, a); if (a > -30) c.lineTo(p[0], p[1]); else c.moveTo(p[0], p[1]) } };
        let seed = 7;
        const some = () => (seed = seed * 16807 % 2147483647) / 2147483647;
        c.reset();
        c.translate(-root.x, 0);
        // the wall
        c.fillStyle = root.day ? "#8d8a83" : "#1b1b1a";
        c.fillRect(root.x, 0, root.width, root.height);
        // what was pinned to it
        c.lineWidth = 4;
        for (let i = 0; i < 74; i++) {
            const a = -22 + 44 * some(), p = Room.at(3730 + 500 * some(), a), w = 70 + 90 * some(), h = 80 + 90 * some();
            c.save();
            c.translate(p[0], p[1]);
            c.rotate((-a + 16 * (some() - 0.5)) * D);
            c.fillStyle = i % 5 === 0 ? black : root.day ? white : ["#3a3937", "#55534f", "#2b2a29"][i % 3];
            c.strokeStyle = black;
            c.fillRect(-w / 2, 0, w, h);
            c.strokeRect(-w / 2, 0, w, h);
            c.fillStyle = i % 5 === 0 ? root.day ? "#8d8a83" : "#55534f" : black;
            for (let y = 16; y < h - 12; y += 13) c.fillRect(-w / 2 + 12, y, (w - 24) * (0.5 + 0.5 * some()), 3);
            c.restore();
        }
        // the floor: boards that run away from the wall
        c.beginPath();
        ring(4290);
        c.lineTo(root.x + root.width, root.height); c.lineTo(root.x, root.height); c.closePath();
        c.fillStyle = white;
        c.fill();
        c.strokeStyle = black;
        c.lineWidth = 9;
        c.beginPath(); ring(4290); ring(4314); c.stroke();
        c.lineWidth = 4;
        c.beginPath();
        for (let a = -29; a < 30; a += 1.55) line(4314, a, 7200, a * 0.94);
        for (let i = 0; i < 40; i++) { const a = -29 + 1.55 * Math.floor(38 * some()), r = 4400 + 1500 * some(), k = a * (1 - 0.06 * (r - 4314) / 2886); line(r, k, r, k + 1.5) }
        c.stroke();
        // the light falls on the middle; the corners go under in screentone
        const X = Room.X, Y = 760, far = Math.max(root.width, root.height);
        c.fillStyle = black;
        for (let y = 0, row = 0; y < root.height + 9; y += 9, row++) {
            c.beginPath();
            for (let x = root.x + row % 2 * 9; x < root.x + root.width + 9; x += 18) {
                const away = Math.hypot((x - X) / 1150, (y - Y) / (root.plan.tall ? 1500 : 850)) - 0.72, size = Math.min(13, away * 20);
                if (size > 0.8) { c.moveTo(x + size, y); c.arc(x, y, size, 0, 2 * Math.PI) }
            }
            c.fill();
        }
        // the headphones on their cable
        const H = Room.X - 62;      // the middle of what the time leaves free
        const shape = (thick, colour, draw) => { c.beginPath(); draw(); c.lineWidth = thick; c.strokeStyle = colour; c.stroke() };
        const band = () => c.arc(H, 640, 204, Math.PI * 1.02, Math.PI * 1.98);
        const cable = () => { c.moveTo(H, 72); c.lineTo(H, 436) };
        const cord = () => { c.moveTo(H - 210, 860); c.bezierCurveTo(H - 250, 1130, H + 110, 1010, H + 70, 1200); c.bezierCurveTo(H + 30, 1330, H + 310, 1290, H + 290, 1440) };
        c.lineCap = "round";
        shape(18, black, cable); shape(6, white, cable);
        shape(20, black, cord);
        shape(84, black, band); shape(56, root.s.acc, band); shape(12, black, band);
        for (const side of [-1, 1]) {
            c.save();
            c.translate(H + side * 212, 752);
            c.scale(0.86, 0.86);
            c.rotate(-side * 0.1);
            const cup = (w, h, colour) => { c.fillStyle = colour; c.beginPath(); c.ellipse(-w / 2, -h / 2, w, h); c.fill() };
            cup(212, 292, black); cup(184, 264, white); cup(150, 226, black); cup(118, 190, root.s.acc); cup(52, 84, black);
            c.restore();
        }
    }
}
