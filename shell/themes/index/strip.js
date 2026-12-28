.pragma library
// The pieces of the strip above a window (Strip.qml), as pictures. y goes from -42 to 0, the edge of the window. Colours are #rrggbb.
// The printer's fist, 104 wide, engraved. It points left.
const HAND = "M4.6 -30.6C2.2 -30.2 1.2 -28.4 1.4 -26.4C1.6 -24.4 3 -23 5.2 -22.8L30 -21.4C26.6 -20.4 25 -18.6 25.2 -16.4C25.4 -14.6 26.6 -13.4 28.4 -12.8C26.6 -11.8 26 -10.2 26.4 -8.4C26.8 -6.8 28.2 -5.8 30.2 -5.6C29.4 -4.6 29.4 -3.2 30.4 -2.2C31.4 -1.2 33 -.8 35 -.8L56 -1.4C62 -1.8 67 -4 72 -7L72 -31C66 -31.6 61 -33.4 57 -36.4C52 -39.8 47 -41.4 42.4 -41.2C38.8 -41 36.4 -39.6 36.6 -37.8C36.8 -36.2 38.6 -35.6 41 -35.2C43.6 -34.6 45 -33.6 45.6 -32.2L4.6 -30.6Z";
const LINES = "M30 -21.4L42 -20.8C45 -20.4 46.6 -19 46.6 -17M28.4 -12.8L41 -12.4C44 -12.2 45.4 -11.2 45.6 -9.6M30.2 -5.6L40 -5.4C42.4 -5.2 43.6 -4.6 44 -3.4M45.6 -32.2C46.6 -29.6 49 -27.6 52.4 -26.8";
const NAIL = "M4.8 -29.4C7 -29.2 8.2 -28 8 -26.4C7.8 -25.2 6.6 -24.6 5 -24.6";
const SHADE = "M12.0 -23.4l3 -.1M15.6 -23.4l3 -.1M19.2 -23.4l3 -.1M22.8 -23.4l3 -.1M26.4 -23.4l3 -.1M30.0 -23.4l3 -.1M33.6 -23.4l3 -.1M37.2 -23.4l3 -.1M40.8 -23.4l3 -.1M49.0 -3.4l4.6 -6.4M51.9 -3.8l4.8 -7.3M54.8 -4.1l5.1 -8.2M57.7 -4.4l5.3 -9.1M60.6 -4.8l5.6 -10.0M63.5 -5.2l5.8 -10.9M66.4 -5.5l6.1 -11.8M69.3 -5.8l6.3 -12.7M44.0 -39.4l2.4 3.2M47.4 -38.2l2.4 3.5M50.8 -37.0l2.4 3.8M54.2 -35.8l2.4 4.1M57.6 -34.6l2.4 4.4M31.0 -14.6l3.2 -.1M32.0 -7.2l2.8 -.1M34.0 -14.6l3.2 -.1M35.0 -7.2l2.8 -.1M37.0 -14.6l3.2 -.1M38.0 -7.2l2.8 -.1M40.0 -14.6l3.2 -.1M41.0 -7.2l2.8 -.1";
const CUFF = "M70.6 -34.4L78.4 -34.8L79.4 -2.6L71.4 -3Z";
const SLEEVE = "M78 -38.4L104 -40.4V1H79.4Z";
const SEAMS = "M83 -36.2L84.2 -1M100 -36L100 -1";
const FOLDS = "M87.0 -35.6V-1M90.1 -35.6V-1M93.2 -35.6V-1M96.3 -35.6V-1";

const signs = {
    tile: "M-7 -2.94H2.94V7H-7ZM-2.94 -2.94V-7H7V2.94H2.94",
    grow: "M-7 -7H7V7H-7ZM-7 -5.5H7",
    close: "M-7 -7L7 7M7 -7L-7 7"
};
function svg(x, y, w, h, body) { return "data:image/svg+xml," + encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='${w}' height='${h}' viewBox='${x} ${y} ${w} ${h}'>${body}</svg>`) }

// In use an engraving with a sleeve in the colour of the theme, asleep only its lines.
function fist(on, paper, cuff, edge) {
    const line = (d, w) => `<path d='${d}' fill='none' stroke='${edge}' stroke-width='${w}' stroke-linecap='round'/>`, part = (d, fill) => `<path d='${d}' fill='${fill}' stroke='${edge}' stroke-width='1.7' stroke-linejoin='round' stroke-linecap='round'/>`;
    return svg(0, -42, 106, 42, part(HAND, paper) + line(LINES, 1.2) + line(NAIL, 1) + (on ? line(SHADE, .95) : "") + part(CUFF, paper) + (on ? `<circle cx='75' cy='-9' r='1.5' fill='${edge}'/>` : "") + part(SLEEVE, cuff) + (on ? line(SEAMS, 1) + line(FOLDS, .8) : ""));
}
// A card of the drawer that stands up, the one under the mouse a little higher.
function card(name, hot, fill, rim, ink) {
    const y = hot ? -40 : -34;
    return svg(-1, -42, 54, 42, `<path d='M0 0L6 ${y}H46L52 0Z' fill='${fill}' stroke='${rim}' stroke-width='1.4'/><path d='${signs[name]}' transform='translate(26 ${y / 2 + 1})' fill='none' stroke='${ink}' stroke-width='2'/>`);
}
