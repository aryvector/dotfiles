.pragma library
// The shapes of flood, as paths for PathSvg: paper cut by hand, flames, steps, rings. The same seed gives the same shape.
function chance(seed) {
    let s = 7 + Math.abs(Math.floor(seed)) % 2147483600;
    const next = (a, b) => { s = (s * 16807) % 2147483647; return a + (b - a) * s / 2147483647 };
    for (let i = 0; i < 4; i++) next(0, 1);
    return next;
}
// A number for words, such as the address of a window.
function seedOf(text) { let n = 5; for (const sign of String(text)) n = (n * 31 + sign.charCodeAt(0)) % 1000003; return n }
function joined(points) { return "M" + points.map(p => p[0].toFixed(1) + " " + p[1].toFixed(1)).join("L") + "Z" }

// A sheet of paper: its edges go up to `off` pixels astray, never inwards of `keep`.
function sheet(w, h, off, seed, keep) {
    const rnd = chance(seed), points = [];
    const go = (x0, y0, x1, y1, nx, ny) => {
        const n = Math.max(1, Math.round(Math.hypot(x1 - x0, y1 - y0) / rnd(110, 190)));
        for (let i = 0; i < n; i++) { const out = keep ? rnd(0, off) : rnd(-off, off); points.push([x0 + (x1 - x0) * i / n + nx * out, y0 + (y1 - y0) * i / n + ny * out]) }
    };
    go(0, 0, w, 0, -0.4, -1); go(w, 0, w, h, 1, -0.4); go(w, h, 0, h, 0.4, 1); go(0, h, 0, 0, -1, 0.4);
    return joined(points);
}
// Flat flames that all lean up: `high` over the upper edge, `wide` beside.
function flames(w, h, high, wide, step, seed) {
    const rnd = chance(seed), points = [];
    for (let a = 0; a < w - step * 0.3; a += rnd(step * 0.6, step * 1.4)) { const l = high * rnd(0.35, 1); points.push([a, 4], [Math.min(w, a + step * 0.42), -l], [Math.min(w, a + step * 0.62), -l * 0.35]) }
    for (let a = 0; a < h - step; a += rnd(step * 0.8, step * 1.7)) { const l = wide * rnd(0.5, 1); points.push([w, a], [w + l, a + step * 0.7 - l * 1.5], [w + l * 0.3, a + step * 0.7]) }
    points.push([w, h], [0, h]);
    for (let a = h; a > step; a -= rnd(step * 0.8, step * 1.7)) { const l = wide * rnd(0.5, 1); points.push([-l * 0.3, a], [-l, a - l * 1.5], [0, a - step * 0.7]) }
    return joined(points);
}
// The frame of the light look: `g` larger on every side, the corners go in steps of `q`.
function steps(w, h, g, q) {
    const a = -g, b = -g, c = w + g, d = h + g;
    return `M${a + q * 2} ${b}H${c - q * 2}V${b + q * 0.5}H${c - q}V${b + q}H${c - q * 0.5}V${b + q * 2}H${c}V${d - q * 2}H${c - q * 0.5}V${d - q}H${c - q}V${d - q * 0.5}H${c - q * 2}V${d}H${a + q * 2}V${d - q * 0.5}H${a + q}V${d - q}H${a + q * 0.5}V${d - q * 2}H${a}V${b + q * 2}H${a + q * 0.5}V${b + q}H${a + q}V${b + q * 0.5}H${a + q * 2}Z`;
}
// The rings of an eye, drawn by hand, in a square of 2 r.
function rings(r, count, seed) {
    const rnd = chance(seed);
    let path = "";
    for (let i = 0; i < count; i++) {
        const q = r * (0.8 - i * 0.8 / count);
        path += joined(Array.from({ length: 11 }, (_, a) => { const turn = a / 11 * 2 * Math.PI + i, k = q * rnd(0.94, 1.05); return [r + Math.cos(turn) * k, r + Math.sin(turn) * k] }));
    }
    return path;
}
function disc(r) { return `M0 ${r}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0Z` }
// One flame, standing on the middle of its foot (0, 0), `h` high and about `w` wide.
function flame(w, h) {
    const p = (x, y) => `${(x * w).toFixed(1)} ${(-y * h).toFixed(1)}`;
    return `M${p(-0.4, 0)}Q${p(-0.52, 0.35)} ${p(-0.23, 0.6)}L${p(-0.25, 0.8)}L${p(-0.05, 0.7)}L${p(0.09, 1)}L${p(0.2, 0.62)}L${p(0.34, 0.72)}Q${p(0.52, 0.3)} ${p(0.38, 0)}Z`;
}
// How each letter of a name stands: a little turned, a little larger.
function letter(seed) { const rnd = chance(seed); return { up: rnd(-0.05, 0.05), turn: rnd(-4, 4), wide: rnd(0.94, 1.08), high: rnd(0.96, 1.12) } }
