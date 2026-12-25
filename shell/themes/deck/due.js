.pragma library

// When something is due: "late", "in 23 min", "14:30", "today", "fri 10:00", "2 jan". `date` and `time` are those of Settings.
function until(task, now, date, time) {
    if (!task.when) return "";
    const ms = task.when - now, at = task.time ? time(task.when) : "";
    if (ms < 0) return "late";
    if (task.when.toDateString() === now.toDateString()) return !at ? "today" : ms < 3600000 ? `in ${Math.max(1, Math.ceil(ms / 60000))} min` : at;
    return (date(task.when, ms < 6 * 86400000 ? "ddd" : "d MMM").toLowerCase() + " " + at).trim();
}
