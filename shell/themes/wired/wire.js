.pragma library

// The wire: where its poles and nodes stand in the bar. In units.

// How far the instruments at the right end of the bar reach. The bar writes it down, and the plates that arrive on the
// wire (Strip.qml) read it when they appear.
const reach = { right: 620 };

// Windows in the order they stand on the screen: from left to right and from top to bottom, and the floating ones last.
function order(windows) {
    const place = w => { const own = w.lastIpcObject, [x = 0, y = 0] = own.at ?? []; return [own.floating ? 1 : 0, x, y] };
    return windows.map(w => [place(w), w]).sort(([a], [b]) => a[0] - b[0] || a[1] - b[1] || a[2] - b[2]).map(([, w]) => w);
}

// Is a part of it on its screen? On a scrolling strip most are not.
function seen(w, monitor) {
    const own = w.lastIpcObject, [x, y] = own.at ?? [], [wide, high] = own.size ?? [];
    if (x === undefined || !monitor || own.hidden) return false;
    const left = monitor.x, right = monitor.x + monitor.width / monitor.scale;
    return Math.min(right, x + wide) - Math.max(left, x) > Math.min(wide / 4, 200);
}

// poles: [{ name, here, nodes: [{ name, lit, seen, floating }] }]. Returns { items, level, view }, items as large as the room
// allows: 0 every name on this pole, 1 the name of the window in use, 2 no names, 3 small nodes.
function lay(poles, room) {
    let laid;
    for (let level = 0; level < 4; level++) {
        const gap = level === 3 ? 5 : 10, box = level === 3 ? 28 : 40, items = [];
        let x = 0, from = -1, to = 0;
        poles.forEach((pole, p) => {
            items.push({ kind: "pole", p, n: -1, x, w: 28, box, named: false });
            x += 28 + gap;
            if (pole.here && !pole.nodes.length && level < 2) {
                const w = 8.4 * (pole.name.length + 8) + 16;
                items.push({ kind: "empty", p, n: -1, x, w, box, named: true });
                x += w + gap;
            }
            pole.nodes.forEach((node, n) => {
                const named = pole.here && (level === 0 || level === 1 && node.lit);
                const w = box + (named ? 8.4 * Math.min(14, node.name.length) + 14 : 0);
                items.push({ kind: "node", p, n, x, w, box, named });
                if (pole.here && node.seen && !node.floating) { if (from < 0) from = x; to = x + w }
                x += w + gap;
            });
        });
        laid = { items, level, wide: x - gap, view: from < 0 ? null : { x: from - 5, w: to - from + 10 } };
        if (laid.wide <= room) break;
    }
    return laid;
}
