.pragma library
// Dates and names in the words of this theme: small letters, short.

function week(d) {
    const thursday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7);
    return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
}
function name(d, format) { return d.toLocaleDateString(Qt.locale("en_US"), format).toLowerCase() }
function date(d) { return name(d, "dddd d MMM") + " · week " + week(d) }
function daysTo(when, now) {
    const start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate());
    return Math.round((start(when) - start(now)) / 86400000);
}
// The chip on a line of the list: "today", "tomorrow", "fri 25", "4 mar". A day that is over is late.
function due(task, now) {
    if (!task.when) return "";
    const days = daysTo(task.when, now);
    return days < 0 ? "late" : days < 2 ? ["today", "tomorrow"][days] : days < 14 ? name(task.when, "ddd d") : name(task.when, "d MMM");
}
// The face in the sky, from the WMO codes of the weather service.
function sky(code, night) {
    return [[1, night ? "moon" : "sun"], [2, night ? "moon" : "partly"], [3, "cloud"], [48, "fog"], [67, "rain"], [77, "snow"], [82, "rain"], [86, "snow"], [99, "storm"]].find(row => code <= row[0])?.[1] ?? "cloud";
}
// The rays behind a figure: thin triangles from around (cx, cy) to beyond the edge.
function burst(cx, cy, near, far) {
    return Array.from({ length: 44 }, (_, i) => {
        const a = i * 2 * Math.PI / 44 + (i % 3) * .03, w = .012 + (i % 4) * .006;
        const p = (angle, r) => (cx + r * Math.cos(angle)).toFixed(0) + " " + (cy + r * Math.sin(angle)).toFixed(0);
        return `M${p(a, near + i * 37 % 130)}L${p(a - w, far)}L${p(a + w, far)}Z`;
    }).join("");
}

// The apps with a place in the dock, in this order. Every other one comes after them.
const pins = ["brave", "code", "kitty", "dolphin", "claude", "editor", "mpv", "bitwarden", "steam", "heroic", "lutris", "blender", "obs"];
// Windows as stickers, one for each app: [{ key, app, windows }]. `of` is Apps.of.
function stickers(windows, of, age) {
    const found = {};
    for (const w of windows) {
        const app = of(w), key = app.emblem || app.name;
        if (!found[key]) found[key] = { key, app, windows: [] };
        found[key].windows.push(w);
    }
    const place = one => { const i = pins.indexOf(one.key); return i < 0 ? 99 : i };
    for (const key in found) found[key].windows.sort((a, b) => age(a) - age(b));
    return Object.values(found).sort((a, b) => place(a) - place(b) || a.key.localeCompare(b.key));
}

// The entries of the launcher for the apps with a place in the dock that have no window. `may` says which ones.
function closed(open, apps, may) {
    return pins.filter(key => may(key) && !open.some(one => one.key === key)).map(key => apps.find(entry => entry.app.emblem === key)).filter(entry => entry);
}

// Up to seven windows are a fan. Its first one, the one to go to, stands in the middle; the next is right of it, and round.
function fans(n) { return n < 8 }
function middle(n) { return fans(n) ? Math.floor((n - 1) / 2) : 0 }
function turn(windows) { const n = middle(windows.length); return n ? [...windows.slice(-n), ...windows.slice(0, -n)] : windows }

// How to lay pictures of these shapes [[w, h], ...] in rows, whole and as large as the room allows, never above 1 pixel
// for 1 pixel. `head` is the strip above each one. Returns { rows: [[index, ...], ...], scale }.
function rows(shapes, width, height, gap, head, most) {
    let best = { rows: [], scale: 0 };
    for (let n = 1; n <= shapes.length; n++) {
        const lines = [], each = Math.ceil(shapes.length / n);
        for (let i = 0; i < shapes.length; i += each) lines.push(Array.from({ length: Math.min(each, shapes.length - i) }, (_, k) => i + k));
        const wide = Math.max(...lines.map(line => line.reduce((all, i) => all + shapes[i][0], 0)));
        const longest = Math.max(...lines.map(line => line.length)), high = lines.reduce((all, line) => all + Math.max(...line.map(i => shapes[i][1])), 0);
        const scale = Math.min(most, (width - (longest - 1) * gap) / wide, (height - lines.length * head - (lines.length - 1) * gap) / high);
        // One row is a fan, so more rows have to make the pictures much larger.
        if (scale > best.scale * (best.rows.length === 1 ? 1.6 : 1)) best = { rows: lines, scale };
    }
    return best;
}

// "go to brave" on "super + b": { brave: "b" }. `known` is Apps.known.
function letters(binds, known) {
    const all = {};
    for (const bind of binds) {
        const letter = /^super \+ (\w)$/.exec(bind.keys)?.[1], program = /^go to (\S+)$/.exec(bind.what)?.[1];
        const emblem = program === "gnome-text-editor" ? "editor" : known.find(k => k[0].test(program ?? ""))?.[1];
        if (letter && emblem) all[emblem] = letter;
    }
    return all;
}
