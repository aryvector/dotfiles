.pragma library
// The pieces of the strip above a window (Strip.qml), as pictures. `s` holds the colours, see there.

function svg(w, h, body) { return "data:image/svg+xml," + encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}'>${body}</svg>`) }
function rect(x, y, w, h, fill, more) { return `<rect x='${x}' y='${y}' width='${w}' height='${h}' fill='${fill}' ${more || ""}/>` }
// A plate with two corners milled off.
function cut(x, y, w, h, c, d) { return `M${x + c} ${y}H${x + w}V${y + h - d}L${x + w - d} ${y + h}H${x}V${y + c}Z` }

// 120 of the heading tape: nine small ticks and the long one where a number stands.
function ticks(s) {
    let out = "";
    for (let i = 0; i < 10; i++) out += i === 5 ? rect(65, 0, 2, 9, s.tick) : rect(i * 12 + 5.25, 0, 1.5, i ? 5 : 7, s.small);
    return svg(120, 27, out);
}
function mark(s) { return svg(16, 42, `<path d='M1 7h14l-7 11z' fill='${s.mark}'/>` + rect(7, 16, 2, 24, s.mark, "opacity='.9'")) }
function screw(s) { return svg(8, 8, `<circle cx='4' cy='4' r='3.6' fill='${s.hole}'/><circle cx='4' cy='4' r='2.9' fill='${s.screw}'/>` + rect(1.4, 3.4, 5.2, 1.2, s.slot)) }

function house(s) { return svg(170, 42, `<path d='${cut(1, 1.5, 168, 42, 9, 0)}' fill='${s.house}' stroke='${s.rim}' stroke-width='1.5'/>` + rect(10, 7, 150, 35, s.pit)) }
// Stripes of warning paint with a lip at the lower edge.
function shutter(s) {
    let out = rect(0, 0, 150, 35, s.dark);
    for (let x = -44; x < 150; x += 22) out += `<path d='M${x} 35l35 -35h11l-35 35z' fill='${s.paint}'/>`;
    return svg(150, 37, out + rect(0, 30, 150, 5, s.lip) + rect(0, 30, 150, 1.2, s.shine) + rect(0, 35, 150, 2, "#000000", "opacity='.7'"));
}
const signs = {
    tile: "M-6.6 -2.8H2.8V6.6H-6.6ZM-2.8 -2.8V-6.6H6.6V2.8H2.8",
    grow: "M-6.6 -6.6H6.6V6.6H-6.6ZM-6.6 -5.2H6.6",
    close: "M-6.6 -6.6L6.6 6.6M6.6 -6.6L-6.6 6.6"
};
// how: "off", "lit" shows its sign, "hot" shines all over
function lamp(s, name, how) {
    const col = name === "close" ? s.warn : s.acc, ink = how === "lit" ? col : how === "hot" ? s.onHot : s.dead;
    let out = rect(0, 0, 48, 32, s.pit) + rect(1.5, 1.5, 45, 29, s.frame) + rect(3.5, 3.5, 41, 25, how === "lit" ? s.lit : how === "hot" ? col : s.off);
    if (how === "lit") out += `<defs><radialGradient id='g'><stop offset='0' stop-color='${col}' stop-opacity='.34'/><stop offset='1' stop-color='${col}' stop-opacity='0'/></radialGradient></defs>` + rect(3.5, 3.5, 41, 25, "url(#g)") + rect(3.5, 3.5, 41, 1.4, col, "opacity='.55'");
    if (how === "hot") out += rect(3.5, 3.5, 41, 2, s.glint);
    return svg(48, 32, out + `<path d='${signs[name]}' transform='translate(24 16)' fill='none' stroke='${ink}' stroke-width='2.6'/>`);
}
