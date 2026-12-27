.pragma library
// Where the windows hang in the switcher: by workspace, each whole and in its own shape, in as few rows as they stay large in.
const LETTER = { brave: "B", kitty: "T", dolphin: "E", code: "C", editor: "N", steam: "G", heroic: "H", blender: "R", obs: "O", mpv: "M", bitwarden: "K", claude: "I" };
const FREE = "JLUP";
// emblems: of all windows in the order they were last used. The letter that Super opens the app with, or one that nobody has.
function letters(emblems) {
    let n = 0;
    return emblems.map(e => LETTER[e] ?? FREE[n++] ?? "");
}

const GAP = 26, BETWEEN = 62, LOW = 100;        // between windows, between workspaces, and the narrowest place: its name must be readable
// groups: [[{ w, h }]] the sizes. Returns { cells: [[{ x, y, w, h, room }]], cords: [{ group, x, y, to }], head }
function hang(groups, wide, top, bottom) {
    for (let tall = 278; ; tall -= 6) {
        const rows = [[]], room = wide - 120;
        let x = 0;
        groups.forEach((group, g) => group.forEach((size, i) => {
            const k = Math.min(tall / size.h, tall * 1.16 * (size.w > 2000 ? 1.25 : 1) / size.w, 1), w = size.w * k, h = size.h * k, place = Math.max(w, LOW);
            let gap = !rows[rows.length - 1].length ? 0 : i ? GAP : BETWEEN;
            if (x + gap + place > room && x) { rows.push([]); x = 0; gap = 0 }
            rows[rows.length - 1].push({ g, i, x: x + gap, w, h, room: place });
            x += gap + place;
        }));
        const head = rows.length > 1 ? 100 : 144, high = rows.length * (head + tall) + (rows.length - 1) * 22;
        if (high > bottom - top && tall > 40) continue;
        const cells = groups.map(() => []), cords = [];
        rows.forEach((row, r) => {
            if (!row.length) return;
            const last = row[row.length - 1], from = (wide - last.x - last.room) / 2, y = top + r * (head + tall + 22);
            for (const one of row) {
                cells[one.g][one.i] = { x: from + one.x, y: y + head, w: one.w, h: one.h, room: one.room };
                const cord = cords[cords.length - 1];
                if (cord?.group === one.g && cord.y === y) cord.to = from + one.x + one.room; else cords.push({ group: one.g, x: from + one.x, y, to: from + one.x + one.room });
            }
        });
        return { cells, cords, head };
    }
}
