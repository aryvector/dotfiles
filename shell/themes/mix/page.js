.pragma library

// Lays the windows of a workspace out as the koma of one page: rows of whole pictures, as large as the page allows and
// never larger than life. windows: [{ w, h, pic }] in key order; without `pic` a window gets a small square koma.
// Returns [{ x, y, w, h, pw, ph }]: the koma, and the picture in the middle of it. Under each is room for its caption.
const CAPTION = 46, GAP = 52, LEAST = 240;

const sum = a => a.reduce((x, y) => x + y, 0);
const width = (m, h) => Math.max(LEAST, m.pic ? m.w / m.h * Math.min(h, m.h) : Math.min(h, 360));
const rowWidth = (row, h) => sum(row.map(m => width(m, h))) + GAP * (row.length - 1);

function largest(top, fits) {
    let low = 0, high = top;
    for (let i = 0; i < 30; i++) { const h = (low + high) / 2; if (fits(h)) low = h; else high = h }
    return low;
}

function arrange(windows, W, H) {
    const n = windows.length;
    let best = null;
    // Every way to cut the row into rows: a bit for each place between two windows.
    for (let cuts = 0; n && cuts < 1 << n - 1; cuts++) {
        const rows = [[]];
        windows.forEach((m, i) => { rows[rows.length - 1].push(m); if (cuts >> i & 1 && i < n - 1) rows.push([]) });
        const own = rows.map(row => largest(Math.max(...row.map(m => m.pic ? m.h : 360)), h => rowWidth(row, h) <= W));
        const room = H - CAPTION * rows.length - GAP / 2 * (rows.length - 1);
        const cap = largest(H, h => sum(own.map(o => Math.min(o, h))) <= room);
        const heights = own.map(o => Math.min(o, cap));
        const shown = [].concat(...rows.map((row, r) => row.filter(m => m.pic).map(m => [Math.min(1, heights[r] / m.h), m.w * m.h])));
        const score = Math.min(1, ...shown.map(s => s[0])) + sum(shown.map(s => s[0] * s[0] * s[1])) / (W * H) / 4;
        if (!best || score > best.score) best = { rows, heights, score, spare: room - sum(heights) };
    }
    const cells = [];
    if (!best) return cells;
    let y = best.spare / 2;
    best.rows.forEach((row, r) => {
        const h = best.heights[r];
        let x = (W - rowWidth(row, h)) / 2;
        for (const m of row) {
            const w = width(m, h), ph = Math.min(h, m.h);
            cells.push({ x, y, w, h, pw: m.pic ? m.w / m.h * ph : 0, ph: m.pic ? ph : 0 });
            x += w + GAP;
        }
        y += h + CAPTION + GAP / 2;
    });
    return cells;
}
