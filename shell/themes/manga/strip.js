.pragma library
// The pieces of the strip above a window (Strip.qml). y goes from -44 to 0, the edge of the window. Colours are #rrggbb.
const RAYS = "M0 -3.32L815.58 -11.3L0 1.02ZM60.94 -4.56L713.04 -11.13L60.94 -2.73ZM75.59 -6.96L927.46 -14.57L75.59 -5.44ZM0 -10.28L324.74 -10.81L0 -6.33ZM5.03 -13.69L1003.67 -17.12L5.03 -9.21ZM73.87 -14.48L421.32 -15.37L73.87 -13.23ZM0 -17.03L593 -17.63L0 -15.18ZM3.61 -19.43L603.06 -18.84L3.61 -16.73ZM62.29 -23.04L862.21 -20.7L62.29 -20.14ZM0 -24.82L596.66 -22.27L0 -22.68ZM119.48 -28.61L950.76 -22.58L119.48 -25ZM27.56 -28.81L486.79 -25.57L27.56 -27.37ZM0 -33.38L744.66 -25.77L0 -29.3ZM114.97 -33.76L901.95 -25.46L114.97 -32.56ZM109.23 -37.59L802.6 -27.48L109.23 -33.05ZM0 -39.79L311.67 -34.39L0 -36.45ZM32.37 -42.41L618.62 -32.76L32.37 -40.08Z";      // in 1000 x 42, above the lower edge
// "DON": per sign how it stands and its shape.
const DON = [
    ["translate(-150 1) rotate(-9) scale(1.12 1)", "M41.44 -8.42Q32.38 -11.82 19.9 -14.4L18.14 0.23H5.17Q6.42 -7.5 7.42 -15.23Q8.41 -22.95 9.8 -34.55H22.32L21.17 -25.02Q27.16 -24.29 34.18 -22.82Q41.2 -21.34 47.02 -19.64Q45.16 -17.16 44.04 -14.74Q42.93 -12.33 41.44 -8.42ZM42.03 -24.43Q41.68 -27.65 40.26 -31.56L44.08 -32.71Q45.38 -29.3 45.9 -25.62ZM37.06 -22.91Q36.62 -26.5 35.25 -30.04L39.07 -31.19Q40.47 -27.55 40.89 -24.1Z"],
    ["translate(-92 -1) rotate(5) scale(1.16 1)", "M2.09 -9.72Q9.57 -9.72 14.58 -10.7Q19.6 -11.68 23.39 -13.92Q26.84 -15.96 29.06 -19.8Q31.28 -23.64 32.66 -29.52Q34.96 -28.68 37.23 -28.06Q39.49 -27.44 42.8 -26.64Q40.94 -19.2 37.73 -14.56Q34.51 -9.92 29.48 -6.64Q24.96 -3.68 19.21 -2.08Q13.46 -0.48 5.17 0.28Q4.68 -2.96 4.08 -5.18Q3.49 -7.4 2.09 -9.72ZM18.8 -16.04Q14.07 -17.88 11.13 -18.76Q8.2 -19.64 2.89 -20.72Q4.98 -22.52 7.23 -24.94Q9.48 -27.36 10.6 -28.96Q15.47 -27.56 19.27 -26.24Q23.07 -24.92 26.91 -23.24Z"],
    ["translate(-40 0) rotate(11) scale(1.2 1)", "M17.88 -37.44Q17.5 -34.22 16.16 -25.1Q15.9 -23.66 15.82 -22.99Q14.04 -16.22 13.2 -11.18H4.32Q4.68 -16.22 4.54 -22.99L4.74 -25.1Q5.34 -32.5 5.93 -37.44ZM12.84 0.96H1.71L2.73 -7.58H13.87Z"],
];
const signs = {
    tile: "M-7.5 -3.15H3.15V7.5H-7.5ZM-3.15 -3.15V-7.5H7.5V3.15H3.15",
    grow: "M-7.5 -7.5H7.5V7.5H-7.5ZM-7.5 -5.1H7.5",
    close: "M-7.5 -7.5L7.5 7.5M7.5 -7.5L-7.5 7.5"
};
// The three panels of a page, no gutter is straight, and the middle of each.
const panels = [["M-160 -42H-106L-113 0H-160Z", -134.5], ["M-101 -42H-54L-49 0H-108Z", -78], ["M-49 -42H-2V0H-44Z", -24]];

function svg(x, y, w, h, body) { return "data:image/svg+xml," + encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}' viewBox='${x} ${y} ${w} ${h}'>${body}</svg>`) }

// Drawn by hand: a long balloon, no side quite straight, its tail down into the window.
function balloon(w, y0, y1) {
    const m = (y0 + y1) / 2;
    return `M20 ${y0 + 1}C${w * .3} ${y0 - 2} ${w * .7} ${y0 + 1.5} ${w - 22} ${y0}C${w - 6} ${y0 + 1} ${w + 1} ${m - 7} ${w} ${m + 1}C${w - 1} ${m + 9} ${w - 8} ${y1 - 1} ${w - 24} ${y1}C${w * .75} ${y1 + 1.5} ${w * .5} ${y1 - 1} 50 ${y1}C46 ${y1 + 4} 40 ${y1 + 9} 30 ${y1 + 14}C34 ${y1 + 8} 34 ${y1 + 4} 33 ${y1}C28 ${y1} 24 ${y1} 19 ${y1 - 1}C6 ${y1 - 2} 0 ${m + 7} 1 ${m - 1}C2 ${m - 9} 8 ${y0 + 1} 20 ${y0 + 1}Z`;
}
// A screen of dots from x0 to x1 that grows from `small` to `big`. None reaches over the line top(x).
function tone(x0, x1, y0, y1, ink, big, small, top) {
    let d = "";
    for (let y = y0, j = 0; y <= y1; y += 3.5, j++) for (let x = x0 + (j % 2 ? 3.5 : 0); x <= x1; x += 7) {
        const q = Math.min(small + (big - small) * (x - x0) / (x1 - x0), y - top(x) + 1);
        if (q > 0.55) d += `M${(x - q).toFixed(1)} ${y}a${q.toFixed(2)} ${q.toFixed(2)} 0 1 0 ${(2 * q).toFixed(2)} 0a${q.toFixed(2)} ${q.toFixed(2)} 0 1 0 ${(-2 * q).toFixed(2)} 0Z`;
    }
    return `<path d='${d}' fill='${ink}'/>`;
}
// In use: the last 420 before the sound, where the paper fills with the spot colour. Its upper edge goes on from -39.5.
function burst(paper, spot) {
    return svg(0, -44, 420, 44, `<path d='M0 -39.5L420 -42V0H0Z' fill='${paper}'/>` + tone(0, 430, -44, 0, spot, 4.4, .3, x => -39.5 - x / 168));
}
function don(paper, ink, spot) {
    const layer = (more, shift) => DON.map(([at, d]) => `<path transform='${shift || ""}${at}' d='${d}' stroke-linejoin='round' ${more}/>`).join("");
    return svg(-170, -44, 172, 44, `<rect x='-170' y='-42' width='172' height='42' fill='${paper}'/>` + tone(-170, 4, -44, 0, spot, 4.4, 4.4, () => -42) + `<path d='M-170 -42H0V0' fill='none' stroke='${ink}' stroke-width='3'/>`
        + layer(`fill='${spot}' stroke='${spot}' stroke-width='9'`, "translate(5 3) ") + layer(`fill='${ink}' stroke='${ink}' stroke-width='8.5'`) + layer(`fill='${paper}' stroke='${paper}' stroke-width='4'`) + layer(`fill='${ink}'`));
}
// Asleep: an even night, a little lighter to the right.
function dusk(dot) { return svg(0, -30, 1000, 30, tone(0, 1000, -27, -2, dot, 2.1, .3, () => -44)) }
// `hot`: which of the panels is under the mouse, -1 for none. Its lines are drawn first: the others and the gutters cover what goes too far.
function page(paper, ink, spot, hot) {
    const draw = i => `<path d='${panels[i][0]}' fill='${i === hot ? spot : ink}'/>`;
    let out = "";
    if (hot >= 0) {
        out += draw(hot);
        for (let k = 0; k < 22; k++) {
            const a = 2 * Math.PI * k / 22 + (k * 7 % 5 - 2) * .035, q = 17 + k * 3 % 5, at = (angle, far) => `${(panels[hot][1] + Math.cos(angle) * far).toFixed(1)} ${(-21 + Math.sin(angle) * far).toFixed(1)}`;
            out += `<path d='M${at(a, q)}L${at(a - .05, 50)}L${at(a + .05, 50)}Z' fill='${ink}'/>`;
        }
    }
    out += [0, 1, 2].filter(i => i !== hot).map(draw).join("") + `<path d='M-165 -46H2V0H-165Z${panels.map(p => p[0]).join("")}' fill='${paper}' fill-rule='evenodd'/>`;
    return svg(-165, -46, 167, 46, out + ["tile", "grow", "close"].map((name, i) => `<path d='${signs[name]}' transform='translate(${panels[i][1]} -21)' fill='none' stroke='${i === hot ? ink : paper}' stroke-width='3.2'/>`).join(""));
}
