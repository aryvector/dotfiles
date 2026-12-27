.pragma library

// The letter that picks an app, the same one that Super opens it with. Windows of other apps get the letters nobody has.
const LETTER = { brave: "B", kitty: "T", dolphin: "E", code: "C", editor: "N", steam: "G", heroic: "H", blender: "R", obs: "O", mpv: "M", bitwarden: "K", claude: "I" };
const FREE = "JLUP";
function letters(emblems) {
    let n = 0;
    return emblems.map(e => LETTER[e] ?? FREE[n++] ?? "");
}

// What stands around the picture of a window, the narrowest one, the room between two, and the room of a printed number.
const PAD = 10, HEAD = 72, LEAST = 260, GAP = 40, DOWN = 40, MARK = 250;

// spaces: one list of { w, h } for each workspace, in order. Lays every window whole into rows of one height, as high as fits
// into wide x high. Returns { cells: [[{ x, y, w, h, cell }]], marks: [{ space, x, y }] }: x, y, w, h of the picture itself, and how
// broad the label around it is. None is larger than it really is.
function arrange(spaces, wide, high) {
    const fit = (w, h) => { const s = Math.min(1, h / w.h, 1.9 * h / w.w); return { w: Math.round(w.w * s), h: Math.round(w.h * s) } };
    const rows = h => {
        const all = [[]];
        let x = 0;
        spaces.forEach((list, space) => list.forEach((w, n) => {
            const size = fit(w, h), cell = Math.max(LEAST, size.w + 2 * PAD), mark = n ? 0 : MARK;
            if (x && x + GAP + mark + cell > wide) { all.push([]); x = 0 }
            const at = x ? x + GAP : 0;
            all[all.length - 1].push({ space, n, at: at + mark, cell, mark: !n, w: size.w, h: size.h });
            x = at + mark + cell;
        }));
        return all;
    };
    const tall = (list, h) => list.length * (h + HEAD + PAD) + (list.length - 1) * DOWN;
    const fits = h => { const list = rows(h); return tall(list, h) <= high && list.every(row => { const last = row[row.length - 1]; return !last || last.at + last.cell <= wide }) };
    let low = 60, top = 760;
    while (top - low > 1) { const h = (low + top) >> 1; if (fits(h)) low = h; else top = h }
    const cells = spaces.map(() => []), marks = [], list = rows(low);
    // A row is only as high as the highest window in it.
    const heights = list.map(row => Math.max(1, ...row.map(p => p.h)));
    let y = (high - heights.reduce((sum, h) => sum + h + HEAD + PAD, 0) - (list.length - 1) * DOWN) / 2;
    list.forEach((row, i) => {
        const last = row[row.length - 1], left = last ? (wide - last.at - last.cell) / 2 : 0;
        for (const p of row) {
            const x = left + p.at, down = y + (heights[i] - p.h) / 2;
            cells[p.space][p.n] = { x: Math.round(x + (p.cell - p.w) / 2), y: Math.round(down + HEAD), w: p.w, h: p.h, cell: Math.round(p.cell), left: Math.round(x) };
            if (p.mark) marks.push({ space: p.space, x: Math.round(x - MARK), y: Math.round(y + (heights[i] + HEAD + PAD) / 2) });
        }
        y += heights[i] + HEAD + PAD + DOWN;
    });
    return { cells, marks };
}
