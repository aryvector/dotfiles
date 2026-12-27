.pragma library
// The drawing kit: slabs, cuts, claws, cord, folded paper, block figures and the sword. Every function draws on a Canvas context `c`,
// in units of 1/1440 of the screen height. Points are [[x, y], ...].
const C = { black: "#080607", ink: "#131112", ink2: "#1d1a1b", graph: "#3a393a", graph2: "#565557", red: "#f9523a", red2: "#c92a14", red3: "#861608", red4: "#450b05", white: "#fdfcf8", paper: "#e9e8ea",
    teal: "#3d7078", teal2: "#28505a", teal3: "#17333b", sea: "#2bdcd2", gold: "#f3bf5f", gold2: "#a8762c", acid: "#c6ff00" };
const HOT = { a: "#ffb52e", b: "#ffe08a", c: "#fffbe6" }, SEAS = ["#0d5f63", "#17a39f", C.sea], REDS = [C.red3, C.red2, C.red];

// ---- chance that is the same every time
let seed = 7;
function start(n) { seed = n }
function chance() { return (seed = (seed * 16807) % 2147483647) / 2147483647 }

// ---- the simplest things
function trace(c, pts) { pts.forEach((p, i) => i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1])); c.closePath() }
// ink: the colour of an edge, w wide. under: the edge lies below the fill, so only its outer half shows.
function finish(c, fill, ink, w, under) {
    if (ink) { c.strokeStyle = ink; c.lineWidth = w; c.lineJoin = "round" }
    if (ink && under) c.stroke();
    if (fill) { c.fillStyle = fill; c.fill() }
    if (ink && !under) c.stroke();
}
function poly(c, pts, fill, ink, w, under) { c.beginPath(); trace(c, pts); finish(c, fill, ink, w, under) }
function path(c, d, fill, ink, w, under) { c.beginPath(); c.path = d; finish(c, fill, ink, w, under) }
function line(c, pts, ink, w) { c.beginPath(); pts.forEach((p, i) => i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1])); c.strokeStyle = ink; c.lineWidth = w; c.lineJoin = "miter"; c.stroke() }
function dashes(c, x1, y1, x2, y2, ink, w) {
    const L = Math.hypot(x2 - x1, y2 - y1), ux = (x2 - x1) / L, uy = (y2 - y1) / L;
    c.beginPath();
    for (let s = 0; s < L; s += 18) { const e = Math.min(L, s + 11); c.moveTo(x1 + ux * s, y1 + uy * s); c.lineTo(x1 + ux * e, y1 + uy * e) }
    c.strokeStyle = ink; c.lineWidth = w; c.stroke();
}
function within(c, pts, draw) { c.save(); c.beginPath(); trace(c, pts); c.clip(); draw(); c.restore() }
function faint(c, alpha, draw) { c.save(); c.globalAlpha = alpha; draw(); c.restore() }

// ---- strokes and claws
// A blade: thick at 1, a point at 2.
function blade(c, x1, y1, x2, y2, w, bend, fill) {
    const dx = x2 - x1, dy = y2 - y1, L = Math.hypot(dx, dy), nx = -dy / L, ny = dx / L, mx = (x1 + x2) / 2 + nx * bend, my = (y1 + y2) / 2 + ny * bend;
    c.beginPath();
    c.moveTo(x1 + nx * w / 2, y1 + ny * w / 2);
    c.quadraticCurveTo(mx + nx * w * .42, my + ny * w * .42, x2, y2);
    c.quadraticCurveTo(mx - nx * w * .3, my - ny * w * .3, x1 - nx * w / 2, y1 - ny * w / 2);
    c.closePath(); c.fillStyle = fill; c.fill();
}
// Three flat tones and an ink edge.
function claw(c, x1, y1, x2, y2, w, bend, tones) {
    const [a, b, d] = tones ?? REDS;
    blade(c, x1, y1, x2 + (x2 - x1) * .012, y2 + (y2 - y1) * .012, w + 7, bend, C.black);
    blade(c, x1, y1, x2, y2, w, bend, a);
    blade(c, x1, y1, x1 + (x2 - x1) * .9, y1 + (y2 - y1) * .9 + w * .05, w * .62, bend * .92, b);
    blade(c, x1 + (x2 - x1) * .18, y1 + (y2 - y1) * .18, x2, y2, w * .2, bend * .82, d);
}
// Thin marks of a dry brush.
function dry(c, x, y, w, h, fill, n, turn) {
    c.save();
    if (turn) { c.translate(x + w / 2, y + h / 2); c.rotate(turn * Math.PI / 180); c.translate(-x - w / 2, -y - h / 2) }
    for (let i = 0; i < n; i++) { const a = x + chance() * w, b = y + chance() * h, l = (.1 + chance() * .4) * w, t = 1 + chance() * 3.2; poly(c, [[a, b], [a + l * .4, b - t], [a + l, b - t * .2], [a + l * .5, b + t * .5]], fill) }
    c.restore();
}
// A cut with a point at both ends.
function slash(c, x1, y1, x2, y2, t) {
    const L = Math.hypot(x2 - x1, y2 - y1), u = [(x2 - x1) / L, (y2 - y1) / L], q = (a, b) => [x1 + u[0] * L * a - u[1] * b, y1 + u[1] * L * a + u[0] * b];
    poly(c, [q(0, 0), q(.3, -t * .42), q(.62, -t * .5), q(1, 0), q(.7, t * .38), q(.35, t * .3)], C.red2, C.black, 7, true);
    poly(c, [q(0, 0), q(.3, -t * .42), q(.62, -t * .5), q(1, 0), q(.6, -t * .08)], C.red);
}
// One stroke of a flat brush: slanted start, dry end.
function brush(c, x1, y1, x2, y2, t, tones) {
    const L = Math.hypot(x2 - x1, y2 - y1), [a, b, d] = tones ?? REDS;
    c.save(); c.translate(x1, y1); c.rotate(Math.atan2(y2 - y1, x2 - x1));
    poly(c, [[0, -t * .2], [t * 1.5, -t * .55], [L * .7, -t * .42], [L, 0], [L * .72, t * .34], [t * .8, t * .5]], a);
    poly(c, [[t * .8, -t * .2], [t * 1.6, -t * .5], [L * .66, -t * .4], [L * .93, -t * .04], [L * .6, t * .1], [t * 1.1, t * .2]], b);
    poly(c, [[t * 3, -t * .34], [L * .5, -t * .32], [L * .62, -t * .2], [t * 4, -t * .1]], d);
    poly(c, [[L * .8, t * .3], [L * .9, t * .18], [L * .97, t * .3]], a);
    poly(c, [[L * .55, t * .48], [L * .68, t * .42], [L * .74, t * .52]], a);
    c.restore();
}
// Four strokes round a window, each runs past its corner.
function strokes(c, x, y, w, h, t) {
    const g = t * .65;
    brush(c, x - 24, y - g, x + w + 20, y - g, t);
    brush(c, x + w + g, y - 24, x + w + g, y + h + 18, t);
    brush(c, x + w + 24, y + h + g, x - 18, y + h + g, t, SEAS);
    brush(c, x - g, y + h + 24, x - g, y - 16, t, SEAS);
}

// ---- slabs
// A plate of lacquer: ink edge, inner line, a light along the top. o: fill, line ("" for none), hi (points), hic, tone (what is painted on it)
function slab(c, pts, o) {
    const xs = pts.map(p => p[0]), ys = pts.map(p => p[1]), cx = xs.reduce((a, b) => a + b) / pts.length, cy = ys.reduce((a, b) => a + b) / pts.length, W = Math.max(...xs) - Math.min(...xs), H = Math.max(...ys) - Math.min(...ys);
    poly(c, pts, o.fill, C.black, o.ew ?? 8, true);
    if (o.tone) within(c, pts, o.tone);
    if (o.line) poly(c, pts.map(([x, y]) => [x + (cx - x) / (W / 2) * 9, y + (cy - y) / (H / 2) * 9]), "", o.line, 1.6);
    if (o.hi) line(c, o.hi, o.hic, 2.6);
}
// A sheet that lies over everything: black, then the red line.
function sheet(c, pts, fill, tone) {
    poly(c, pts, C.black, C.black, 16);
    poly(c, pts, fill, C.red, 4);
    if (tone) within(c, pts, tone);
    poly(c, pts, "", C.red, 4);
}
function rivet(c, x, y, r) {
    for (const [q, f] of [[r + 2, C.black], [r, "#8b888b"]]) { c.beginPath(); c.arc(x, y, q, 0, 7); c.fillStyle = f; c.fill() }
    c.beginPath(); c.arc(x, y, r * .6, 3.4, 4.9); c.strokeStyle = "#e9e6e6"; c.lineWidth = r * .35; c.stroke();
}

// ---- cord and folded paper
// A twisted cord along a curve through a and d, bent towards b.
function cord(c, a, b, d, t, tones) {
    const at = u => [(1 - u) ** 2 * a[0] + 2 * u * (1 - u) * b[0] + u * u * d[0], (1 - u) ** 2 * a[1] + 2 * u * (1 - u) * b[1] + u * u * d[1]];
    let L = 0, p = at(0);
    for (let i = 1; i <= 60; i++) { const q = at(i / 60); L += Math.hypot(q[0] - p[0], q[1] - p[1]); p = q }
    const n = Math.max(1, Math.round(L / (t * .92))), [k1, k2, k3] = tones ?? ["#e8401f", "#a81f0b", "#ff8a5a"];
    for (let i = 0; i < n; i++) {
        const u = (i + .5) / n, [x, y] = at(u), [x2, y2] = at(Math.min(1, u + .004)), [x0, y0] = at(Math.max(0, u - .004));
        c.save(); c.translate(x, y); c.rotate(Math.atan2(y2 - y0, x2 - x0)); c.scale(t, t);
        c.beginPath(); c.moveTo(-.62, .5); c.bezierCurveTo(-.7, -.1, -.1, -.62, .62, -.5); c.bezierCurveTo(.7, .1, .1, .62, -.62, .5); c.closePath();
        c.fillStyle = k1; c.fill(); c.strokeStyle = "#2a0502"; c.lineWidth = .13; c.stroke();
        c.beginPath(); c.moveTo(-.42, .4); c.bezierCurveTo(-.1, .42, .42, .1, .5, -.3); c.bezierCurveTo(.2, .05, -.1, .28, -.42, .4); c.closePath(); c.fillStyle = k2; c.fill();
        c.beginPath(); c.moveTo(-.3, -.02); c.quadraticCurveTo(-.1, -.32, .26, -.38); c.strokeStyle = k3; c.lineWidth = .1; c.stroke();
        c.restore();
    }
}
// The tiles of one folded paper: n of them, w wide and h high, leaning left, then right.
function folds(x, y, w, h, n) {
    const all = [], lean = w * .3;
    for (let i = 0; i < n; i++) { const l = i % 2 ? 1 : -1; all.push([[x, y + i * h], [x + w, y + i * h], [x + w + l * lean, y + i * h + h], [x + l * lean, y + i * h + h]]); x += l * lean }
    return all;
}
function shide(c, x, y, w, h, n, tones, shade) {
    const all = folds(x, y, w, h, n), f = tones ?? ["#fbfaf8", "#d6d5dc"];
    for (const t of all) poly(c, t, "#1a1718", "#1a1718", 5);
    all.forEach((t, i) => {
        poly(c, t, f[i % 2]);
        faint(c, .55, () => poly(c, [t[0], t[1], [t[1][0] + (t[2][0] - t[1][0]) * .16, t[1][1] + (t[2][1] - t[1][1]) * .16], [t[0][0] + (t[3][0] - t[0][0]) * .1, t[0][1] + (t[3][1] - t[0][1]) * .1]], shade ?? "#b9b8c4"));
    });
}

// ---- block figures: slabs of 100 x 200 with the cuts of a sword
const GLYPHS = {
    0: [[[0, 0], [100, 0], [100, 200], [0, 200]], [[42, 44], [58, 36], [58, 158], [42, 166]]],
    1: [[[8, 30], [30, 0], [78, 0], [78, 156], [100, 156], [100, 200], [6, 200], [6, 156], [28, 156], [28, 48], [8, 52]]],
    2: [[[0, 0], [100, 0], [100, 118], [50, 134], [50, 154], [100, 146], [100, 200], [0, 200], [0, 104], [52, 84], [52, 64], [0, 80]]],
    3: [[[0, 0], [100, 0], [100, 88], [88, 99], [100, 110], [100, 200], [0, 200], [0, 132], [46, 124], [46, 156], [52, 154], [52, 118], [20, 118], [20, 82], [52, 82], [52, 44], [46, 46], [46, 66], [0, 72]]],
    4: [[[0, 0], [40, 0], [40, 106], [56, 110], [56, 0], [100, 0], [100, 200], [56, 200], [56, 152], [0, 146]]],
    5: [[[0, 0], [100, 0], [100, 46], [48, 54], [48, 74], [100, 68], [100, 200], [0, 200], [0, 136], [52, 128], [52, 106], [0, 114]]],
    6: [[[0, 0], [100, 0], [100, 60], [48, 70], [48, 88], [100, 80], [100, 200], [0, 200]], [[43, 122], [58, 118], [58, 156], [43, 160]]],
    7: [[[0, 0], [100, 0], [100, 62], [72, 200], [20, 200], [49, 66], [0, 84]]],
    8: [[[0, 0], [100, 0], [100, 86], [92, 98], [100, 110], [100, 200], [0, 200], [0, 110], [8, 98], [0, 86]], [[43, 40], [57, 36], [57, 76], [43, 80]], [[43, 118], [57, 114], [57, 156], [43, 160]]],
    9: [[[0, 0], [100, 0], [100, 200], [0, 200], [0, 140], [52, 130], [52, 112], [0, 120]], [[43, 42], [58, 38], [58, 78], [43, 82]]],
    "°": [[[0, 0], [56, 0], [56, 60], [0, 60]], [[21, 20], [35, 18], [35, 40], [21, 42]]],
    "-": [[[0, 84], [70, 76], [70, 116], [0, 122]]],
};
const WIDE = { "°": 60, "-": 74 };
// All figures of s as closed lines, and how wide they are.
function glyphs(s, x, y, h, stretch, gap) {
    const k = h / 200, kx = k * (stretch ?? 1), all = [], from = x;
    for (const sign of String(s)) { for (const part of GLYPHS[sign] ?? []) all.push(part.map(([a, b]) => [x + a * kx, y + b * k])); x += (WIDE[sign] ?? 100) * kx + (gap ?? 10) * k }
    return { all, w: x - (gap ?? 10) * k - from };
}
function figures(c, all) { c.beginPath(); c.fillRule = 0; for (const part of all) trace(c, part) }
function number(c, s, x, y, h, fill, stretch) { figures(c, glyphs(s, x, y, h, stretch).all); finish(c, fill, fill, h * .018) }

// ---- the time: slabs, white hot where the hour stands, cut by the sword
// o: x, y, h, sx, gap, cut [x, y, degrees], shift, heat 0 to 1, cutgap, cols { cold, mid, hot, scr }, bg, over(c), cracks
function time(c, s, o) {
    const g = glyphs(s, o.x, o.y, o.h, o.sx, o.gap), hx = o.x + g.w * o.heat, hw = g.w * .17, turn = o.cut[2] * Math.PI / 180, ux = Math.cos(turn), uy = Math.sin(turn), far = 4000, [cx, cy] = o.cut, gap = o.cutgap ?? 5;
    const heat = c.createLinearGradient(hx - hw, o.y, hx + hw * 1.05, o.y + hw * 2.05 * .34);
    for (const [at, tone] of [[0, "cold"], [.12, "cold"], [.2, "mid"], [.25, "hot"], [.75, "hot"], [.8, "mid"], [.88, "cold"], [1, "cold"]]) heat.addColorStop(at, o.cols[tone]);
    const marks = Array.from({ length: 14 }, () => { const x = o.x + chance() * g.w, y = o.y + chance() * o.h, l = 90 + chance() * 260, r = (chance() > .5 ? -.32 : .9) + chance() * .3; return [x, y, x + Math.cos(r) * l, y + Math.sin(r) * l, 4 + chance() * 12, chance() * 26 - 13, .18 + chance() * .3] });
    for (const side of [-1, 1]) {
        const nx = -uy * side, ny = ux * side;
        c.save();
        if (side > 0) c.translate(ux * (o.shift ?? 0), uy * (o.shift ?? 0));
        c.beginPath();
        trace(c, [[cx - ux * far + nx * gap, cy - uy * far + ny * gap], [cx + ux * far + nx * gap, cy + uy * far + ny * gap], [cx + ux * far + nx * far, cy + uy * far + ny * far], [cx - ux * far + nx * far, cy - uy * far + ny * far]]);
        c.clip();
        if (o.edge) { figures(c, g.all); finish(c, "", o.edge, 26) }
        figures(c, g.all); finish(c, heat, heat, o.h * .012);
        c.save(); figures(c, g.all); c.clip();
        for (const [x1, y1, x2, y2, w, bend, alpha] of marks) faint(c, alpha, () => blade(c, x1, y1, x2, y2, w, bend, o.cols.scr));
        if (o.over) o.over(c);
        c.restore();
        for (const [x, y, l, r, w] of o.cracks ?? []) blade(c, x, y, x + Math.cos(r) * l, y + Math.sin(r) * l, w, 6, o.bg);
        c.save(); figures(c, g.all); c.clip();
        line(c, [[cx - ux * far + nx * gap, cy - uy * far + ny * gap], [cx + ux * far + nx * gap, cy + uy * far + ny * gap]], "#fff3d6", 7);
        c.restore();
        c.restore();
    }
    return g.w;
}
const TIME = { cold: C.red, mid: "#ffd98a", hot: C.white, scr: "#c62f18" }, DAY = { cold: C.red, mid: "#ffa227", hot: "#ffcf4a", scr: "#c62f18" };

// ---- signs, 24 x 24, solid with one cut
const SIGNS = {
    wifi: "M12 20.5L8.4 16.4A5.2 5.2 0 0 1 15.6 16.4ZM5.9 13.7L3.9 11.4A11.8 11.8 0 0 1 20.1 11.4L18.1 13.7A8.8 8.8 0 0 0 5.9 13.7ZM1.8 9L0 6.9A17.6 17.6 0 0 1 24 6.9L22.2 9A14.8 14.8 0 0 0 1.8 9Z",
    cable: "M9 1H15V7H9ZM11 7H13V11H20V17H23V23H16V17H18V13H6V17H8V23H1V17H4V11H11Z",
    vol: "M2 8.5H6.5L12.5 3V21L6.5 15.5H2ZM15 8.2L17 6.4A8 8 0 0 1 17 17.6L15 15.8A5.2 5.2 0 0 0 15 8.2ZM18.6 4.6L20.4 3A13 13 0 0 1 20.4 21L18.6 19.4A10.4 10.4 0 0 0 18.6 4.6Z",
    mute: "M2 8.5H6.5L12.5 3V21L6.5 15.5H2ZM15 9L16.6 7.4L19 9.900L21.400 7.400L23 9L20.600 11.500L23 14L21.400 15.600L19 13.100L16.600 15.600L15 14L17.400 11.500Z",
    vol1: "M2 8.5H6.5L12.5 3V21L6.5 15.5H2ZM15 8.2L17 6.4A8 8 0 0 1 17 17.6L15 15.8A5.2 5.2 0 0 0 15 8.2Z", vol0: "M2 8.5H6.5L12.5 3V21L6.5 15.5H2Z",
    vpnoff: "M12 1L21 4.5V11C21 17 17 21 12 23C7 21 3 17 3 11V4.5ZM12 4.2L6 6.5V11C6 15 8.5 18 12 19.8C15.5 18 18 15 18 11V6.5Z",
    vpnbad: "M12 1L21 4.5V11C21 17 17 21 12 23C7 21 3 17 3 11V4.5ZM12 4.2L6 6.5V11C6 15 8.5 18 12 19.8C15.5 18 18 15 18 11V6.5ZM10.5 7H13.500V12.500H10.500ZM10.500 14H13.500V16.500H10.500Z",
    battery: "M0 6H20V9H23V15H20V18H0ZM2.500 8.500V15.500H17.500V8.500Z", bolt: "M14 1L4 14H11L9 23L20 9H13Z",
    bell: "M12 1.5L14 3.6C17.5 4.6 19 7.4 19 11V15L21.5 18.5H2.5L5 15V11C5 7.4 6.5 4.6 10 3.6ZM9 20H15L12 23Z",
    vpn: "M12 1L21 4.5V11C21 17 17 21 12 23C7 21 3 17 3 11V4.5ZM12 6.5A3 3 0 0 0 10.5 12L9.5 17H14.5L13.5 12A3 3 0 0 0 12 6.5Z",
    moon: "M14 2A10 10 0 1 0 22 15A8.5 8.5 0 0 1 14 2Z",
    play: "M5 2L21 12L5 22Z", pause: "M4 3H10V21H4ZM14 3H20V21H14Z", next: "M2 4L12 12L2 20ZM13 4L20 10V4H23V20H20V14L13 20Z", prev: "M22 4L12 12L22 20ZM11 4L4 10V4H1V20H4V14L11 20Z",
    x: "M3 5.5L5.5 3L12 9.5L18.5 3L21 5.5L14.5 12L21 18.5L18.5 21L12 14.5L5.5 21L3 18.5L9.5 12Z",
    tick: "M2 12.500L5 9.500L9.500 14L19.500 4L22.500 7L9.500 20Z", more: "M2 7L5 4.500L12 11.500L19 4.500L22 7L12 17Z", go: "M7 2L17 12L7 22L4.500 19L11.500 12L4.500 5Z",
    plus: "M10 3H14V10H21V14H14V21H10V14H3V10H10Z", pin: "M8 2H17L15.500 9L19 13V15H13.500L12 23L10.500 15H5V13L9 9Z", max: "M3 3H21V21H3ZM7 8V17H17V8Z",
    folder: "M1 4H10L12.5 7H23V21H1Z", file: "M4 1H14L20 7V23H4ZM13 3V8H18Z", search: "M10 2A8 8 0 1 0 14.9 16.3L20.5 22L22.5 20L16.8 14.4A8 8 0 0 0 10 2ZM10 5A5 5 0 1 1 10 15A5 5 0 0 1 10 5Z",
    bt: "M11 1L19 7.5L14 12L19 16.5L11 23V15L6.5 18.5L4.5 16L9.5 12L4.5 8L6.5 5.5L11 9ZM14 6V9.5L15.8 7.7ZM14 14.5V18L15.8 16.3Z",
    sun: "M12 7A5 5 0 1 0 12 17A5 5 0 0 0 12 7ZM11 0H13L12 5ZM11 24H13L12 19ZM0 11V13L5 12ZM24 11V13L19 12ZM3 4.4L4.4 3L7.2 7.2ZM21 19.6L19.6 21L16.8 16.8ZM19.6 3L21 4.4L16.8 7.2ZM4.4 21L3 19.6L7.2 16.8Z",
    cam: "M1 5H16V19H1ZM17.5 10L23 6V18L17.5 14Z", mic: "M8 2H16V13A4 4 0 0 1 8 13ZM4 11H6.5A5.5 5.5 0 0 0 17.5 11H20A8 8 0 0 1 13.5 18.9V21H17V23H7V21H10.5V18.9A8 8 0 0 1 4 11Z",
    dnd: "M12 1A11 11 0 1 0 12 23A11 11 0 0 0 12 1ZM5 10H19V14H5Z", power: "M10.5 1H13.5V12H10.5ZM7 4.5L8.5 7A7 7 0 1 0 15.5 7L17 4.5A10 10 0 1 1 7 4.5Z", lock: "M4 10H6V7A6 6 0 0 1 18 7V10H20V22H4ZM9 10H15V7A3 3 0 0 0 9 7Z",
    clock: "M12 1A11 11 0 1 0 12 23A11 11 0 0 0 12 1ZM10.5 5H13.5V11L18 14.5L16.3 17L10.5 12.7Z",
    rain: "M6 14A4.5 4.5 0 0 1 6.5 5A6.5 6.5 0 0 1 18.5 6.5A4 4 0 0 1 18.5 14ZM6 16.5H8.5L6.5 22H5ZM11 16.5H13.5L11.5 23H10ZM16 16.5H18.5L16.5 22H15Z",
    snow: "M6 14A4.500 4.500 0 0 1 6.500 5A6.500 6.500 0 0 1 18.500 6.500A4 4 0 0 1 18.500 14ZM6.500 16.500L8.500 18.500L6.500 20.500L4.500 18.500ZM12 18.500L14 20.500L12 22.500L10 20.500ZM17.500 16.500L19.500 18.500L17.500 20.500L15.500 18.500Z",
    thunder: "M6 14A4.500 4.500 0 0 1 6.500 5A6.500 6.500 0 0 1 18.500 6.500A4 4 0 0 1 18.500 14H15.500L16.500 11.500H11.500L9 14ZM12.500 13H15.500L14 16.500H17L10.500 23.500L12 18.500H9.500Z",
    fog: "M6 12A4.500 4.500 0 0 1 6.500 3A6.500 6.500 0 0 1 18.500 4.500A4 4 0 0 1 18.500 12ZM2 14.500H20V16.800H2ZM5 18.500H23V20.800H5Z",
    cloud: "M6 19A5 5 0 0 1 6.5 9A6.8 6.8 0 0 1 19 10.5A4.3 4.3 0 0 1 18.7 19Z",
    partly: "M16 1.500L17.200 4.200L20 3L19 5.800L22 7L19.800 9A5.500 5.500 0 0 0 15.500 6.500A7 7 0 0 0 11.500 7.200L12.500 5L10.500 3L13.500 3.500ZM5.500 21A4.500 4.500 0 0 1 6 12A6.200 6.200 0 0 1 17.500 13.300A3.900 3.900 0 0 1 17.200 21Z",
    note: "M8 4L21 1V16A3.6 3.6 0 1 1 18 12.6V7L11 8.6V19A3.6 3.6 0 1 1 8 15.5Z",
    shot: "M1 1H9V4H4V9H1ZM15 1H23V9H20V4H15ZM1 15H4V20H9V23H1ZM20 15H23V23H15V20H20ZM8 8H16V16H8Z", clip: "M4 3H8V1H16V3H20V23H4ZM7 8V10H17V8ZM7 13V15H17V13ZM7 18V20H13V18Z",
    gear: "M10 1H14L15 5L18.5 7L22.5 6L24 10L21 12.5V14L24 16L22 19.5L18 18.5L15 20.5L14 23H10L9 20.5L5.5 18.5L1.5 19.5L0 16L3 13.5V11L0 9L2 5.5L6 6.5L9 4.5ZM12 8.5A3.5 3.5 0 1 0 12 15.5A3.5 3.5 0 0 0 12 8.5Z",
    out: "M2 2H13V6H10V5H5V19H10V18H13V22H2ZM15 6L23 12L15 18V14H8V10H15Z", again: "M12 3A9 9 0 1 0 21 12H17.500A5.500 5.500 0 1 1 12 6.500V10L19 5L12 0Z", box: "M2 6L12 1L22 6V18L12 23L2 18ZM5 8.500V16.500L10.500 19.300V11.200ZM12 4.300L7 6.800L12 9.300L17 6.800Z",
    awake: "M12 5C18 5 22 9.500 23.500 12C22 14.500 18 19 12 19C6 19 2 14.500 .5 12C2 9.500 6 5 12 5ZM12 7.500A4.500 4.500 0 1 0 12 16.500A4.500 4.500 0 0 0 12 7.500ZM12 10A2 2 0 1 1 12 14A2 2 0 0 1 12 10Z",
};
function sign(c, name, x, y, s, fill) { c.save(); c.translate(x, y); c.scale(s / 24, s / 24); c.fillRule = 0; path(c, SIGNS[name], fill); c.restore() }
// The sign of a weather code.
function sky(code, night) { return code <= 1 ? night ? "moon" : "sun" : code === 2 ? night ? "cloud" : "partly" : code === 3 ? "cloud" : code <= 48 ? "fog" : code <= 67 || code >= 80 && code <= 82 ? "rain" : code <= 77 || code <= 86 ? "snow" : "thunder" }

// ---- what she stands on: a red glow over a green sea, or paper
function ground(c, w, h, s) {
    start(11);
    c.fillStyle = s.bg; c.fillRect(0, 0, w, h);
    if (s.light) {
        c.save(); c.translate(w - 2560, 0);
        path(c, "M1500 52H2560V900C2440 700 2330 640 2180 520C1980 370 1800 330 1700 220C1640 150 1560 120 1500 52Z", "#e4dfd9");
        path(c, "M2010 52H2560V560C2480 430 2380 420 2290 320C2200 220 2110 180 2010 52Z", "#d9d3d0");
        c.restore();
        c.save(); c.translate(0, h - 1440); c.scale(w / 2560, 1);
        path(c, "M0 1440V1010C200 940 420 1080 700 1060C980 1040 1200 1150 1500 1120C1900 1080 2200 1010 2560 1090V1440Z", "#9fe6e0");
        path(c, "M0 1440V1120C240 1060 420 1190 700 1170C980 1150 1250 1260 1560 1230C1900 1200 2240 1120 2560 1200V1440Z", C.sea);
        path(c, "M0 1440V1290C260 1230 480 1330 760 1320C1080 1300 1300 1390 1600 1370C1960 1340 2240 1290 2560 1330V1440Z", "#17a39f");
        c.restore();
    } else {
        const up = c.createRadialGradient(.42, 0, 0, .42, 0, .75), dn = c.createLinearGradient(0, h - 440, 0, h);
        for (const [at, tone] of [[0, "#470b04"], [.55, "#1c0402"], [1, "#080607"]]) up.addColorStop(at, tone);
        for (const [at, tone] of [[0, "rgba(4,34,42,0)"], [.6, "#035361"], [1, "#02a5b4"]]) dn.addColorStop(at, tone);
        c.save(); c.scale(w, 900); c.fillStyle = up; c.fillRect(0, 0, 1, 1); c.restore();
        c.fillStyle = dn; c.fillRect(0, h - 440, w, 440);
    }
    dry(c, 300, 70, 1700, 60, s.light ? "#d3cbc6" : "#6b1206", 26, -7);
    dry(c, w - 1060, 90, 900, 120, s.light ? "#cfc6c2" : "#5a0f06", 20, -22);
}

// "digits.qml - aryshell - Code - OSS" is "digits.qml - aryshell": the program says its name elsewhere.
function title(app, text) {
    const parts = text.replace(/ - Code - OSS$/, " - Code").split(/ [-—–] /), last = parts[parts.length - 1].toLowerCase(), names = { dolphin: ["dolphin"], code: ["code", "visual studio code"] };
    if (parts.length > 1 && [app.name.toLowerCase(), app.emblem, ...names[app.emblem] ?? []].some(name => name && last === name)) parts.pop();
    return parts.join(" - ");
}
// The service cuts the name of a program after 24 letters.
function whole(app) { return app.toLowerCase() + (app.length > 22 ? "…" : "") }
