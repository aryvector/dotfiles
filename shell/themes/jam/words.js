.pragma library
// Shapes cut by hand, small line drawings, and dates in the words of this theme.

// The same crooked edge on every run.
function dice(seed) { return () => (seed = (seed * 16807) % 2147483647) / 2147483647 }

// The points of a piece of paper: w by h, corners cut at r, `i` further in.
function wob(w, h, r, i, seed) {
    const next = dice(seed), j = () => (next() - .5) * 7, p = [], n = Math.max(2, Math.round(w / 90)), m = Math.max(2, Math.round(h / 90));
    p.push([r + i, i]);
    for (let k = 1; k < n; k++) p.push([r + (w - 2 * r) * k / n, i + j()]);
    p.push([w - r - i, i], [w - i - r * .28, i + r * .28], [w - i, r + i]);
    for (let k = 1; k < m; k++) p.push([w - i + j(), r + (h - 2 * r) * k / m]);
    p.push([w - i, h - r - i], [w - i - r * .28, h - i - r * .28], [w - r - i, h - i]);
    for (let k = 1; k < n; k++) p.push([w - r - (w - 2 * r) * k / n, h - i + j()]);
    p.push([r + i, h - i], [i + r * .28, h - i - r * .28], [i, h - r - i]);
    for (let k = 1; k < m; k++) p.push([i + j(), h - r - (h - 2 * r) * k / m]);
    p.push([i, r + i], [i + r * .28, i + r * .28]);
    return p;
}
// The points of a slice of bread, two bumps above.
function slice(w, h) {
    const c = Math.min(92, w * .17), e = Math.min(1, h / 400), y = [70, 130, 190].map(v => v * e);
    return [[c, 34 * e], [w * .28, 16 * e], [w * .42, 26 * e], [w * .5, 40 * e], [w * .58, 26 * e], [w * .72, 16 * e], [w - c, 34 * e], [w - 30, y[0]], [w - 10, y[1]], [w - 26, y[2]], [w - 14, Math.max(y[2] + 20 * e, h * .6)],
        [w - 18, h - 90 * e], [w - 34, h - 34 * e], [w - 96, h - 14 * e], [w * .6, h - 10 * e], [w * .3, h - 14 * e], [96, h - 12 * e], [34, h - 34 * e], [18, h - 92 * e], [14, Math.max(y[2] + 20 * e, h * .6)], [26, y[2]], [10, y[1]], [30, y[0]]];
}
// The same shape, `by` further in.
function inner(p, w, h, by) { return p.map(([x, y]) => [w / 2 + (x - w / 2) * (1 - 2 * by / w), h / 2 + (y - h / 2) * (1 - 2 * by / h)]) }
// A soft line through the points and back to the first.
function line(p) {
    const f = v => v.toFixed(1), n = p.length;
    let d = `M${f(p[0][0])} ${f(p[0][1])}`;
    for (let k = 0; k < n; k++) {
        const a = p[(k + n - 1) % n], b = p[k], c = p[(k + 1) % n], e = p[(k + 2) % n];
        d += `C${f(b[0] + (c[0] - a[0]) / 6)} ${f(b[1] + (c[1] - a[1]) / 6)} ${f(c[0] - (e[0] - b[0]) / 6)} ${f(c[1] - (e[1] - b[1]) / 6)} ${f(c[0])} ${f(c[1])}`;
    }
    return d + "Z";
}
// The bar: chocolate that runs down from the edge.
function drips(w, most) {
    const next = dice(77);
    let d = `M-20 -10H${w + 20}V64`, x = w + 20;
    while (x > -20) {
        const s = 44 + next() * 60, l = (next() < .3 ? 30 + next() * 14 : 8 + next() * 14) * most / 44, at = part => (x - s * part).toFixed(1);
        d += `C${at(.1)} ${(66 + l).toFixed(1)} ${at(.5)} ${(66 + l * 1.15).toFixed(1)} ${at(.55)} ${(66 + l * .5).toFixed(1)}S${at(.8)} 62 ${at(1)} 64`;
        x -= s;
    }
    return d + "V-10Z";
}

// Line drawings on a field of 24.
const signs = {
    wifi: "M2.5 9.5a14 14 0 0 1 19 0M6 13.3a9 9 0 0 1 12 0M9.4 17a4 4 0 0 1 5.2 0M12 20.2v.1", net: "M5 4h14v8H5zM12 12v4M4 20h16M12 16v4", vol: "M4 9.5v5h3.6L12.5 19V5L7.6 9.5zM16 9a4.5 4.5 0 0 1 0 6M18.8 6.3a8.5 8.5 0 0 1 0 11.4", mute: "M4 9.5v5h3.6L12.5 19V5L7.6 9.5zM16.5 9.5l5 5M21.5 9.5l-5 5",
    bat: "M3 8.5h15.5v7H3zM21.5 11v2", gear: "M12 8.7a3.3 3.3 0 1 0 0 6.6 3.3 3.3 0 0 0 0-6.6zM12 2.8v3M12 18.2v3M2.8 12h3M18.2 12h3M5.5 5.5l2.1 2.1M16.4 16.4l2.1 2.1M5.5 18.5l2.1-2.1M16.4 7.6l2.1-2.1",
    bell: "M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 1.5h-15zM10 21h4", hush: "M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 1.5h-15zM10 21h4M3.500 3.500l17 17", note: "M9 18V5.5l10-2V16M9 18a2.6 2.6 0 1 1-5.2 0A2.6 2.6 0 0 1 9 18zM19 16a2.6 2.6 0 1 1-5.2 0 2.6 2.6 0 0 1 5.2 0z", bt: "M7 7.5l10 9-5 4.5V3l5 4.5-10 9",
    mic: "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21", deaf: "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M3.500 3.500l17 17",
    moon: "M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5z", sun: "M12 7.5a4.5 4.5 0 1 0 0 9 4.5 4.5 0 0 0 0-9zM12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.3 1.3M17.7 17.7L19 19M5 19l1.3-1.3M17.7 6.3L19 5",
    cloud: "M7 18.5a4.5 4.5 0 0 1-.4-9A6 6 0 0 1 18 10.5a4 4 0 0 1 0 8z", partly: "M8 19.5a3.8 3.8 0 0 1-.3-7.600A5 5 0 0 1 17.500 13a3.300 3.300 0 0 1 0 6.500zM12 5.200V3M6.300 7.500L4.800 6M17.700 7.500L19.200 6M8.600 9.300a4 4 0 0 1 7 .4", rain: "M7 15a4.3 4.3 0 0 1-.4-8.5A6 6 0 0 1 18 7.5a3.8 3.8 0 0 1 0 7.5zM8.5 18.5L7.5 21M12.5 18.5l-1 2.5M16.5 18.5l-1 2.5",
    snow: "M7 15a4.3 4.3 0 0 1-.4-8.5A6 6 0 0 1 18 7.5a3.8 3.8 0 0 1 0 7.5zM8 19v.1M12 19v.1M16 19v.1M10 21.500v.1M14 21.500v.1", storm: "M7 15a4.3 4.3 0 0 1-.4-8.5A6 6 0 0 1 18 7.5a3.8 3.8 0 0 1 0 7.5M12.500 11.500L10 16h4l-2.500 5", fog: "M7 13a4 4 0 0 1-.4-8A6 6 0 0 1 18 6a3.500 3.500 0 0 1 0 7M4 17h13M8 21h12",
    key: "M8 11a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM11 12l8.5-8.5M16 7l3 3", lock: "M6 11h12v9.5H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3", find: "M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5L20.5 20.5", x: "M6 6l12 12M18 6L6 18", plus: "M12 5v14M5 12h14", min: "M6 12h12", tick: "M5 12.500l4.500 4.500L19 7.500",
    play: "M8 5l11 7-11 7z", pause: "M8.5 5v14M15.5 5v14", prev: "M18 6v12l-9-6zM6 6v12", next: "M6 6v12l9-6zM18 6v12", home: "M4 11l8-7 8 7v9H4zM10 20v-5h4v5", pic: "M4 5h16v14H4zM4 16l5-5 4 4 2.5-2.5L20 17M15.5 9v.1", down: "M12 4v11M7 11l5 5 5-5M5 20h14",
    low: "M12 4v15M6 13l6 6 6-6", bolt: "M13 3L6 13h5l-1 8 7-10h-5z",
    term: "M4 5h16v14H4zM7.5 9.5l3 2.5-3 2.5M12.5 15h4", cup: "M5 9h11v6a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5zM16 10.5h2a2.2 2.2 0 0 1 0 4.5h-2M8.5 3v2.5M12.5 3v2.5", off: "M12 3.5v8M7 6.5a7.5 7.5 0 1 0 10 0", out: "M13 4H5v16h8M10 12h10M16.500 8.500L20 12l-3.500 3.500", back: "M14.5 5.5L8 12l6.5 6.5", on: "M9.5 5.5L16 12l-6.5 6.5", again: "M19.5 12a7.5 7.5 0 1 1-2.2-5.3M19.5 4v4h-4",
    file: "M6 3.5h8l4 4v13H6zM14 3.5v4h4", web: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c5 5.5 5 12.5 0 18M12 3c-5 5.5-5 12.5 0 18", keys: "M3 7h18v10H3zM7 11v.1M11 11v.1M15 11v.1M8 14h8", timer: "M12 7a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM12 10.500V14l2.500 2M9.500 3h5", sum: "M5 8h6M8 5v6M14 8h5M5.500 14.500l5 5M10.500 14.500l-5 5M14 16h5M14 19h5", pin: "M9 4h6l-1 6 3 3H7l3-3zM12 13v7", clip: "M7 5h10v15H7zM10 3h4v4h-4z",
    game: "M7 8h10a4.500 4.500 0 0 1 4.300 6l-.8 2.500a2.300 2.300 0 0 1-4 .7L15 15H9l-1.500 2.200a2.300 2.300 0 0 1-4-.7L2.700 14A4.500 4.500 0 0 1 7 8zM8 10v3M6.500 11.500h3M16 11.500v.1", window: "M4 5h16v14H4zM4 9.500h16", film: "M12 6a6 6 0 1 0 0 12 6 6 0 0 0 0-12z", heart: "M12 20S4 15 4 9.3A4.2 4.2 0 0 1 12 7.6a4.2 4.2 0 0 1 8 1.7C20 15 12 20 12 20z"
};
// The sky, from the WMO codes of the weather service.
function sky(code, night) {
    return [[1, night ? "moon" : "sun"], [2, night ? "moon" : "partly"], [3, "cloud"], [48, "fog"], [67, "rain"], [77, "snow"], [82, "rain"], [86, "snow"], [99, "storm"]].find(row => code <= row[0])?.[1] ?? "cloud";
}

function week(d) {
    const thursday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7);
    return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
}
function daysTo(when, now) {
    const start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate());
    return Math.round((start(when) - start(now)) / 86400000);
}
// "today", "tomorrow", "fri 25", "4 mar". A day that is over is late. `date` is Settings.date.
function due(task, now, date) {
    if (!task.when) return "";
    const days = daysTo(task.when, now);
    return days < 0 ? "late" : days < 2 ? ["today", "tomorrow"][days] : date(task.when, days < 14 ? "ddd d" : "d MMM").toLowerCase();
}
// The same at the end of a line: of today the time says more than the word.
function mark(task, now, settings) {
    const says = due(task, now, settings.date);
    return says === "today" && task.time ? settings.time(task.when) : says;
}
// What a result of the launcher is, by the beginning of its id, and its drawing.
function kind(id) { return ({ app: "program", window: "window", do: "action", web: "web", game: "game", file: "file", project: "project", key: "shortcut", sum: "sum" })[id.split(":")[0]] ?? "" }
function sign(id) { return ({ do: "gear", web: "web", game: "game", file: "file", project: "term", key: "keys", sum: "sum", clip: "clip" })[id.split(":")[0]] ?? "file" }

// How to lay pictures of these shapes [[w, h], ...] in rows, whole and as large as the room allows, never above `most`.
// `head` is what stands above each one. Returns { rows: [[index, ...], ...], scale }.
function rows(shapes, width, height, gap, head, most) {
    let best = { rows: [], scale: 0 };
    for (let n = 1; n <= shapes.length; n++) {
        const lines = [], each = Math.ceil(shapes.length / n);
        for (let i = 0; i < shapes.length; i += each) lines.push(Array.from({ length: Math.min(each, shapes.length - i) }, (_, k) => i + k));
        const wide = Math.max(...lines.map(line => line.reduce((all, i) => all + shapes[i][0], 0)));
        const longest = Math.max(...lines.map(line => line.length)), high = lines.reduce((all, line) => all + Math.max(...line.map(i => shapes[i][1])), 0);
        const scale = Math.min(most, (width - (longest - 1) * gap) / wide, (height - lines.length * head - (lines.length - 1) * gap) / high);
        if (scale > best.scale) best = { rows: lines, scale };
    }
    return best;
}
// "go to brave" on "super + b": { brave: "b" }.
function letters(binds) {
    const all = {};
    for (const bind of binds) {
        const letter = /^super \+ (\w)$/.exec(bind.keys)?.[1];
        if (letter && bind.app) all[bind.app] = letter;
    }
    return all;
}

// Of a switch: its drawing and what people call it.
const switches = { ethernet: ["net", "network"], wifi: ["wifi", "wi-fi"], bluetooth: ["bt", "bluetooth"], vpn: ["key", "vpn"], quiet: ["hush", "quiet"], night: ["moon", "night light"], light: ["sun", "light look"], awake: ["cup", "stay awake"] };

// Is the sun down in that hour, counted from now? day: the days of the weather service.
function dark(day, now, index) {
    const at = new Date(now.getTime() + (index + 1) * 3600000), minutes = date => 60 * date.getHours() + date.getMinutes();
    return !!day && (minutes(at) < minutes(new Date(day.sunrise[0])) || minutes(at) > minutes(new Date(day.sunset[0])));
}
