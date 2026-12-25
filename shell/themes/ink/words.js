.pragma library

// Numbers in words, in English and as they are written in Japanese.
const small = "no one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split(" ");
const tens = ["", "", "twenty", "thirty", "forty", "fifty"];
function count(n) { return n < 20 ? small[n] : tens[Math.floor(n / 10)] + (n % 10 ? "-" + small[n % 10] : "") }
const digits = "〇一二三四五六七八九";
function kanji(n) { return n < 10 ? digits[n] : (n < 20 ? "" : digits[Math.floor(n / 10)]) + "十" + (n % 10 ? digits[n % 10] : "") }

function time(date) { return kanji(date.getHours()) + "時" + (date.getMinutes() ? kanji(date.getMinutes()) + "分" : "") }
function day(date) { return `${kanji(date.getMonth() + 1)}月${kanji(date.getDate())}日　${"日月火水木金土"[date.getDay()]}曜` }
// The sign of the weather, from the WMO code.
function sky(code) { return [[2, "晴"], [3, "曇"], [48, "霧"], [67, "雨"], [77, "雪"], [82, "雨"], [86, "雪"], [99, "雷"]].find(row => code <= row[0])?.[1] ?? "" }

// "Six hours and twenty-seven minutes of night are left."
function left(ms, of) {
    const all = Math.max(1, Math.round(ms / 60000)), h = Math.floor(all / 60), m = all % 60;
    const say = [h ? count(h) + (h === 1 ? " hour" : " hours") : "", m ? count(m) + (m === 1 ? " minute" : " minutes") : ""].filter(Boolean).join(" and ");
    return say[0].toUpperCase() + say.slice(1) + ` of ${of} ${h && m || h > 1 || m > 1 ? "are" : "is"} left.`;
}

// How long until a task: "in 7 h 46", "in 23 min", "fri 10:00", "2 jan". `settings` is the service: it writes dates and times.
function until(task, at, settings) {
    const ms = task.when - at;
    if (ms < 0) return "late";
    const min = Math.max(1, Math.ceil(ms / 60000));
    if (task.time && ms < 86400000) return min < 60 ? `in ${min} min` : `in ${Math.floor(min / 60)} h` + (min % 60 ? " " + min % 60 : "");
    if (task.when.toDateString() === at.toDateString()) return "today";
    return (settings.date(task.when, ms < 6 * 86400000 ? "ddd" : "d MMM").toLowerCase() + " " + (task.time ? settings.time(task.when) : "")).trim();
}
