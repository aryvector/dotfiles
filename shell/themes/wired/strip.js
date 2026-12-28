.pragma library

// The strip above a tiled window: wires that hang from pole to pole, a small bird, a street lamp. Every function gives a picture for
// Image: { w, h, source }, one pixel of it is two of the screen.

function svg(w, h, parts) {
    const paths = parts.filter(([d]) => d).map(([d, colour]) => `<path d='${d}' fill='%23${String(colour).slice(-6)}'/>`).join("");
    return { w, h, source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}' shape-rendering='crispEdges'>${paths}</svg>` };
}
// Bars as [x, y, w, h].
function bars(list) { return list.map(([x, y, w, h]) => `M${x} ${y}h${w}v${h}h-${w}z`).join("") }
function map(text, x = 0, y = 0) {
    let d = "";
    text.split("|").forEach((row, j) => row.replace(/#+/g, (run, i) => { d += `M${x + i} ${y + j}h${run.length}v1h-${run.length}z` }));
    return d;
}
const steps = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];      // the pattern of the tones, 4x4

// Three wires between poles that stand about 170 apart, `w` wide and 22 high. In use the picture has a tone at the foot and a bird.
const bird = "..###.......|.#.###......|#######.....|..#######...|..#########.|...#########|....######..|......#.#...";
function wires(w, on, c) {
    const spans = Math.max(1, Math.round(w / 170)), at = i => i === 0 ? -5 : i === spans ? w + 3 : Math.round(w * i / spans), far = [], near = [], poles = [], glass = [], tone = [];
    const hang = (to, x0, x1, y0, sag) => {      // in steps of one pixel, and never with a hole
        for (let x = x0, last = null, from = x0; x <= x1 + 1; x++) {
            const u = (x - x0) / (x1 - x0), y = x > x1 ? null : Math.round(y0 + 4 * sag * u * (1 - u));
            if (y !== last && last !== null) { to.push([from, last, x - from, 1]); from = x }
            if (x <= x1) last = y;
        }
    };
    for (let i = 0; i < spans; i++) {
        hang(far, at(i), at(i + 1), 1, 4.5);
        hang(far, at(i), at(i + 1), 3, 7.5);
        hang(near, at(i), at(i + 1), 5, 11);
        if (!i) continue;
        const x = at(i);
        poles.push([x - 1, 2, 2, 20], [x - 11, 5, 22, 1], [x - 7, 10, 14, 1], [x - 6, 8, 1, 2], [x + 5, 8, 1, 2]);
        for (const d of [-11, -6, 5, 10]) glass.push([x + d, 2, 1, 3], [x + d - 1, 2, 3, 1]);
    }
    if (on) for (let y = 0; y < 7; y++) for (let x = 0; x < w; x++) if (steps[y % 4 * 4 + x % 4] < (y + 1) * 0.95 * Math.min(1, x / (w - 30))) tone.push([x, 15 + y, 1, 1]);
    const x0 = at(spans - 1), sits = on && w > 150 ? map(bird, Math.round(x0 + (w + 3 - x0) * 0.56), 8) : "";
    return svg(w, 22, [[bars(far), c.far], [bars(near), c.near], [bars(poles), c.pole], [bars(glass), c.glass], [bars(tone), c.tone], [sits, c.glass]]);
}

// The street lamp on the last pole, 60 wide: light falls out of it pixel by pixel.
function lamp(on, c) {
    const light = [], core = [];
    if (on) for (let y = 0; y < 15; y++) for (let x = 0; x < 60; x++) {
        const d = Math.abs(x - 24) / (5 + y * 1.75), k = (1 - y / 20) * (1.15 - d) * 17;
        if (d < 1 && steps[(y + 1) % 4 * 4 + x % 4] < k) (d < 0.34 && k > 9 ? core : light).push([x, 7 + y, 1, 1]);
    }
    return svg(60, 22, [[bars(light), c.light], [bars(core), c.core],
        [bars([[49, 0, 3, 22], [38, 2, 22, 1], [54, 8, 6, 9], [55, 6, 1, 2], [58, 6, 1, 2], [52, 12, 2, 1], [31, 3, 19, 1], [18, 4, 14, 1], [17, 5, 16, 1]]), c.pole],
        [bars([[55, 9, 1, 7], [57, 9, 2, 7]]), c.ground], [bars([[50, 0, 1, 22], [39, 0, 1, 2], [43, 0, 1, 2], [57, 0, 1, 2]]), c.glass], [bars([[19, 6, 12, 1]]), c.bulb]]);
}

// The signs of the three buttons.
const signs = {
    min: "..#######|..#######|..#.....#|#######.#|#######.#|#.....#.#|#.....###|#.....#..|#######..",
    max: "#########|#########|#.......#|#.......#|#.......#|#.......#|#.......#|#.......#|#########",
    close: "##.....##|###...###|.###.###.|..#####..|...###...|..#####..|.###.###.|###...###|##.....##"
};
function sign(name, ink) { return svg(9, 9, [[map(signs[name]), ink]]) }
