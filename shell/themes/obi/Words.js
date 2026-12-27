.pragma library
// Dates in the words of this book.

const digits = "〇一二三四五六七八九";
function numeral(n) {
    const tens = Math.floor(n / 10);
    return (tens > 1 ? digits[tens] : "") + (tens ? "十" : "") + (n % 10 ? digits[n % 10] : "");
}
function day(d) { return numeral(d.getMonth() + 1) + "月" + numeral(d.getDate()) + "日" }
function weekday(d) { return "日月火水木金土"[d.getDay()] + "曜日" }
// The WMO codes of the weather service. Short words: they stand upright, one sign under the other.
function sky(code) {
    return [[1, "晴れ"], [2, "薄曇"], [3, "曇り"], [48, "霧"], [57, "霧雨"], [67, "雨"], [77, "雪"], [82, "俄雨"], [86, "雪"], [99, "雷雨"]].find(row => code <= row[0])?.[1] ?? "";
}
// One short English word for the same codes, under a small number.
function short(code) {
    return [[1, "clear"], [3, "cloudy"], [48, "fog"], [57, "drizzle"], [67, "rain"], [77, "snow"], [82, "showers"], [86, "snow"], [99, "thunder"]].find(row => code <= row[0])?.[1] ?? "";
}
// What a result of the launcher is, by the beginning of its id.
function kind(id) { return ({ app: "program", window: "window", do: "action", web: "web", game: "game", file: "file", project: "project", key: "shortcut", sum: "sum" })[id.split(":")[0]] ?? "" }
// The ISO week: the one its Thursday is in.
function week(d) {
    const thursday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7);
    return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
}
function nth(n) { return n + (n > 10 && n < 14 ? "th" : ["th", "st", "nd", "rd"][n % 10] ?? "th") }

// "thursday the 31st", "tomorrow at 10:00", "the 4th of march". `clock` is its time as the owner writes it.
function when(task, now, clock) {
    const start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate());
    const days = Math.round((start(task.when) - start(now)) / 86400000), time = task.time ? " at " + clock : "";
    const name = (d, format) => d.toLocaleDateString(Qt.locale("en_US"), format).toLowerCase();
    if (days > -2 && days < 2) return ["yesterday", "today", "tomorrow"][days + 1] + time;
    if (days > 0 && days < 14) return name(task.when, "dddd") + " the " + nth(task.when.getDate()) + time;
    return "the " + nth(task.when.getDate()) + " of " + name(task.when, "MMMM") + (task.when.getFullYear() === now.getFullYear() ? "" : " " + task.when.getFullYear());
}

// Code 39, the bar code of old jackets: [x, width] of each bar, narrow 3 and wide 7.
function bars(text) {
    const code = { "0": "000110100", "1": "100100001", "2": "001100001", "3": "101100000", "4": "000110001", "5": "100110000", "6": "001110000", "7": "000100101", "8": "100100100", "9": "001100100", "*": "010010100" };
    const found = [];
    let x = 0;
    for (const sign of "*" + text + "*") {
        for (const [i, wide] of [...code[sign]].entries()) {
            const w = wide === "1" ? 7 : 3;
            if (i % 2 === 0) found.push([x, w]);
            x += w;
        }
        x += 3;
    }
    return found;
}

// services/Apps.qml names the apps it knows in small letters.
function title(name) { return name === "obs" ? "OBS" : ["kitty", "mpv"].includes(name) ? name : name.slice(0, 1).toUpperCase() + name.slice(1) }
