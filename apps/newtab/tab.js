// tools/apps.py writes theme.json next to this page. An open tab looks once a second while it is seen, so it changes too.
const $ = id => document.getElementById(id); let seen = "";
async function look() {
    const text = await (await fetch("theme.json", { cache: "no-store" })).text(); if (text === seen) return;
    const t = JSON.parse(seen = text), root = document.documentElement.style;
    for (const [k, v] of Object.entries(t.colours)) root.setProperty("--" + k, v);
    const { wall, ...fonts } = t.files;
    root.setProperty("--wall", wall ? `url(${wall})` : "none"); $("own").textContent = t.css; $("name").textContent = t.name;
    for (const [name, file] of Object.entries(fonts)) {
        const font = await new FontFace("tab-" + name, `url(${file})`).load();
        for (const old of [...document.fonts]) if (old.family === font.family) document.fonts.delete(old);
        document.fonts.add(font); root.setProperty("--" + name, font.family);
    }
}
function tick() {
    const now = new Date(); $("clock").textContent = now.toLocaleTimeString("en-GB", { hour: "2-digit", minute: "2-digit" });
    $("day").textContent = now.toLocaleDateString("en-GB", { weekday: "long", day: "numeric", month: "long" });
    if (!document.hidden) look().catch(() => {});
}
$("ask").onsubmit = e => { e.preventDefault(); const q = $("q").value.trim(); if (q) chrome.search.query({ text: q, disposition: "CURRENT_TAB" }) };
document.addEventListener("visibilitychange", tick); setInterval(tick, 1000); tick();
