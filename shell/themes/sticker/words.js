.pragma library
// Dates and names in the words of this theme: small letters, short.

function week(d) {
    const thursday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7);
    return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
}
function daysTo(when, now) {
    const start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate());
    return Math.round((start(when) - start(now)) / 86400000);
}
// The end of a line of the list: "14:00" today, "tomorrow", "fri 25", "4 mar". A day that is over is late. `date` is Settings.date, `time` Settings.time.
function due(task, now, date, time) {
    if (!task.when) return "";
    const days = daysTo(task.when, now);
    return days < 0 ? "late" : days < 1 ? task.time ? time(task.when) : "today" : days < 2 ? "tomorrow" : date(task.when, days < 14 ? "ddd d" : "d MMM").toLowerCase();
}
// The sign of the weather, from the WMO codes of the weather service.
function sky(code, night) {
    return [[1, night ? "moon" : "sun"], [2, night ? "moon" : "partly"], [3, "cloud"], [48, "fog"], [67, "rain"], [77, "snow"], [82, "rain"], [86, "snow"], [99, "storm"]].find(row => code <= row[0])?.[1] ?? "cloud";
}
// "23" or "11pm": is it night then?
function dark(at) {
    const hour = parseInt(at) % (/m$/.test(at) ? 12 : 24) + (/pm$/.test(at) ? 12 : 0);
    return hour < 7 || hour > 20;
}
// What a result of the launcher is, by the beginning of its id: its word and its sign.
function kind(id) { return ({ app: ["program", "heart"], window: ["window", "home"], do: ["action", "on"], web: ["web", "web"], game: ["game", "play2"], file: ["file", "file"], project: ["project", "folder"], key: ["shortcut", "key"], sum: ["sum", "sum"], clip: ["copied", "file"] })[id.split(":")[0]] ?? ["", "heart"] }
// "1:20" and "3:05" to the part of the song that is over.
function part(time) {
    const [now, all] = time.split(" / ").map(text => text.split(":").reduce((sum, n) => 60 * sum + +n, 0));
    return all > 0 ? Math.min(1, now / all) : 0;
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
