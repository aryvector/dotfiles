.pragma library

// What is printed above a tiled window: the paper band with its name, a border of vine, a book and three ribbons. Every function
// gives a picture for Image: { w, h, source }.

function svg(x, y, w, h, body) { return { w, h, source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}' viewBox='${x} ${y} ${w} ${h}'>${body.replace(/#(?:[0-9a-f]{2})?([0-9a-f]{6})/gi, "%23$1")}</svg>` } }
function fill(d, ink, more = "") { return `<path d='${d}' fill='${ink}' ${more}/>` }
function line(d, ink, thick, more = "") { return `<path d='${d}' fill='none' stroke='${ink}' stroke-width='${thick}' ${more}/>` }

// The band goes round the sheet: it folds away under the edge at the left, its loose end is cut at a slant. Of a window that is not
// in use only its place is left. It begins 9 before the window, 39 above it.
function band(w, on, c) {
    if (!on) return svg(-9, -39, w + 9, 39, fill(`M0 0V-34H${w - 6}L${w - 18} 0z`, c.ghost) + line(`M8 -29.5H${w - 16}M8 -4.5H${w - 24}`, c.dots, 1, "stroke-dasharray='2.4 3'"));
    return svg(-9, -39, w + 9, 39, fill("M-9 -34L0 -39V-4L-9 0z", "#5f7a00") + fill(`M0 -39H${w}L${w - 15} 0H0z`, c.obi) + fill("M0 -39H5V0H0z", "#a8d900")
        + line(`M9 -33.5H${w - 10}M9 -5.5H${w - 20}`, "#2c3900", 1.2, "stroke-dasharray='2.6 3.2'"));
}

// One length of the vine, 72 by 30, that prints without a seam: a stem in two waves, leaf up, leaf down, tendrils and berries.
function vine(ink, ground) {
    let body = line("M0 0C9 -9 27 -9 36 0S63 9 72 0", ink, 1.5);
    for (const [f, x, y] of [[1, 15, -6.7], [-1, 51, 6.7]]) {
        body += `<g transform='translate(${x} ${y}) scale(1 ${f}) rotate(10)'>` + fill("M0 0C1.6 -6.4 7.4 -10.6 15.4 -10.4C14.8 -3.4 9.6 1.4 2.6 1.6C1.4 1.6 .4 1 0 0z", ink) + line("M1 .4C4.4 -4 8.4 -7.2 13.6 -9.2", ground, 0.9) + "</g>"
            + line(`M${x - 6} ${y + f * 1.4}C${x - 8} ${y + f * 8} ${x - 1} ${y + f * 13} ${x + 5} ${y + f * 10.4}C${x + 8.6} ${y + f * 8.4} ${x + 7} ${y + f * 4.6} ${x + 4} ${y + f * 5.6}`, ink, 1.2)
            + `<circle cx='${x - 9}' cy='${y - f * 3.4}' r='1.9' fill='${ink}'/><circle cx='${x - 13.4}' cy='${y - f * 0.2}' r='1.4' fill='${ink}'/>`;
    }
    return svg(0, -15, 72, 30, body);
}

// The book, seen from its head, 148 wide with its spine at 72. In use it lies open; the leaf that turns is a picture of its own.
function open(paper, lines, ground) {
    let body = "";
    for (const side of [-1, 1]) {
        let half = fill("M0 -5C2 -17 10 -23.6 25 -22.4C40 -21.2 54 -16.4 70 -16.8L72 -4.4C54 -3.6 38 -7.6 24 -8.4C12 -9 4 -7 0 -1.6z", paper);
        for (let i = 0; i < 6; i++) half += line(`M0 ${-4.4 + i * 0.5}C${2 + i * 0.5} ${-15.5 + i * 1.9} 10 ${-21.6 + i * 2.2} 25 ${-20.6 + i * 2.1}C40 ${-19.4 + i * 2.1} 54 ${-14.8 + i * 2} ${70 + i * 0.3} ${-15.2 + i * 2}`, lines, 0.7);
        body += `<g transform='scale(${side} 1)'>${half}${fill("M0 0C5 -5 13 -7 24 -6.4C38 -5.6 54 -1.8 74 -2.6V0z", lines)}</g>`;
    }
    body += line("M1 -5C3 -19 12 -28.6 33 -30.4", paper, 2.4) + line("M3.4 -9C7 -20 15 -26.4 33 -28.6", lines, 0.8);
    return svg(-74, -42, 148, 42, body + fill("M-3 -5.4C-2 -1.8 2 -1.8 3 -5.4L2 0H-2z", ground));
}
function leaf(obi) {
    return svg(-74, -42, 148, 42, line("M0 -4C2 -21 1 -33 -9 -37.6C-15 -40.2 -22 -39.6 -31 -34.4", obi, 3.6) + line("M-2 -8C-.4 -22 -1.6 -31.4 -10.4 -35.4C-15.6 -37.6 -21.4 -37 -29.6 -32.4", "#5f7a00", 1));
}
function shut(cover, paper, lines, mark) {
    let body = fill("M8 -13H142V-2H8z", paper);
    for (let i = 0; i < 7; i++) body += line(`M14 ${-11.4 + i * 1.5}H139`, lines, 0.7);
    return svg(0, -42, 148, 42, body + fill("M144 -15.4H12C5 -15.4 2 -12 2 -8S5 -.4 12 -.4H144V-2.8H13C8.4 -2.8 6 -5 6 -8S8.4 -13 13 -13H144z", cover) + fill("M104 -14.6C114 -18.6 120 -18.6 128 -16.4L135 -14.6L132.6 -19.8L139 -19.6C128 -25 114 -24 102 -14.8z", mark));
}

// A ribbon out of the book with the sign of a button, 38 wide. The one under the mouse is longer.
const signs = {
    min: ["M-6.6 -2.8H2.800V6.600H-6.600z M-2.8 -2.800V-6.600H6.600V2.800H2.8"],
    max: ["M-6.6 -6.6H6.600V6.600H-6.600z", "M-6.6 -6.6H6.600V-3.300H-6.600z"],
    close: ["M-6.6 -6.6L6.6 6.600M6.6 -6.600L-6.6 6.6"]
};
function ribbon(name, cloth, top, seam, ink, long) {
    const y = long ? 0 : -5, [stroke, solid] = signs[name];
    return svg(0, -42, 38, 42, fill(`M0 -42H38V${y}L19 ${y - 7}L0 ${y}z`, cloth) + fill("M0 -42H38V-39H0z", top) + line(`M3.5 -39V${y - 3.6}M34.5 -39V${y - 3.6}`, seam, 1)
        + `<g transform='translate(19 -23)'>${line(stroke, ink, 2.2)}${solid ? fill(solid, ink) : ""}</g>`);
}
