.pragma library

// The red hair as points. Every line wanders a little, always the same way in the same place.
function curl(cx, cy, r, turns, phase) {
    const n = Math.round(turns * 26);
    return Array.from({ length: n + 1 }, (_, i) => {
        const t = i / n, a = phase + t * turns * 2 * Math.PI, q = r + (Math.min(2, r / 4) - r) * t;
        return Qt.point(cx + q * Math.cos(a), cy + q * Math.sin(a));
    });
}
// Down along x, from one y to another, with a curl at its end.
function hang(x, from, to) {
    const points = [];
    for (let y = from; y < to; y += 9) points.push(y);
    const at = y => Qt.point(x + 6 * Math.sin(y / 97) + 3 * Math.sin(y / 31 + 1), y);
    return [...points, to].map(at).concat(curl(at(to).x + 12, to, 12, 2.2, Math.PI));
}
// Down along x, over to another place `above` it, and down again. A wide bend first, a tight one last.
function fall(x, from, tox, toy, above) {
    const d = tox - x, level = toy - above, points = [], n = 24;
    if (Math.abs(d) < 1) return hang(x, from, toy);
    const r1 = Math.min(260, 0.6 * Math.abs(d)) * Math.sign(d), r2 = Math.min(90, 0.4 * Math.abs(d)) * Math.sign(d), high = 130;
    const sway = y => 6 * Math.sin(y / 97) + 3 * Math.sin(y / 31 + 1), quarter = i => i / n * Math.PI / 2;
    for (let y = from; y < level - high; y += 9) points.push(Qt.point(x + sway(y), y));
    for (let i = 0; i <= n; i++) points.push(Qt.point(x + r1 * (1 - Math.cos(quarter(i))) + sway(level - high) * (1 - i / n), level - high + high * Math.sin(quarter(i))));
    for (let i = 1; i < n; i++) points.push(Qt.point(x + r1 + (d - r1 - r2) * i / n, level - Math.min(4, Math.abs(d - r1 - r2) / 50) * Math.sin(i / n * Math.PI)));
    for (let i = 0; i <= n; i++) points.push(Qt.point(tox - r2 + r2 * Math.sin(quarter(i)), level + (above - 6) * (1 - Math.cos(quarter(i)))));
    return [...points, Qt.point(tox, toy)];
}
// From one place to another in one easy bend, a little different for each `nth`.
function thread(x0, y0, x1, y1, nth) {
    const n = 48, pull = (x0 - x1) * 0.5, sag = 26 * Math.sin(nth * 2.1 + 1);
    return Array.from({ length: n + 1 }, (_, i) => {
        const s = i / n, r = 1 - s, wander = Math.sin(s * Math.PI);
        return Qt.point(r * r * r * x0 + 3 * r * r * s * (x0 - pull) + 3 * r * s * s * (x1 + pull) + s * s * s * x1,
                        r * r * r * y0 + 3 * r * r * s * (y0 + sag) + 3 * r * s * s * (y1 + sag) + s * s * s * y1 + 4 * wander * Math.sin(s * 19 + nth));
    });
}
// A fringe of this width: four strands for each value of 0 to 100, thick at the root and nothing at the tip.
function fringe(width, values, seed) {
    const step = width / values.length, paths = [], rnd = i => { const v = Math.sin(i * 127.1 + seed * 311.7) * 43758.5453; return v - Math.floor(v) };
    for (let i = 0; i < 4 * values.length; i++) {
        const v = Math.min(100, values[i >> 2]), x = step * (i / 4 + 0.7 * rnd(i)), long = 34 + 1.3 * v + (12 + 0.14 * v) * rnd(i + 900), lean = 10 * (rnd(i + 500) - 0.5) + 5 * Math.sin(i / 19), w = 1.6 + 2.6 * rnd(i + 300);
        const at = (s, side) => Qt.point(x + lean * s * s + side * w * (1 - s * s), long * s);
        paths.push([at(0, -1), at(0.35, -1), at(0.7, -1), at(1, 0), at(0.7, 1), at(0.35, 1), at(0, 1), at(0, -1)]);
    }
    return paths;
}
// Once round a box from its upper left corner, and a curl outside that corner. `from`: it comes down along x first.
function loop(x0, y0, x1, y1, wander, r, from) {
    const points = [], step = 14;
    const side = (ax, ay, bx, by) => {
        const n = Math.max(2, Math.round(Math.hypot(bx - ax, by - ay) / step));
        for (let i = 0; i < n; i++) points.push([ax + (bx - ax) * i / n, ay + (by - ay) * i / n]);
    };
    if (from) { side(from[0], from[1], from[0], y0 - 34); side(from[0], y0 - 34, x0, y0) }
    side(x0, y0, x1, y0);
    side(x1, y0, x1, y1);
    side(x1, y1, x0, y1);
    side(x0, y1, x0, y0 + 2 * r);
    const ends = points.map((p, i) => Qt.point(p[0] + wander * (0.45 * Math.sin(i / 2.6) + 0.55 * Math.sin(i / 8.1)),
                                                 p[1] + wander * (0.45 * Math.cos(i / 3.1) + 0.55 * Math.sin(i / 7.3 + 2))));
    return ends.concat(curl(x0 - r, y0 + r, r, r > 8 ? 1.7 : 2, 0.3));
}
// A spiral from its middle outwards. `part` of it, 0 to 1: a load of 1 is all of it.
// shortcut: the length goes with the root of the load, so that a low one still shows.
function spiral(cx, cy, r, turns, phase, part) {
    const n = 300, points = [];
    for (let i = 0; i <= n * Math.sqrt(Math.max(0, Math.min(1, part))); i++) {
        const t = i / n, a = phase + t * turns * 2 * Math.PI, q = (3 + (r - 3) * t) * (1 + 0.03 * Math.sin(t * 21 + phase));
        points.push(Qt.point(cx + q * Math.cos(a), cy + q * Math.sin(a)));
    }
    return points;
}
