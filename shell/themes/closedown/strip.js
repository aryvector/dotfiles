.pragma library
// The pieces of the strip above a tiled window (Station.qml), as pictures. `s` holds the colours, see there.

function svg(x, y, w, h, body) { return "data:image/svg+xml," + encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}' viewBox='${x} ${y} ${w} ${h}'>${body}</svg>`) }
function rect(x, y, w, h, fill, more) { return `<rect x='${x}' y='${y}' width='${w}' height='${h}' fill='${fill}' ${more || ""}/>` }
function bits(list, fill) { return `<path d='${list.map(([x, y, w, h]) => `M${x} ${y}h${w}v${h}h${-w}z`).join("")}' fill='${fill}' shape-rendering='crispEdges'/>` }
// The same numbers every time.
function dice(seed) { return most => (seed = (seed * 16807) % 2147483647) % most }

// Where the caption loses its lines: 14 of it and 42 more.
function tear(slab) {
    const roll = dice(9), all = [];
    for (let i = 0, v = 0; i < 20; i++) {
        if (i % 2 === 0 || roll(10) < 3) v = [-14, -8, -4, 0, 0, 4, 6, 10, 16][roll(9)];
        all.push([0, 2 * i, 14 + v, 2]);
        if (v > 4) all.push([v + 19, 2 * i, [6, 12, 20][roll(3)], 2]);
    }
    return svg(0, 0, 56, 40, bits(all.filter(b => b[2] > 0), slab));
}
// The test card, from the right: the wedge of greys, one of gold, bursts of lines that get finer. Where each part begins:
const PARTS = [...Array(11).keys()].map(i => 30 * (i + 1)).concat([438, 542, 646, 750, 854, 958]);
function card(s) {
    let x = 958, out = "";
    for (const grey of [...s.wedge].reverse()) out += rect(x -= 30, 0, 30, 28, grey, "shape-rendering='crispEdges'");
    out += rect(x -= 30, 0, 30, 28, s.gold);
    for (const [p, wide] of [[2, 100], [3, 96], [4, 96], [6, 96], [8, 96], [12, 96]]) {
        x -= wide + 8;
        const from = [...Array(wide / p / 2).keys()].map(i => x + 4 + 2 * p * i);
        out += rect(x, 0, wide + 8, 28, s.burst) + bits(from.map(at => [at, 0, p, 28]), s.high) + bits(from.map(at => [at + p, 0, p, 28]), s.low);
    }
    return svg(0, 0, 958, 28, out);
}
// What is left over is a picture without a signal.
function noise(s) {
    const roll = dice(4), all = [...Array(160).keys()].map(() => { const x = roll(512); return [x, 2 * roll(14), Math.min(512 - x, [2, 4, 4, 8, 14, 30][roll(6)]), 2] });
    return svg(0, 0, 512, 28, rect(0, 0, 512, 28, s.empty) + bits(all.slice(0, 88), s.spark) + bits(all.slice(88), s.low));
}

// The glass of an old set: no side is straight.
function glass(x, w, h) {
    const a = w * .06, b = h * .09, n = (dx, y) => `${(x + dx).toFixed(2)} ${(y + 3).toFixed(2)}`;
    return `M${n(a, b * 1.6)}Q${n(a, b)} ${n(a + 3, b * .9)}Q${n(w / 2, -b * .6)} ${n(w - a - 3, b * .9)}Q${n(w - a, b)} ${n(w - a, b * 1.6)}Q${n(w + a * .35, h / 2)} ${n(w - a, h - b * 1.6)}Q${n(w - a, h - b)} ${n(w - a - 3, h - b * .9)}Q${n(w / 2, h + b * .6)} ${n(a + 3, h - b * .9)}Q${n(a, h - b)} ${n(a, h - b * 1.6)}Q${n(-a * .35, h / 2)} ${n(a, b * 1.6)}Z`;
}
// The case with its holes, over the pictures: it covers what of them is outside of the glass.
function front(s, w, tubes) {
    const holes = tubes.map(tube => glass(tube.x, tube.w, 37));
    let lines = "";
    for (let y = 4.5; y < 41; y += 3) lines += `M3 ${y}H${w - 3}`;
    return `<path d='${lines}' stroke='#000000' stroke-width='1' opacity='.28'/>` + `<path d='M0 0H${w}V43H0Z${holes.join("")}' fill='${s.shell}' fill-rule='evenodd'/>`
        + `<path d='M1 43V1H${w - 1}V43' fill='none' stroke='${s.rim}' stroke-width='1.6'/>`
        + tubes.map((tube, i) => `<path d='${holes[i]}' fill='none' stroke='#040504' stroke-width='5'/><path d='${holes[i]}' fill='none' stroke='${tube.ring}' stroke-width='2.4'/>`
            + `<path d='M${tube.x + tube.w * .14} 14.1Q${tube.x + tube.w * .16} 8.5 ${tube.x + tube.w * .34} 7.4' fill='none' stroke='#ffffff' stroke-width='1.6' stroke-linecap='round' opacity='${tube.shine}'/>`).join("");
}
function set(s) {
    return svg(0, 0, 96, 43, front(s, 96, [{ x: 4, w: 72, ring: s.ring, shine: s.shine }]) + `<circle cx='86' cy='11' r='3.6' fill='#040504'/><circle cx='86' cy='11' r='2.4' fill='${s.lamp}'/><circle cx='86' cy='23' r='4.4' fill='#040504'/><circle cx='86' cy='23' r='3.2' fill='${s.knob}'/>`
        + rect(85.4, 20, 1.4, 3.4, "#040504") + "<path d='M82 32H90M82 35H90M82 38H90' stroke='#040504' stroke-width='1.4'/>");
}
// The card of this station, 72 x 37.
function picture() {
    const cx = 36, cy = 18.5, r = 15.1, grey = ["#f1f4e4", "#b3b9a5", "#c9a227", "#5a6051", "#2c3028", "#0b0d0a"];
    let out = rect(cx - r, cy - r, 2 * r, 2 * r, "#f1f4e4") + grey.map((fill, i) => rect(cx - r + i * r / 3, cy - r * .42, r / 3 + .3, r * .84, fill)).join("") + rect(cx - r, cy - r, 2 * r, r * .58, "#0b0d0a");
    for (let i = 0; i < 9; i++) out += rect(cx - r * .8 + i * 3.2, cy + r * .42, 1.6, r * .6, "#0b0d0a");
    out += rect(cx - 4, cy - r * .86, 8, 3.4, "#f1f4e4") + `<path d='M${cx} ${cy - r * .42}V${cy + r * .42}M${cx - r} ${cy}H${cx + r}' stroke='#040504' stroke-width='1'/>`;
    // The ground is laid round the disc, and its lines stop there.
    out += `<path d='M0 0H72V37H0ZM${cx - r} ${cy}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0Z' fill='#767c6b' fill-rule='evenodd'/>`;
    let lines = "";
    const cut = far => Math.abs(far) < r ? Math.sqrt(r * r - far * far) : 0;
    for (let i = -5; i < 6; i++) { const d = i * 7.6, c = cut(d); lines += `M${cx + d} 0V${cy - c}M${cx + d} ${cy + c}V37` }
    for (let i = -3; i < 4; i++) { const d = i * 7.6, c = cut(d); lines += `M0 ${cy + d}H${cx - c}M${cx + c} ${cy + d}H72` }
    return svg(0, 0, 72, 37, out + `<path d='${lines}' stroke='#d3d8c5' stroke-width='1'/>`);
}
// Switched off: the picture falls into a line, and the line into a point.
function going() {
    return svg(0, 0, 72, 37, `<defs><radialGradient id='g'><stop offset='0' stop-color='#e9eddc' stop-opacity='.75'/><stop offset='.35' stop-color='#b3b9a5' stop-opacity='.3'/><stop offset='1' stop-color='#5a6051' stop-opacity='0'/></radialGradient></defs>` + rect(0, 0, 72, 37, "#0c0e0b")
        + "<ellipse cx='36' cy='18.5' rx='30' ry='9' fill='url(#g)'/><path d='M10 18.5L36 17.5L62 18.5L36 19.5Z' fill='#d3d8c5'/><ellipse cx='36' cy='18.5' rx='4.4' ry='2.6' fill='#ffffff'/>");
}

const signs = {
    tile: "M-7.4 -3.1H3.1V7.4H-7.4ZM-3.1 -3.1V-7.4H7.4V3.1H3.1",
    grow: "M-7.4 -7.4H7.4V7.4H-7.4ZM-7.4 -5.2H7.4",
    close: "M-7.4 -7.4L7.4 7.4M7.4 -7.4L-7.4 7.4"
};
// Three sets, three channels. `hot`: which one is on, -1 for none.
function channels(s, hot) {
    const stops = (mid, much, far, end) => `<stop offset='0' stop-color='${mid}' stop-opacity='${much}'/><stop offset='1' stop-color='${far}' stop-opacity='${end}'/>`;
    let out = `<defs><radialGradient id='on'>${stops("#f1f4e4", .9, "#949a87", 1)}</radialGradient><radialGradient id='off'>${stops("#5a6051", .6, "#0b0d0a", 0)}</radialGradient></defs>`;
    ["tile", "grow", "close"].forEach((name, i) => {
        const x = 5 + 57 * i, lit = i === hot;
        out += rect(x, 3, 52, 37, lit ? "#b3b9a5" : "#0b0d0a") + rect(x, 3, 52, 37, lit ? "url(#on)" : "url(#off)") + `<path d='${signs[name]}' transform='translate(${x + 26} 21.5)' fill='none' stroke='${lit ? "#0a0a08" : "#f1f4e4"}' stroke-width='3'/>`;
    });
    return svg(0, 0, 176, 43, out + front(s, 176, [0, 1, 2].map(i => ({ x: 5 + 57 * i, w: 52, ring: i === hot ? s.acc : "#949a87", shine: .75 }))));
}
