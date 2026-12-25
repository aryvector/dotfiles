.pragma library

// The letter that picks an app, the same one that Super opens it with. Windows of other apps get the letters nobody has.
const LETTER = { brave: "B", kitty: "T", dolphin: "E", code: "C", editor: "N", steam: "G", heroic: "H", blender: "R", obs: "O", mpv: "M", bitwarden: "K", claude: "I" };
const FREE = "JLUP";
// emblems: of all windows in the order they were last used. Returns their letters, "" when none is left.
function letters(emblems) {
    let n = 0;
    return emblems.map(e => LETTER[e] ?? FREE[n++] ?? "");
}

// ---- the switcher: bands of windows, and what is left between them is hers.
const H = 1440, HEAD = 48, FOOT = 36, PAD = 14, CORNER = 312;      // CORNER: room for the mark and the keys beside the first band
// How tightly a band is laid: from as in the design to as it must be. min: the narrowest cell, low: the lowest window.
const WAYS = [{ gap: 26, num: 104, min: 184, low: 150 }, { gap: 18, num: 90, min: 132, low: 90 }, { gap: 14, num: 64, min: 100, low: 50 }];

const scaled = (w, h) => { const s = Math.min(h / w.h, h * 16 / 9 / w.w, 1); return { w: Math.round(w.w * s), h: Math.round(w.h * s) } };
const room = (w, h, way) => Math.max(scaled(w, h).w, way.min);
const long = (groups, h, way) => groups.reduce((a, g) => a + way.num + g.windows.reduce((b, w) => b + room(w, h, way) + way.gap, 0), PAD);
const band = h => h + HEAD + FOOT + 2 * PAD;

// spaces: one list of { w, h } for each workspace, in order. wide: the screen, 1440 high.
// 1. One band at the bottom, as long as its windows are not smaller than in two; up to 5 always. Else two, top and
//    bottom: the workspaces are split where the smaller band comes out largest. A workspace is cut in two only when that gains more than 12.
// 2. In a band every window is fitted whole into a cell as high as the band and at most 16:9 wide, never above true size.
//    The band is as high as fits the screen, up to 258, or 360 for a single one, so she keeps at least 600.
// Returns { cells: [[{ x, y, w, h, cell }]], marks: [{ space, x, y, w, h, to }], top, bottom, corner, left }: y of the window
// itself; `to` where the last window of that workspace ends; top and bottom of her band; where the corner stands; and what is left.
function arrange(spaces, wide) {
    const all = [];
    spaces.forEach((list, space) => list.forEach((w, n) => all.push({ space, n, w })));
    const group = part => [...new Set(part.map(p => p.space))].map(space => ({ space, places: part.filter(p => p.space === space), windows: part.filter(p => p.space === space).map(p => p.w) }));
    let most = 360;
    // A higher band is never shorter: the highest one that fits is found by halving. Trying them all took a second with 25 windows.
    const height = (groups, width, way) => {
        if (long(groups, way.low, way) > width) return 0;
        let fits = way.low, not = most + 1;
        while (not - fits > 1) { const h = (fits + not) >> 1; if (long(groups, h, way) <= width) fits = h; else not = h }
        return fits;
    };
    const two = all.length > 5 && height(group(all), wide - CORNER, WAYS[0]) < 258;
    if (two) most = 258;

    let upper = [], lower = group(all), high = 0, low = 0, way;
    for (way of WAYS) {
        if (!two) low = height(lower, wide - CORNER, way);
        else {
            let best = -Infinity;
            for (let i = 1; i < all.length; i++) {
                const t = group(all.slice(0, i)), b = group(all.slice(i)), a = height(t, wide - CORNER, way), c = height(b, wide - 28, way);
                const score = Math.min(a, c) - (all[i - 1].space === all[i].space ? 12 : 0);
                if (a && c && score > best) { best = score; upper = t; lower = b; high = a; low = c }
            }
        }
        if (low) break;
    }
    low = low || WAYS[2].low;
    const cells = spaces.map(() => []), marks = [];
    const lay = (groups, y, h, x) => {
        const base = y + band(h) - PAD - FOOT;
        for (const g of groups) {
            marks.push({ space: g.space, x, y, w: way.num, h: band(h) });
            x += way.num;
            for (const p of g.places) {
                const f = scaled(p.w, h), cell = room(p.w, h, way);
                cells[p.space][p.n] = { x, y: base - f.h, w: f.w, h: f.h, cell };
                x += cell + way.gap;
            }
            marks[marks.length - 1].to = x;
        }
        return x;
    };
    const top = two ? band(high) : 0, bottom = H - band(low), start = wide - long(lower, low, way);
    const end = two ? lay(upper, 0, high, 0) : 0;
    lay(lower, bottom, low, start);
    const corner = two ? { x: Math.max(end + 12, wide - CORNER + 14), y: 0 } : { x: 56, y: bottom };
    // The widest piece of the wound that is left, for the clock.
    const left = [{ x: CORNER + 40, y: bottom, w: start - CORNER - 80, h: H - bottom }];
    if (two) left.splice(0, 1, { x: 20, y: bottom, w: start - 40, h: H - bottom }, { x: end + 20, y: 0, w: corner.x - end - 40, h: top });
    return { cells, marks, top, bottom, corner, left: left.sort((a, b) => b.w - a.w)[0] };
}
