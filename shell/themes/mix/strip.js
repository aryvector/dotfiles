.pragma library

// The strip above a tiled window: the town at night, and the pieces of the house at its end. Every function gives a picture for
// Image: { w, h, source }, one pixel of it is two of the screen.

function svg(w, h, parts) {
    const paths = parts.filter(([d]) => d).map(([d, colour]) => `<path d='${d}' fill='%23${String(colour).slice(-6)}'/>`).join("");
    return { w, h, source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}' shape-rendering='crispEdges'>${paths}</svg>` };
}
// Bars as [x, y, w, h].
function bars(list) { return list.map(([x, y, w, h]) => `M${x} ${y}h${w}v${h}h-${w}z`).join("") }
// Numbers that look thrown, the same ones each time.
function dice(seed) { let s = seed * 7919 % 2147483647 || 1; return () => (s = s * 16807 % 2147483647) / 2147483647 }
// Every pixel for which `much`, from 0 to 1, is enough at its place in the pattern.
const steps = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
function dots(w, h, much) {
    const list = [];
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (much(x, y) * 16 > steps[y % 4 * 4 + x % 4] + 0.5) list.push([x, y, 1, 1]);
    return bars(list);
}
// The haze over the roofs. It repeats, so it is drawn as large as it shows.
function haze(ink) {
    const one = dots(4, 18, (x, y) => y / 18 * 0.9);
    return `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='8' height='36' viewBox='0 0 4 18' shape-rendering='crispEdges'><path d='${one}' fill='%23${String(ink).slice(-6)}'/></svg>`;
}

// Roofs, two rows deep, 18 high. The nearer the right end, the higher they stand and the more windows are lit; asleep none is.
function town(w, seed, on, c) {
    const h = 18, r = dice(seed), pick = list => list[Math.floor(r() * list.length)], far = [], near = [], lit = [], dim = [], wire = [], edge = [], stars = [];
    const from = (x, up, wide, high) => [x, h - up, wide, high];      // `up` from the ground
    for (let x = 0; x < w;) {
        const k = pick([5, 7, 9, 12, 15]), y = Math.round(4 + r() * 5 + 5 * Math.min(1, x / w / 0.75));
        far.push(from(x, y, Math.min(k, w - x), y));
        x += k;
    }
    for (let x = 3; x < w - 4;) {
        const g = Math.min(1, x / w / 0.8), k = Math.min(pick([7, 9, 11, 13, 17, 21]), w - x), y = Math.min(12, Math.round(3 + r() * 4 + 5 * g)), kind = r();
        near.push(from(x, y, k, y));
        edge.push(from(x, y, k, 1));
        if (kind < 0.2 && k >= 9) { for (let i = 1; i < 4; i++) if (k - i * 4 > 0) near.push(from(x + i * 2, y + i, k - i * 4, 1)); }      // a pitched roof
        else if (kind < 0.38 && y < 10) near.push(from(x + 2, y + 5, 5, 3), from(x + 2, y + 2, 1, 2), from(x + 6, y + 2, 1, 2), from(x + 3, y + 6, 3, 1));      // a water tank
        else if (kind < 0.6 && y < 10) near.push(from(x + k - 3, y + 6, 1, 6), from(x + k - 5, y + 6, 5, 1), from(x + k - 4, y + 4, 3, 1));      // an aerial
        else if (kind < 0.74 && k > 11) {      // a sign with lamps
            near.push(from(x + 2, y + 4, 1, 4), from(x + k - 3, y + 4, 1, 4));
            wire.push(from(x + 2, y + 4, k - 5, 1));
            for (let i = 0; i < Math.floor((k - 9) / 3); i++) lit.push(from(x + 4 + i * 3, y + 3, 2, 2));
        }
        for (let up = y - 3; up > 2; up -= 3) for (let i = x + 2; i < x + k - 2; i += 3) {
            const p = r();
            if (p < 0.1 + 0.3 * g) lit.push(from(i, up, 1, p < 0.16 ? 2 : 1));
            else if (p < 0.5) dim.push(from(i, up, 1, 1));
        }
        x += k + pick([0, 0, 1, 2, 4]);
    }
    if (!on) return svg(w, h, [[bars(far), "#0e2f40"], [bars(near), "#071a24"], [bars([...wire, ...dim.filter((d, i) => i % 3 === 0)]), c.ghost]]);
    for (let i = 0; i < w / 23; i++) stars.push([Math.floor(r() * w), 1 + Math.floor(r() * 7), 1, 1]);
    const at = Math.round(w * 0.62);
    const disc = Array.from({ length: 11 }, (_, i) => { const half = Math.floor(Math.sqrt(26 - (i - 5) ** 2)); return [at - half, 2 + i, 2 * half + 1, 1] });
    return svg(w, h, [[bars(stars), c.mid], [bars(disc), c.fg], [bars([[at - 2, 5, 2, 2], [at + 1, 8, 2, 1], [at + 1, 4, 1, 1], [at - 2, 9, 1, 1]]), c.muted],
        [bars(far), c.ghost], [bars(near), "#04131c"], [bars(edge), c.shade], [bars(wire), c.mid], [bars(dim), c.shade],
        [bars(lit.filter((l, i) => i % 4 === 0)), c.fg], [bars(lit.filter((l, i) => i % 4)), "#8fd0ea"]]);
}

// The card with the title: its upper right corner is worn, and some shade lies in the lower one.
function card(w, h, on, edge, fill, tone) {
    return svg(w, h, [[`M0 0H${w - 6}V1H${w - 4}V2H${w - 2}V4H${w - 1}V6H${w}V${h}H0z`, edge], [`M1 1H${w - 6}V2H${w - 4}V3H${w - 2}V5H${w - 1}V${h - 1}H1z`, fill],
        [on ? dots(w - 1, h - 1, (x, y) => y >= 11 ? (x - w + 20) / 30 : 0) : "", tone]]);
}

// The wall of the house, 64 wide, and the ledge under its roof.
function wall(on, c) {
    const bricks = [];
    for (let y = 1; y < 18; y += 3) for (let x = 4 + y % 2 * 3; x < 61; x += 9) bricks.push([x, y, 3, 1]);
    return svg(64, 18, [["M3 4h61v14h-61z", on ? "#0f3445" : "#0a222e"], [bars(bricks.filter(b => b[1] > 4)), on ? "#0b2a39" : "#081c26"], ["M1 3h63v2h-63z", on ? c.mid : "#1f4f66"], ["M1 5h63v1h-63z", "#04131c"]]);
}
// The three rooms: somebody stands at the window with a cup, a lamp over a desk, a plant beside a shelf.
const rooms = [
    "................|....KKKKKKK.....|...KKKKKKKKK....|..KKKKKKKKKKK...|..KKKwKKwwKKK...|..KKwwwwwwwKK...|..KKwKwwwKwKK.w.|..KKwwwwwwwKKw..|...KwwKKwwwK..w.|....KwwwwwK.wwww|...mmmwwwmm.wwww|..mmmmmmmmmmKww.|..mmmmmmmmmm....",
    ".......K........|.......K........|.......K........|......KKK.......|.....KKKKK......|....KKKKKKK.....|.....wwwww......|......www.......|................|...........mm...|.KKKKKKKKKKmmKK.|..K..........K..|..K..........K..",
    ".KKKKKK.........|.mKwmKm....K..K.|.mKwmKm.K..KK.K.|.KKKKKK.KK.KKKK.|........KKK.KK..|..........KKK...|.........KKKK...|..........K.....|........mmmmm...|........mmmmm...|.........mmm....|.KKKKKKKKKKKKKK.|................"];
function map(text, tones, under = []) {
    const rows = text.split("|"), found = {};
    rows.forEach((row, y) => row.replace(/([^.])\1*/g, (run, one, x) => { found[one] = (found[one] ?? "") + `M${x} ${y}h${run.length}v1h-${run.length}z` }));
    return svg(rows[0].length, rows.length, [...under, ...Object.entries(found).map(([one, d]) => [d, tones[one]])]);
}
function room(i, c) {
    return map(rooms[i], { K: "#06202d", w: c.fg, m: c.shade }, [["M0 0h16v13h-16z", ["#8fd0ea", "#cfe0e8", "#6db3d2"][i]], [dots(16, 13, (x, y) => y / 13 * 0.7), i === 1 ? "#8fd0ea" : c.mid]]);
}
function blind(c) { return svg(16, 13, [["M0 0h16v13h-16z", "#071a24"], [bars([0, 3, 6, 9, 12].map(y => [0, y, 16, 1])), c.ghost]]) }

// The signs of the three buttons.
const signs = {
    min: "..#######|..#######|..#.....#|#######.#|#######.#|#.....#.#|#.....###|#.....#..|#######..",
    max: "#########|#########|#.......#|#.......#|#.......#|#.......#|#.......#|#.......#|#########",
    close: "##.....##|###...###|.###.###.|..#####..|...###...|..#####..|.###.###.|###...###|##.....##"
};
function sign(name, ink) { return map(signs[name], { "#": ink }) }
