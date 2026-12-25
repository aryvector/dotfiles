.pragma library

// Where a window stands, in parts of the room that the bars leave on its screen: [x, y, width, height], each 0 to 1.
// null while Hyprland has not said it.
function place(w) {
    const at = w?.lastIpcObject.at, size = w?.lastIpcObject.size, m = w?.monitor;
    if (!at || !size || !m?.width) return null;
    const r = room(m), x = (at[0] - m.x - r.x) / r.w, y = (at[1] - m.y - r.y) / r.h, side = (v, most) => Math.max(0, Math.min(most, v));
    const left = side(x, 0.98), top = side(y, 0.98);
    return [left, top, side(x + size[0] / r.w, 1) - left, side(y + size[1] / r.h, 1) - top];
}
// That room, in Hyprland's own units from the corner of the screen.
function room(m) {
    const turned = m.lastIpcObject.transform % 2, [l, t, r, b] = m.lastIpcObject.reserved ?? [0, 0, 0, 0];
    const w = (turned ? m.height : m.width) / m.scale, h = (turned ? m.width : m.height) / m.scale;
    return { x: l, y: t, w: w - l - r, h: h - t - b };
}
// From left to right, then from top to bottom.
function reading(a, b) {
    const p = place(a) ?? [2, 2], q = place(b) ?? [2, 2];
    return Math.abs(p[0] - q[0]) > 0.02 ? p[0] - q[0] : p[1] - q[1];
}

// The windows of one workspace on the map, as [window, [x, y, width, height]]. Each where it stands, unless one covers
// another: then the tiled ones keep the left part and the floating ones get a column of their own, so all are whole.
function arrange(windows) {
    const known = windows.map(w => [w, place(w)]).filter(one => one[1]);
    const cover = (a, b) => Math.min(a[0] + a[2], b[0] + b[2]) - Math.max(a[0], b[0]) > 0.01 && Math.min(a[1] + a[3], b[1] + b[3]) - Math.max(a[1], b[1]) > 0.01;
    const clash = list => list.some((a, i) => a[1][2] < 0.05 || a[1][3] < 0.05 || list.some((b, j) => j > i && cover(a[1], b[1])));
    if (!clash(known)) return known;
    const loose = known.filter(one => one[0].lastIpcObject.floating), tiled = known.filter(one => !one[0].lastIpcObject.floating).sort((a, b) => reading(a[0], b[0]));
    const cols = tiled.length ? (loose.length > 3 ? 2 : 1) : Math.ceil(Math.sqrt(loose.length)), rows = Math.ceil(loose.length / cols);
    const from = !loose.length ? 1 : !tiled.length ? 0 : cols > 1 ? 0.5 : 0.62, w = (1 - from) / cols, h = 1 / rows;
    // One tiled window behind another, as in a tabbed or scrolling layout: side by side.
    const row = clash(tiled) ? tiled.map((one, i) => [one[0], [i / tiled.length, 0, 1 / tiled.length, 1]]) : tiled;
    return [...row.map(([win, p]) => [win, [p[0] * from, p[1], p[2] * from, p[3]]]), ...loose.map(([win, p], i) => {
        const fit = Math.min(w / p[2], h / p[3], 1), x = from + w * (i % cols), y = h * Math.floor(i / cols);
        return [win, [x + (w - p[2] * fit) / 2, y + (h - p[3] * fit) / 2, p[2] * fit, p[3] * fit]];
    })];
}
