.pragma library
// The sentences and the breadcrumbs of the page.
const LETTERS = "jklmuiop";
const small = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"];
function number(n) { return small[n] ?? String(n) }
const first = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth", "thirteenth", "fourteenth",
    "fifteenth", "sixteenth", "seventeenth", "eighteenth", "nineteenth", "twentieth"];
function ordinal(n) { return first[n] ?? (n === 30 ? "thirtieth" : (n < 30 ? "twenty-" : "thirty-") + first[n % 10]) }
function kanji(n) { return (n > 19 ? "一二三"[Math.floor(n / 10) - 1] : "") + (n > 9 ? "十" : "") + ("一二三四五六七八九"[n % 10 - 1] ?? "") }
function escape(text) { return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }

// "hop.lua - rice - Visual Studio Code" is code / rice / hop.lua: from the app to what is in front of you.
function crumbs(app, title) {
    const parts = (title ?? "").replace(/\s+/g, " ").trim().split(/ [-—–|·] /).filter(part => part && part.toLowerCase() !== app.name.toLowerCase());
    const last = parts[parts.length - 1]?.toLowerCase() ?? "";
    if (parts.length > 1 && [app.name, app.emblem].some(name => name && last.includes(name.toLowerCase()))) parts.pop();
    return [app.name.toLowerCase(), ...parts.reverse().slice(-3)];
}
// What a copied text is.
function kind(text) { return /^(https?:\/\/|localhost[:\/])\S+$/.test(text) ? "link" : /^#([\da-f]{3}|[\da-f]{6}|[\da-f]{8})$/i.test(text) ? "colour" : "text" }
// A workspace: "2 work", or its name alone when the number says nothing.
function space(team) { return !team ? "desk" : team.id < 0 ? team.name : team.name === "team " + team.id ? team.mark : team.mark + " " + team.name }
