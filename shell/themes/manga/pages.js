.pragma library
// What the letters mean, and where every panel goes. The desktop writes the letters on its tabs, the overview uses them.
const LETTERS = "JKLMUIOP";

// When a thing is due, to stand in a balloon: ["the 31st", "Seven days."]
function due(task, days) {
    const n = task.when.getDate(), time = task.time ? " at " + task.time : "";
    if (days < 2) return [["today", "tomorrow"][days] + time, ""];
    const nth = n + (n > 10 && n < 14 ? "th" : ["th", "st", "nd", "rd"][n % 10] ?? "th");
    return ["the " + nth + time, (["Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten"][days - 2] ?? days) + " days."];
}

// The panels of `page` first, the one used last on J and the one in front at the end; then the other pages in their order.
function slots(teams, page, front) {
    const own = teams[page]?.windows ?? [];
    return [...own.filter(w => w !== front), ...own.filter(w => w === front),
            ...[].concat(...teams.filter((team, i) => i !== page).map(team => team.windows))].slice(0, 8);
}

function meet(a, b) { return a.x < b.x + b.w - 2 && b.x < a.x + a.w - 2 && a.y < b.y + b.h - 2 && b.y < a.y + a.h - 2 }

// Where the panels of one page stand on a sheet of W x H: where the windows are on the screen, or, when some of those
// cover each other, side by side in rows, so that every one is whole. `boxes` are {x, y, w, h} from 0 to 1 of the
// screen, `shape` its width to height, `cap` the height of the caption.
function arrange(boxes, W, H, shape, gap, cap) {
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
        const room = (H - gap * (rows - 1)) / rows - cap;
        const heights = lines.map(line => Math.min(room, (W - gap * (line.length - 1)) / line.reduce((sum, b) => sum + ratio(b), 0)));
        const area = lines.reduce((sum, line, i) => sum + line.reduce((all, b) => all + ratio(b) * heights[i] ** 2, 0), 0);
        if (best && area <= best.area) continue;
        const full = heights.reduce((sum, h) => sum + h + cap, 0) + gap * (rows - 1);
        let y = (H - full) / 2;
        const cells = [];
        lines.forEach((line, i) => {
            let x = (W - line.reduce((sum, b) => sum + ratio(b) * heights[i], 0) - gap * (line.length - 1)) / 2;
            for (const b of line) { cells.push({ x, y, w: ratio(b) * heights[i], h: heights[i] + cap }); x += ratio(b) * heights[i] + gap }
            y += heights[i] + cap + gap;
        });
        best = { area, cells };
    }
    return best.cells;
}

// The same for windows, in the order they are on the screen, so that nothing changes places when the focus moves. Each cell
// comes with its `window` and the `shape` of that. `monitor` is the one they are on.
function lay(windows, monitor, W, H, gap, cap) {
    const list = [...windows].sort((a, b) => (a.lastIpcObject.floating ? 1 : 0) - (b.lastIpcObject.floating ? 1 : 0)
        || (a.lastIpcObject.at?.[0] ?? 0) - (b.lastIpcObject.at?.[0] ?? 0) || (a.lastIpcObject.at?.[1] ?? 0) - (b.lastIpcObject.at?.[1] ?? 0));
    const m = list[0]?.monitor ?? monitor, scale = m?.scale || 1;
    const [l = 0, top = 0, r = 0, b = 0] = m?.lastIpcObject.reserved ?? [];
    const wide = (m?.width ?? 2560) / scale - l - r, tall = (m?.height ?? 1440) / scale - top - b;
    const boxes = list.map(w => {
        const [x = 0, y = 0] = w.lastIpcObject.at ?? [], [w1 = wide / 2, h1 = tall / 2] = w.lastIpcObject.size ?? [];
        return { x: (x - (m?.x ?? 0) - l) / wide, y: (y - (m?.y ?? 0) - top) / tall, w: w1 / wide, h: h1 / tall };
    });
    return arrange(boxes, W, H, wide / tall, gap, cap).map((c, i) => Object.assign(c, { window: list[i], shape: boxes[i].w * wide / (boxes[i].h * tall) }));
}
