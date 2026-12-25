.pragma library

// Where the members of party select stand, on a sheet 1440 high and `wide` wide. In a row of height h every window
// gets the width its own shape needs, so its picture is whole, and never above true size.
// windows: [{ w, h, pic }] in key order, at most 8. Without `pic` (Bitwarden) a member only takes the least width.
// Returns { cells: [{ x, y, w, h, plate, pw, ph, full, from, to }], hub, stage, caption, band }; what is not there is null.
// pw and ph are the picture, full its true height. from and to are the member's share of the directions around the hub, in degrees clockwise from the right: the members
// below it share the lower half turn evenly, those above it the upper half.

const K = 0.2126;                       // the lean, see Slant.qml
const X0 = 500, Y0 = 92, Y1 = 1340;     // members stand between these and 40 before the right edge
const GAP = 30, GUTTER = 96, LEAST = 260, FRONT = 100, BACK = 84;

const sum = a => a.reduce((x, y) => x + y, 0);
const shape = m => m.pic ? m.w / m.h : 0;
const widthOf = (m, h) => Math.max(LEAST, shape(m) * Math.min(h, m.h));
const rowWidth = (row, h) => sum(row.map(m => widthOf(m, h))) + GAP * (row.length - 1);

// The largest height up to 1340 for which fits(height) is true.
function largest(fits) {
    let lo = 0, hi = 1340;
    for (let i = 0; i < 40; i++) { const h = (lo + hi) / 2; if (fits(h)) lo = h; else hi = h; }
    return lo;
}

function arrange(windows, wide) {
    const n = windows.length, x1 = wide - 40, x = X0 + K * FRONT, W = x1 - x;
    if (!n) return { cells: [], hub: null, stage: null, caption: null, band: null };

    // Every row as tall as its width allows and no taller than its tallest window; all cut to one height if they do not fit.
    const plan = rows => {
        const plates = rows.map((r, i) => n > 4 && !i ? BACK : FRONT);
        const fixed = sum(plates) + (n > 1 ? GUTTER * Math.max(1, rows.length - 1) : 0);
        const own = rows.map(r => Math.min(largest(h => rowWidth(r, h) <= W), Math.max(...r.map(m => m.h))));
        const cut = largest(t => sum(own.map(h => Math.min(h, t))) <= Y1 - Y0 - fixed);
        const heights = own.map(h => Math.min(h, cut));
        if (n > 4) heights[0] = Math.min(heights[0], heights[1]);
        return {
            rows, plates, heights, fixed,
            smallest: Math.min(1, ...[].concat(...rows.map((r, i) => r.filter(m => m.pic).map(m => heights[i] / m.h)))),
            ragged: Math.max(...rows.map((r, i) => W - rowWidth(r, heights[i])))
        };
    };
    let best = plan(n > 4 ? [windows.slice(4), windows.slice(0, 4)] : [windows]);
    if (n > 1 && n < 5) {
        const two = [1, 2, 3].filter(c => c < n).map(c => plan([windows.slice(0, c), windows.slice(c)]))
            .sort((a, b) => b.smallest - a.smallest || a.ragged - b.ragged)[0];
        if (two.smallest >= 1.3 * best.smallest) best = two;
    }

    const { rows, plates, heights } = best, spare = Y1 - Y0 - best.fixed - sum(heights), front = rows.length - 1;
    const cells = [], tops = [], first = n > 4 ? [4, 0] : [0, rows[0].length];
    let y = Y0 + spare + (n > 1 && !front ? GUTTER : 0);
    rows.forEach((row, r) => {
        let left = x;
        tops.push(y);
        row.forEach((m, i) => {
            const w = widthOf(m, heights[r]), ph = Math.min(heights[r], m.h), share = 180 / row.length;
            const from = r === front ? 180 - share * (i + 1) : 180 + share * i;
            cells[first[r] + i] = { x: left, y, w, h: heights[r], plate: plates[r], pw: shape(m) * ph, ph, full: m.h, from, to: from + share };
            left += w + GAP;
        });
        y += heights[r] + plates[r] + GUTTER;
    });

    const above = spare - (front ? GUTTER : 0), ends = rows.map((r, i) => x + rowWidth(r, heights[i]) + 60), beside = Math.max(...ends), short = ends.indexOf(Math.min(...ends));
    const free = n > 4 ? W - rowWidth(rows[0], heights[0]) - 70 : 0;
    const stage = n > 1 && above >= Math.max(560, 1.5 * heights[front]) ? { x: X0, y: Y0, w: x1 - X0, h: above } : null;
    return {
        cells, stage,
        hub: n > 1 ? { x: (X0 + x1) / 2, y: tops[front] - GUTTER / 2 } : null,
        band: n > 4 ? { x: X0 - 70, y: tops[0] - 22, h: heights[0] + BACK + 44 } : null,
        caption: stage ? null
            : free >= 400 ? { x: x1 - free, y: tops[0] + 6, w: free, h: heights[0] + BACK }
            : n > 1 && above >= 300 ? { x: 1180, y: Y0 + 10, w: x1 - 1180, h: above - 20 }
            : x1 - beside >= 400 ? { x: beside, y: Y0 + spare + 40, w: x1 - beside, h: 900 }
            : x1 - ends[short] >= 400 ? { x: ends[short], y: tops[short] + 6, w: x1 - ends[short], h: heights[short] + plates[short] } : null
    };
}

// Who gets J K L M U I O P: the window in focus comes last, so J is always somewhere else to go.
function members(windows, here) { return [...windows.filter(w => w !== here), ...windows.filter(w => w === here)].slice(0, 8) }
