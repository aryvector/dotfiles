.pragma library

// What was typed, as a task: "tomorrow 9:30 dentist", "fri train", "18:00 call", "2026-12-31 rent". The day and the time
// stand in front. A time alone is the next one of that hour, a weekday the next one of that name.
const DAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
const two = n => String(n).padStart(2, "0");
const iso = date => date.getFullYear() + "-" + two(date.getMonth() + 1) + "-" + two(date.getDate());

function read(text, now) {
    let rest = text.trim(), day = null, time = "";
    const word = /^(?:(\d{4})-(\d\d)-(\d\d)|(today|tomorrow)|([a-z]{3,9}))\s+(?=\S)/i.exec(rest);
    let weekday = -1;
    if (word) {
        const date = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        if (word[1]) {
            const made = new Date(+word[1], word[2] - 1, +word[3]);
            if (iso(made) === word[0].trim()) day = made;
        } else if (word[4]) { date.setDate(date.getDate() + (word[4].toLowerCase() === "tomorrow" ? 1 : 0)); day = date }
        else {
            const name = word[5].toLowerCase(), i = DAYS.findIndex(full => name === full || name === full.slice(0, 3));
            // "sun cream" and "sat nav" are no days, "sun 9:30 run" is one.
            const thing = /^(sun|sat)$/.test(name) && !/^(at\s+)?\d/i.test(rest.slice(word[0].length));
            if (i >= 0 && !thing) { weekday = (i - now.getDay() + 7) % 7; date.setDate(date.getDate() + weekday); day = date }
        }
        if (day) rest = rest.slice(word[0].length);
    }
    const clock = /^(?:at\s+)?(\d{1,2})(?::(\d\d))?\s*(am|pm)?\s+(?=\S)/i.exec(rest);
    if (clock && (clock[2] || clock[3])) {
        const half = clock[3]?.toLowerCase(), hour = half ? clock[1] % 12 + (half === "pm" ? 12 : 0) : +clock[1];
        if ((half ? +clock[1] >= 1 && +clock[1] <= 12 : hour < 24) && (clock[2] ?? 0) < 60) {
            time = two(hour) + ":" + (clock[2] ?? "00");
            rest = rest.slice(clock[0].length);
        }
    }
    const over = time && time <= two(now.getHours()) + ":" + two(now.getMinutes());
    if (time && !day) { day = new Date(now.getFullYear(), now.getMonth(), now.getDate() + (over ? 1 : 0)) }
    // "fri" on a friday is the next one, unless its time is still to come.
    if (weekday === 0 && (!time || over)) day.setDate(day.getDate() + 7);
    return { what: rest.trim(), day: day ? iso(day) : "", time };
}
// As a line of the file. In front of a line "x " and "#" mean something else.
function line(task) {
    const what = task.what.replace(/^#+\s*/, "").replace(/^x(?= )/, "X");
    return what && [task.day, task.time, what].filter(part => part).join(" ");
}
