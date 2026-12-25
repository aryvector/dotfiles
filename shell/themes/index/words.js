.pragma library
// The sentences and the breadcrumbs of the page.
const LETTERS = "jklmuiop";
const small = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"];
function number(n) { return small[n] ?? String(n) }
function kanji(n) { return (n > 19 ? "一二三"[Math.floor(n / 10) - 1] : "") + (n > 9 ? "十" : "") + ("一二三四五六七八九"[n % 10 - 1] ?? "") }
function escape(text) { return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }

// "hop.lua - rice - Visual Studio Code" is code / rice / hop.lua: from the app to what is in front of you. Only short names are
// such a way; a sentence with a dash in it stays as it is.
function crumbs(app, title) {
    const parts = (title ?? "").replace(/\s+/g, " ").trim().split(/ [-—–|·] /).filter(part => part && part.toLowerCase() !== app.name.toLowerCase());
    const last = parts[parts.length - 1]?.toLowerCase() ?? "";
    if (parts.length > 1 && [app.name, app.emblem].some(name => name && last.includes(name.toLowerCase()))) parts.pop();
    if (parts.length > 3 || parts.some(part => part.length > 24)) return [app.name.toLowerCase(), parts.join(" · ")];
    return [app.name.toLowerCase(), ...parts.reverse()];
}
// What a copied text is.
function kind(text) { return /^(https?:\/\/|localhost[:\/])\S+$/.test(text) ? "link" : /^#([\da-f]{3}|[\da-f]{6}|[\da-f]{8})$/i.test(text) ? "colour" : "text" }
