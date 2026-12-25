.pragma library
// The mark of the site as a halftone, for a machine without a picture: a slash and the caret, W x H units with a dot every G.
// `slashes` are {x, w}: where one crosses the middle and how wide it is, `caret` is {x, y, w, h}.
function mark(W, H, G, ink, spot, slashes, caret) {
    let dots = "";
    for (let y = G / 2; y < H; y += G) for (let x = G / 2; x < W; x += G) {
        const here = x > caret.x && x < caret.x + caret.w && y > caret.y && y < caret.y + caret.h;
        let near = 0;
        for (const s of slashes) near = Math.max(near, 1 - Math.abs(x - s.x + (y - H / 2) * 0.42) / s.w);
        const r = G * (here ? 0.44 : near > 0 ? 0.1 + 0.36 * Math.min(1, near * 1.7) : 0.07);
        dots += `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${r.toFixed(1)}"${here ? ` fill="${spot}"` : ""}/>`;
    }
    return "data:image/svg+xml;utf8," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><g fill="${ink}">${dots}</g></svg>`);
}
