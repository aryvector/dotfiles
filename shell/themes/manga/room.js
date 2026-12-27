.pragma library
.import "digits.js" as Digits
// The room bends around the girl: its wall and everything on it lie on circles round a point far above the page. An angle is
// in degrees from straight down, to the right of her it is positive; `r` is how far down the wall something stands.
const X = 1280, Y = -3650, RAD = Math.PI / 180;
function at(r, a) { return [X + r * Math.sin(a * RAD), Y + r * Math.cos(a * RAD)] }
// From there (x, y) further, along the wall and down it.
function beside(r, a, x, y) { const [left, top] = at(r, a), c = Math.cos(a * RAD), s = Math.sin(a * RAD); return [left + x * c + y * s, top - x * s + y * c] }
// The angle at which a circle comes to within `margin` of the edge.
function edge(r, half, margin) { return Math.asin((half - margin) / r) / RAD }

// Where everything stands on a screen of w x h. `k` is what one unit is in pixels; the picture is 2560 x 1440 of them, and
// `half` is how much of it there is to use on each side of her. Upright the panels stand below her, else on both sides.
function plan(w, h) {
    const tall = w / h < 1.2, k = tall ? Math.min(w / 1600, h / 2450) : h / 1440, W = w / k, H = h / k;
    const out = { k, W, H, tall, half: tall ? 800 : Math.min(1280, W / 2) };
    const half = out.half, small = Math.max(0.5, half / 1280);
    const right = edge(4335, half, 129 * small), left = edge(4335, half, 92 * small);
    out.clock = { hours: [-left, -5.5], minutes: [3.8 + (tall ? 1.7 : 0), right], top: 3872, foot: 4335 };
    if (!tall) {
        const q = out.q = small, a = edge(4745, half, 36 * small), b = edge(5030, half, 29 * small), cut = -6 - (b - 6) * 0.524;
        out.cards = { todo: [4463, 4745, -a, -6.2, q], weather: [4765, 5030, -b, cut, q], month: [4765, 5030, cut + 0.23, -6, q], song: [4463, 4745, 6.5, a, q], machine: [4765, 5030, 6.4, b, q] };
    } else {
        const q = out.q = Math.max(0.8, Math.min(1.35, (H - 1470) / 1240));
        let r = 5055;
        const row = tall => { const from = r; r += tall * q + 20; return [from, r - 20, edge(r, half, 40)] };
        const [a, b, e] = row(330), [c, d, f] = row(320), [g, i, j] = row(265), [l, m, n] = row(285);
        out.cards = { todo: [a, b, -e, e, q], song: [c, d, -f, f, q], weather: [g, i, -j, -0.12, q], month: [g, i, 0.12, j, q], machine: [l, m, -n, n, q] };
    }
    return out;
}
// A piece of the wall: [from r, to r, from angle, to angle].
function sector(c) {
    const out = [], n = 24;
    for (let i = 0; i <= n; i++) out.push(at(c[0], c[2] + (c[3] - c[2]) * i / n));
    for (let i = 0; i <= n; i++) out.push(at(c[1], c[3] + (c[2] - c[3]) * i / n));
    return out;
}

// ---- writing on a wall. `wall` is { x, y }, the point it bends around.
const FOOT = -3, HEAD = 715, GAP = 26;
function wide(text) { return [...text].reduce((sum, c) => sum + Digits.GLYPHS[c].right - Digits.GLYPHS[c].left, GAP * (text.length - 1)) }
// The outlines of `text` from the angle `a` on, its foot at `foot`; sx and sy are the size of a font unit.
function write(wall, text, a, foot, sx, sy) {
    const lines = [], turn = sx / (foot - 0.5 * sy * HEAD);     // measured at half the height of a digit
    let x = 0;
    for (const c of text) {
        const g = Digits.GLYPHS[c], lift = c === ":" ? 130 : 0;       // the colon stands as high as small letters
        for (const line of g.lines) lines.push(line.map(([gx, gy]) => {
            const r = foot - sy * (gy - FOOT + lift), t = a * RAD + turn * (x + gx - g.left);
            return [wall.x + r * Math.sin(t), wall.y + r * Math.cos(t)];
        }));
        x += g.right - g.left + GAP;
    }
    return lines;
}
// As large as the place between two angles allows. Digits get wider before they stop filling it, and lower before they get thin.
// `side` is where a narrow time stands: -1 left, 0 in the middle, 1 right. Gives { lines, a, foot }: the end and the foot of it.
function fill(wall, text, from, to, top, foot, side) {
    const s = (foot - top) / (HEAD - FOOT), room = (to - from) * RAD * (foot + top) / 2, most = text.length < 2 ? 1.35 : 1.75, least = 0.78;
    let stretch = room / (wide(text) * s), sy = s;
    if (stretch < least) { sy = s * stretch / least; foot -= (foot - top) * (1 - stretch / least) / 2; stretch = least }
    const sx = sy * Math.min(most, stretch), turn = wide(text) * sx / (foot - 0.5 * sy * HEAD) / RAD;
    const a = side < 0 ? from : side > 0 ? to - turn : (from + to - turn) / 2;
    return { lines: write(wall, text, a, foot, sx, sy), a: a + turn, foot };
}
// The hours or the minutes of the clock in the room, and after the minutes am or pm.
function time(plan, wall, text, which, half) {
    const c = plan.clock, small = which === "minutes" && half;
    const part = fill(wall, text, c[which][0], c[which][1] - (small ? 2.5 : 0), c.top, c.foot, which === "hours" ? 1 : -1);
    return small ? [part, { lines: write(wall, half, part.a + 0.35, part.foot, 0.16, 0.2) }] : [part];
}
