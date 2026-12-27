.pragma library
// What the letters mean, and where every panel goes. The desktop writes the letters on its tabs, the overview uses them.
const LETTERS = "JKLMUIOP";

// When a thing is due, to stand in a balloon: ["the 31st", "Seven days."]
function due(task, days, at) {
    const n = task.when.getDate(), time = at ? " at " + at : "";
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

// The sky in 24 x 24: what a weather code looks like.
const SKY = {
    sun: "M7 12a5 5 0 1 0 10 0a5 5 0 1 0-10 0zM11 1h2v4h-2zM11 19h2v4h-2zM1 11h4v2H1zM19 11h4v2h-4zM4 5.4L5.4 4l2.8 2.8-1.4 1.4zM15.8 17.2l1.4-1.4L20 18.6 18.6 20zM4 18.6l2.8-2.8 1.4 1.4L5.4 20zM15.8 6.8L18.6 4 20 5.4l-2.8 2.8z",
    moon: "M20 14.5A8.5 8.5 0 1 1 10 3.6 7 7 0 0 0 20 14.5z",
    cloud: "M7 19a5 5 0 0 1-0.5-10A6.5 6.5 0 0 1 19 10.5 4.3 4.3 0 0 1 18 19z",
    snow: "M7 14a4 4 0 0 1-0.4-8A5.5 5.5 0 0 1 17 7.2 3.5 3.5 0 0 1 16.5 14zM5.3 18a1.7 1.7 0 1 0 3.4 0a1.7 1.7 0 1 0-3.4 0zM10.3 20.5a1.7 1.7 0 1 0 3.4 0a1.7 1.7 0 1 0-3.4 0zM15.300 18a1.7 1.7 0 1 0 3.4 0a1.7 1.7 0 1 0-3.4 0z",
    rain: "M7 14a4 4 0 0 1-0.4-8A5.5 5.5 0 0 1 17 7.2 3.5 3.5 0 0 1 16.5 14zM8 16h2.400L8.4 22H6zM12.500 16h2.400L12.900 22H10.500zM17 16h2.400L17.400 22H15z",
    fog: "M7 13a4 4 0 0 1-0.4-8A5.5 5.5 0 0 1 17 6.2 3.500 3.500 0 0 1 16.500 13zM3 15.500h14v2.200H3zM7 19.500h14v2.200H7z",
    thunder: "M7 14a4 4 0 0 1-0.4-8A5.5 5.5 0 0 1 17 7.2 3.5 3.5 0 0 1 16.5 14zM12 15.500h4l-2.200 3h3L10.500 24l1.700-4H9.500z"
};
// What others hear of her headphones, the hiss "shaka", 288 wide. Outlines of Reggae One, SIL Open Font License.
const HISS = "M39.0 -73.2L39.6 -74.2L72.4 -63.0L63.4 -47.8ZM18.0 -50.1L18.4 -51.2L52.8 -44.7L44.7 -28.6ZM20.0 7.8L14.8 -8.3L93.1 -35.6L93.4 -34.4ZM137.3 4.9L135.9 -31.5L119.8 -27.0L119.2 -38.5L135.6 -39.6L134.9 -57.5L147.0 -59.2L146.7 -40.2L165.2 -41.4L168.5 -48.1L179.9 -42.0L155.7 -19.8L154.9 -20.4L164.3 -39.6L146.6 -34.5L145.9 3.2ZM240.0 -6.5L240.1 -7.9L258.0 -9.6L263.9 -45.9L241.7 -48.1L207.6 7.1L206.3 6.5L230.0 -49.2L209.4 -51.3L209.6 -52.6L232.6 -55.2L242.5 -78.6L257.8 -74.2L247.1 -56.8L285.1 -61.1L264.2 6.2Z";
// And the sound of silence, "shiin".
const HUSH = "M39.0 -73.2L39.6 -74.2L72.4 -63.0L63.4 -47.8ZM18.0 -50.1L18.4 -51.2L52.8 -44.7L44.7 -28.6ZM20.0 7.8L14.8 -8.3L93.1 -35.6L93.4 -34.4ZM112.7 -27.1L109.9 -45.6L190.0 -36.9L189.8 -35.8ZM235.7 -39.6L221.8 -69.1L222.4 -70.2L252.0 -52.4ZM209.2 4.3L203.0 -11.7L285.5 -36.5L285.8 -35.2Z";
