.pragma library
// What the letters mean, and where every window stands on the stage. The desktop writes the letters on its strips, the overview uses them.

// The panels of `page` first, the one used last on J and the one in front at the end; then the other pages in their order.
function slots(teams, page, front) {
    const own = teams[page]?.windows ?? [];
    return [...own.filter(w => w !== front), ...own.filter(w => w === front),
            ...[].concat(...teams.filter((team, i) => i !== page).map(team => team.windows))].slice(0, 8);
}

function meet(a, b) { return a.x < b.x + b.w - 2 && b.x < a.x + a.w - 2 && a.y < b.y + b.h - 2 && b.y < a.y + a.h - 2 }

// Where the windows of one workspace stand on a stage of W x H: where the windows are on the screen, or, when some of those
// cover each other, side by side in rows, so that every one is whole. `boxes` are {x, y, w, h} from 0 to 1 of the
// screen, `shape` its width to height, `life` the height of the screen: no picture is larger than its window.
function arrange(boxes, W, H, shape, gap, life) {
    const wide = Math.min(W, H * shape), tall = wide / shape, dx = (W - wide) / 2, dy = (H - tall) / 2;
    if (!boxes.some((a, i) => boxes.some((b, j) => j > i && meet({ x: 1e4 * a.x, y: 1e4 * a.y, w: 1e4 * a.w, h: 1e4 * a.h }, { x: 1e4 * b.x, y: 1e4 * b.y, w: 1e4 * b.w, h: 1e4 * b.h }))))
        return boxes.map(b => ({ x: dx + b.x * wide, y: dy + b.y * tall, w: b.w * wide, h: b.h * tall }));
    let best = null;
    for (let rows = 1; rows <= boxes.length; rows++) {
        const lines = [];
        for (let i = 0, r = 0; r < rows; r++) {
            const n = Math.ceil((boxes.length - i) / (rows - r));
            lines.push(boxes.slice(i, i + n));
            i += n;
        }
        const ratio = b => b.w * shape / b.h;
        const room = (H - gap * (rows - 1)) / rows;
        const heights = lines.map(line => Math.min(room, (W - gap * (line.length - 1)) / line.reduce((sum, b) => sum + ratio(b), 0), ...line.map(b => b.h * life)));
        const area = lines.reduce((sum, line, i) => sum + line.reduce((all, b) => all + ratio(b) * heights[i] ** 2, 0), 0);
        if (best && area <= best.area) continue;
        const full = heights.reduce((sum, h) => sum + h, 0) + gap * (rows - 1);
        let y = (H - full) / 2;
        const cells = [];
        lines.forEach((line, i) => {
            let x = (W - line.reduce((sum, b) => sum + ratio(b) * heights[i], 0) - gap * (line.length - 1)) / 2;
            for (const b of line) { cells.push({ x, y, w: ratio(b) * heights[i], h: heights[i] }); x += ratio(b) * heights[i] + gap }
            y += heights[i] + gap;
        });
        best = { area, cells };
    }
    return best.cells;
}

// Where the windows of the workspace you are on really stand, in units of the page, and where the letter of each goes: { window, x, y,
// w, h, tx, ty, tag, room }. `floor` is the top of the shelf, `strip` the title strip over a tiled window in pixels. The letter stands
// in the corner of its window, or where the first part of it can be seen; one that is all covered has it on what covers it.
function stand(windows, monitor, unit, wide, floor, strip, age) {
    const level = w => w.lastIpcObject.hidden ? 0 : w.lastIpcObject.fullscreen ? 3 : w.lastIpcObject.floating ? 2 : 1;
    const list = windows.filter(w => w.lastIpcObject.at).sort((a, b) => level(b) - level(a) || age(a) - age(b));       // from the top down
    const over = [], tags = [], cells = [];
    const spot = (box, size, room, others) => {
        const right = box.x + box.w - room, low = box.y + box.h - size - 38;
        const xs = [box.x, ...others.map(o => o.x + o.w + 12)].filter(x => x >= box.x && x <= right).sort((a, b) => a - b);
        for (const y of [box.y, ...others.map(o => o.y + o.h + 12)].filter(y => y >= box.y && y <= low).sort((a, b) => a - b))
            for (const x of xs) if (!others.some(o => meet({ x, y, w: room, h: size + 38 }, o))) return { x, y };
        return null;
    };
    for (const window of list) {
        const { at, size, floating, fullscreen } = window.lastIpcObject, head = floating || fullscreen ? 0 : strip;
        const c = { window, x: (at[0] - (monitor?.x ?? 0)) / unit, y: (at[1] - (monitor?.y ?? 0) - head) / unit, w: size[0] / unit, h: (size[1] + head) / unit };
        const inset = Math.min(24, 0.06 * Math.min(c.w, c.h)), left = Math.max(12, c.x + inset), top = Math.max(64, c.y + inset);
        const box = { x: left, y: top, w: Math.min(wide - 12, c.x + c.w - inset) - left, h: Math.min(floor - 12, c.y + c.h - inset) - top };
        let place = null, tag = 0;
        for (const others of [[...over, ...tags], tags]) for (const size of [168, 120, 84, 56])
            if (!place) { place = spot(box, size, Math.min(box.w, Math.max(size, 220)), others); tag = size }
        if (!place) { place = { x: Math.max(12, Math.min(wide - 100, box.x)), y: Math.min(floor - 106, box.y) }; tag = 56 }       // behind the shelf, or as thin as a line
        c.tx = place.x; c.ty = place.y; c.tag = tag;
        c.room = Math.max(tag, Math.min(320, c.x + c.w - inset - place.x));
        tags.push({ x: c.tx, y: c.ty, w: Math.max(tag, Math.min(220, c.room)), h: tag + 38 });
        over.push(c);
        cells.unshift(c);        // the one on top last
    }
    return cells;
}

// The same for windows, in the order they are on the screen, so that nothing changes places when the focus moves. Each cell
// comes with its `window`. `monitor` is the one they are on, `unit` the scale of the page.
function lay(windows, monitor, W, H, gap, unit) {
    const list = [...windows].sort((a, b) => (a.lastIpcObject.floating ? 1 : 0) - (b.lastIpcObject.floating ? 1 : 0)
        || (a.lastIpcObject.at?.[0] ?? 0) - (b.lastIpcObject.at?.[0] ?? 0) || (a.lastIpcObject.at?.[1] ?? 0) - (b.lastIpcObject.at?.[1] ?? 0));
    const m = list[0]?.monitor ?? monitor, scale = m?.scale || 1;
    const [l = 0, top = 0, r = 0, b = 0] = m?.lastIpcObject.reserved ?? [];
    const wide = (m?.width ?? 2560) / scale - l - r, tall = (m?.height ?? 1440) / scale - top - b;
    const boxes = list.map(w => {
        const [x = 0, y = 0] = w.lastIpcObject.at ?? [], [w1 = wide / 2, h1 = tall / 2] = w.lastIpcObject.size ?? [];
        return { x: (x - (m?.x ?? 0) - l) / wide, y: (y - (m?.y ?? 0) - top) / tall, w: w1 / wide, h: h1 / tall };
    });
    return arrange(boxes, W, H, wide / tall, gap, tall / unit).map((c, i) => Object.assign(c, { window: list[i] }));
}
