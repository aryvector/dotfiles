.pragma library

// The number of every window on its workspace: tiled ones from left to right and down, then the floating ones in the
// order they came. hypr.lua counts the same way. windows: toplevels of one workspace.
function numbered(windows) {
    const o = w => w.lastIpcObject, at = w => o(w).at ?? [0, 0];
    return [...windows].sort((a, b) => !!o(a).floating - !!o(b).floating
        || (o(a).floating ? String(o(a).stableId).localeCompare(String(o(b).stableId)) : at(a)[0] - at(b)[0] || at(a)[1] - at(b)[1]));
}

// The colours of the nine workspaces: the grey wedge, with sulphur in the middle.
function bars(wedge, wound) { return [...wedge.slice(0, 4), wound, ...wedge.slice(4)] }

// ---- the switcher. Every window has a fixed place in the two columns beside the circle.
const COL = 492, HEAD = 63, CAP = HEAD + 3, GAP = 14, H = 1320, MOST = 531;      // HEAD: the strip above a window, its title and the border

// spaces: one list of { w, h, float } for each workspace, in order.
// 1. A workspace is never split over the two columns: they fill the left one until half of the rows are there. Only one
//    that is alone has both.
// 2. Each window gets a row. When a column would need more than four, tiled neighbours narrower than half a screen share
//    one; when it would still need more than six, any two do, then any three, and so on.
// 3. A window is fitted whole into its cell, never above true size.
// Returns { cells: [[{ side, x, y, w, h, cell }]], edges: [{ space, side, y, h }] }; x from the left end of the column, y from its top.
function arrange(spaces, wide) {
    const half = w => !w.float && w.w < 0.6 * wide;
    const rowsOf = (list, many) => {
        const rows = [];
        for (const w of list) {
            const last = rows[rows.length - 1];
            if (last && (many > 2 ? last.length < many - 1 : many === 2 && last.length === 1 && half(w) && half(last[0]))) last.push(w); else rows.push([w]);
        }
        return rows;
    };
    const deal = many => {
        let groups = spaces.map((list, space) => ({ space, rows: rowsOf(list, many) }));
        if (groups.length === 1 && groups[0].rows.length > 1) {
            const rows = groups[0].rows, cut = Math.ceil(rows.length / 2);
            groups = [{ space: 0, rows: rows.slice(0, cut) }, { space: 0, rows: rows.slice(cut) }];
        }
        const total = groups.reduce((n, g) => n + g.rows.length, 0), filled = [0, 0];
        let n = 0;
        for (const g of groups) {
            g.side = n + g.rows.length / 2 <= total / 2 ? 0 : 1;
            g.first = filled[g.side];
            n += g.rows.length;
            filled[g.side] += g.rows.length;
        }
        return { groups, most: Math.max(1, ...filled) };
    };
    let { groups, most } = deal(1);
    if (most > 4) ({ groups, most } = deal(2));
    for (let many = 3; most > 6 && many < 8; many++) ({ groups, most } = deal(many));
    const h = Math.min(MOST, Math.floor((H + GAP) / most) - CAP - GAP), pitch = h + CAP + GAP, cells = spaces.map(() => []);
    for (const g of groups) g.rows.forEach((row, r) => {
        const cell = (COL - 12 * (row.length - 1)) / row.length;
        row.forEach((w, i) => {
            const s = Math.min(cell / w.w, h / w.h, 1);
            cells[g.space].push({ side: g.side, x: i * (cell + 12), y: (g.first + r) * pitch + CAP - 3, w: Math.round(w.w * s), h: Math.round(w.h * s), cell });
        });
    });
    return { cells, edges: groups.map(g => ({ space: g.space, side: g.side, y: g.first * pitch, h: g.rows.length * pitch - GAP })) };
}

// The letter that picks an app, the same one that Super opens it with. Windows of other apps get the letters nobody has.
const LETTER = { brave: "B", kitty: "T", dolphin: "E", code: "C", editor: "N", steam: "G", heroic: "H", blender: "R", obs: "O", mpv: "M", bitwarden: "K", claude: "I" };
const FREE = "JLUP";
// emblems: of all windows in the order they were last used. Returns their letters, "" when none is left.
function letters(emblems) {
    let n = 0;
    return emblems.map(e => LETTER[e] ?? FREE[n++] ?? "");
}
