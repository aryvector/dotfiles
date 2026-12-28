.pragma library

// The strip above a tiled window: snow on the edge, icicles under it, the name on a plate of ice, a stone lantern at the end. Every
// function gives a picture for Image: { w, h, source }, one pixel of it is two of the screen.

function svg(w, h, parts) {
    const paths = parts.filter(([d]) => d).map(([d, colour]) => `<path d='${d}' fill='%23${String(colour).slice(-6)}'/>`).join("");
    return { w, h, source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}' shape-rendering='crispEdges'>${paths}</svg>` };
}
// Numbers that look thrown, the same ones each time.
function dice(seed) { let s = seed * 7919 % 2147483647 || 1; return () => (s = s * 16807 % 2147483647) / 2147483647 }
// A line that holds a height for a few pixels, then jumps.
function rough(many, r, most) {
    const out = [];
    let v = Math.floor(r() * (most + 1));
    while (out.length < many) {
        for (let k = 2 + Math.floor(r() * 4); k--;) out.push(v);
        v = Math.max(0, Math.min(most, v + [-2, -1, -1, 1, 1, 2][Math.floor(r() * 6)]));
    }
    return out;
}
// Columns from `tops` to `bottoms`: equal neighbours are one bar.
function columns(tops, bottoms) {
    let d = "";
    for (let i = 0, j; i < tops.length; i = j) {
        for (j = i; j < tops.length && tops[j] === tops[i] && bottoms[j] === bottoms[i];) j++;
        if (bottoms[i] > tops[i]) d += `M${i} ${tops[i]}H${j}V${bottoms[i]}H${i}z`;
    }
    return d;
}

// Snow on an edge `w` wide, never more than 9 high. Asleep nobody has shaken it off.
const drifts = 9;
function drift(w, seed, asleep) {
    const r = dice(seed), a = rough(w, r, 3), amp = asleep ? 3.6 : 2.7, humps = [];
    for (let i = Math.max(2, w / 42); i > 0; i--) humps.push([r() * w, 14 + r() * 32, 0.4 + r() * 0.6]);
    const tops = a.map((v, i) => {
        const high = humps.reduce((sum, [at, wide, tall]) => sum + tall * Math.exp(-(((i - at) / wide) ** 2)), 0), end = Math.min(1, i / 5, (w - i) / 5);
        return drifts - Math.min(drifts, Math.round((2 + Math.min(1.6, high) * amp + v * 0.7) * (0.4 + 0.6 * end)));
    });
    const foot = tops.map(() => drifts), last = tops.map(() => drifts - 1);
    return svg(w, drifts, [[columns(tops, foot), "#ffffff"], [columns(tops.map((t, i) => drifts - t > 5 ? t + 2 + (i * 7 % 3 === 0) : drifts), foot), "#e3f1ff"], [columns(last, foot), "#bfe0ff"]]);
}

// Icicles: wide at the root, one pixel at the tip.
function icicles(w, seed, most, apart, ice, shine) {
    const r = dice(seed);
    let a = "", b = "", x = 0;
    while (x < w - 6) {
        const k = [1, 2, 2, 3][Math.floor(r() * 4)], long = Math.round((0.35 + r() * 0.65) ** 1.6 * most * (0.6 + k * 0.16)), root = k * 2 - 1;
        for (let q = 0; q < long; q++) {
            const v = q < long * 0.3 ? root : q < long * 0.6 ? Math.max(1, root - 2) : 1, at = x + (root - v) / 2;
            a += `M${at} ${q}h${v}v1h${-v}z`;
            if (q < long - 1) b += `M${at} ${q}h1v1h-1z`;
        }
        x += root + [0, 0, 1, 2, 4, apart, apart * 2][Math.floor(r() * 7)];
    }
    return svg(w, most + 2, [[a, ice], [b, shine]]);
}

// A plate of ice with its corners broken off. In use it shines.
function plate(w, h, on, edge, fill, shade, shine, gleam) {
    const parts = [[`M2 0H${w - 2}V1H${w - 1}V2H${w}V${h - 5}H${w - 1}V${h - 3}H${w - 3}V${h - 2}H${w - 5}V${h - 1}H${w - 11}V${h}H3V${h - 1}H1V${h - 2}H0V2H1V1H2z`, edge],
        [`M2 1H${w - 2}V2H${w - 1}V${h - 5}H${w - 2}V${h - 3}H${w - 4}V${h - 2}H${w - 12}V${h - 1}H3V${h - 2}H1V2H2z`, fill]];
    if (on) parts.push([`M2 ${h - 2}H${w - 12}V${h - 1}H3V${h - 2}z M${w - 12} ${h - 3}H${w - 4}V${h - 2}H${w - 12}z M${w - 2} 3H${w - 1}V${h - 5}H${w - 2}z`, shade], [`M2 1H${w - 2}V2H2z M1 2H2V${h - 4}H1z`, shine],
        [`M${w - 10} 5h1v1h1v1h1v3h-1v-2h-1v-1h-1z M${w - 6} 3h1v1h1v1h-1v1h-1z`, gleam]);
    return svg(w, h, parts);
}

// Light as a pattern of pixels, denser near the lamp. `tones`: from the outer to the inner one.
const steps = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
function glow(w, h, cx, cy, tones) {
    return svg(w, h, [[75, 0.85], [42, 0.62], [22, 0.5]].map(([far, most], i) => {
        let d = "";
        for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (most * (1 - Math.hypot((x - cx) * 0.7, y - cy) / far) * 16 > steps[y % 4 * 4 + x % 4] + 0.5) d += `M${x} ${y}h1v1h-1z`;
        return [d, tones[i]];
    }));
}

// The lantern: lit, and snowed in.
const stone = { K: "#0a0f33", d: "#3f4f9e", s: "#6a7cc6", h: "#93a6e4", W: "#ffffff", i: "#bfe0ff", g: "#fff3d6", p: "#ffc9a8", q: "#ff7ea3", n: "#1a2357" };
const lanterns = {
    on: "......................................|..................KK..................|.................KhhK.................|................KhhhhK................|................KhhhhK................|...............KKhhhhKK...............|.............KKWKKKKKKWKK.............|...........KKWWWWWWWWWWWWKK...........|........KKKWWWWWWWWWWWWWWWWKKK........|......KKKWWWWWWWWWWWWWWWWWWWWKKK......|...KKKWWWWWWWWWWWWWWWWWWWWWWiiiiKKK...|..KKWWWWWWWWWKKKKKKKKKKKiiiiiiiiiiKK..|.KKWWWKKWWKKKsssssssssssKKKKKiiiiiiKK.|.KKKKKssKKdsssssssssssssdddddKKKKKKKK.|..KddddddddddddddddddddddddddddddddK..|...KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK...|..........KKsgggdggggdgggddK..........|..........KKsgggdggggdgggddK..........|..........KKspppdppppdpppddK..........|..........KKsqqqdqqqqdqqqddK..........|........KKKKsssssssssssssddKKK........|........KhhKKKKKKKKKKKKKKKKKhK........|........KssssssssssssssssssssK........|........KssssssssssssssssssssK........|........KKKKKKKKKKKKKKKKKKKKKK........|.......KKsssssssssssssssdddddKK.......|.......KsssssssssKKKKKssddddddK.......|......KssssssKKKKKdddKKKKddddddK......|......KsssssK...KKdddK...KdddddK......|......KssssK....KKdddK....KddddK......|.....KKsssKK....KKdddK....KKddddK.....|.....KKsssK.....KKddKK.....KddddK.....",
    off: "......................................|..................KK..................|.................KWWK.................|................KWWWWK................|.............KKKKWWWWKKKK.............|............KKWWKWWWWKWWKK............|..........KKWWWWKKKKKKWWWWKK..........|........KKWWWWWWWWWWWWWWWWWWKK........|......KKWWWWWWWWWWWWWWWWWWWWWWKK......|....KKWWWWWWWWWWWWWWWWWWWWWWWWWiKK....|...KKWWWWWWWWWWWWWWWWWWWWWWWiiiiiKK...|..KKWWWWWWWWWKKKKKKKKKKKiiiiiiiiiiKK..|.KKWWWKKWWKKKsssssssssssKKKKKiiiiiiKK.|.KKKKKssKKdsssssssssssssdddddKKKKKKKK.|..KddddddddddddddddddddddddddddddddK..|...KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK...|..........KKsnnndnnnndnnnddK..........|..........KKsnnndnnnndnnnddK..........|..........KKsnnndnnnndnnnddK..........|.........WWWsnnndnnnndnnndWWW.........|........KWWWWWWWWWWWWWWWWWWWWK........|........KWWWWWWWWWWWWWWWWWWWWK........|........KssssssssssssssssssssK........|........KssssssssssssssssssssK........|........KKKKKKKKKKKKKKKKKKKKKK........|.......KKsssssssssssssssdddddKK.......|.......KsssssssssKKKKKssddddddK.......|......KssssssKKKKKdddKKKKddddddK......|......KsssssK..WWWWWWWW..KdddddK......|......KssWWWWWWWWWWWWWWWWWWWWddK......|.....KKWWWWWWWWWWWWWWWWWWWWWWWWKK.....|.....WWWWWWWWWWWWWWWWWWWWWWWWWWWW....."
};
function map(text, tones) {
    const rows = text.split("|"), found = {};
    rows.forEach((row, y) => row.replace(/([^.])\1*/g, (run, one, x) => { found[one] = (found[one] ?? "") + `M${x} ${y}h${run.length}v1h-${run.length}z` }));
    return svg(rows[0].length, rows.length, Object.entries(found).map(([one, d]) => [d, tones[one]]));
}
function lantern(on) { return map(lanterns[on ? "on" : "off"], stone) }

// The signs of the three buttons.
const signs = {
    min: "..#######|..#######|..#.....#|#######.#|#######.#|#.....#.#|#.....###|#.....#..|#######..",
    max: "#########|#########|#.......#|#.......#|#.......#|#.......#|#.......#|#.......#|#########",
    close: "##.....##|###...###|.###.###.|..#####..|...###...|..#####..|.###.###.|###...###|##.....##"
};
function sign(name, ink) { return map(signs[name], { "#": ink }) }
