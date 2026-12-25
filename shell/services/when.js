.pragma library
// The time and the date as text, the way the owner wants them. For Settings.qml, and for the Lock.qml of a theme, which uses no
// service: import "../../services/when.js" as When, then When.time(clock.date, t.twelve) and When.date(clock.date, "ddd d MMM", t.monthFirst).

function hour(date, twelve) { return twelve ? String(date.getHours() % 12 || 12) : String(date.getHours()).padStart(2, "0") }
function half(date, twelve) { return twelve ? date.getHours() < 12 ? "am" : "pm" : "" }
function time(date, twelve) { return hour(date, twelve) + ":" + String(date.getMinutes()).padStart(2, "0") + (twelve ? " " + half(date, twelve) : "") }
// `format` is one of Qt's with the day before the month: "ddd d MMM", "d MMMM yyyy". The words are always English.
function date(date, format, monthFirst) {
    const wanted = !monthFirst ? format : format.replace(/\bd (MMMM?) (?=y)/, "$1 d, ").replace(/\bd (MMMM?)\b/, "$1 d");
    return Qt.locale("en_US").toString(date, wanted);
}
