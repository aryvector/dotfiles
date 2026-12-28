pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../flood.js" as Flood

// The themes, and the change from one to another. A Part is one piece of a theme on the screen. On a change every Part
// makes the new piece beside the old one, unseen; only when all are there they take the place of the old ones together.
// An error in any of them leaves everything as it is.
Singleton {
    id: root
    readonly property string folder: "file://" + Quickshell.shellPath("themes") + "/"
    readonly property string pictures: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/"

    property var now                       // the choice that is on the screen, in the form of Choice.data
    property var next: null                // the choice that is being made ready
    property bool covered: true            // the change layer holds the new pieces back until its lids are closed
    property bool playing: false           // and the next change until they are open again
    property bool held: false              // or until the owner has typed a password
    property bool lost: false              // a piece of the main menu failed: there is nothing left to fall back to
    signal begun                           // `next` is being made
    signal shown                           // `now` is on the screen
    signal failed
    Component.onCompleted: now = settle(Choice.data)

    // ---- what a theme says about itself
    property var files: ({})
    // The theme.json of a theme, null when there is none that can be read.
    function json(id) {
        if (id in files) return files[id];
        let found = null;
        if (/^[a-z][a-z0-9-]*$/.test(id)) {
            const file = reader.createObject(root, { path: Quickshell.shellPath(`themes/${id}/theme.json`) });
            try { found = JSON.parse(file.text()) } catch (e) { if (file.loaded) console.warn(`themes/${id}/theme.json:`, e.message) }
            file.destroy();
        }
        return files[id] = found;
    }
    Component { id: reader; FileView { blockLoading: true; printErrors: false } }
    function built(id) { const t = json(id); return !!t && t.status !== "coming" }

    // The same with its folders: what every part gets as `t`. One set of icons everywhere, also in a part from another theme.
    property var dressed: ({})
    function of(id) {
        const icons = source("icons", now) ?? "menu", hung = flooded(now, id), key = [id, icons, hung].join(" ");
        if (!dressed[key]) dressed[key] = Object.assign({}, Flood.dress(json(id), hung), { dir: folder + id + "/", icons: folder + icons + "/icons/" });
        return dressed[key];
    }

    // The picture, for a theme that takes its colours from it.
    function flooded(choice, id) { return json(id)?.floods ? choice.wallpaper[id] ?? "" : "" }

    // The theme that a mixable part comes from, null when nobody has it.
    function source(part, choice) {
        return [choice.mix[choice.theme]?.[part], choice.theme].find(id => id && built(id) && json(id).parts?.[part]) ?? null;
    }
    function sourceOf(name, choice) {
        const part = { WindowSwitcher: "window", Clock: "clock" }[name];
        return part && source(part, choice) || choice.theme;
    }
    function settle(choice) {
        if (built(choice.theme)) return choice;
        say(`${choice.theme}: there is no such theme, the main menu is on`);
        return Object.assign({}, choice, { theme: "menu" });
    }

    property var fonts: ({})
    function loadFonts(id) {
        for (const file of json(id).fonts.files ?? []) if (!fonts[id + file]) fonts[id + file] = font.createObject(root, { source: folder + id + "/" + file });
    }
    Component { id: font; FontLoader {} }

    // 3 is Hyprland's sign for an error, 1 for a hint.
    function say(text, sign = 3) {
        if (sign === 3) console.warn(text);
        Quickshell.execDetached(["hyprctl", "-q", "notify", String(sign), sign === 3 ? "8000" : "3000", "0", text.slice(0, 200)]);
    }

    // ---- the change
    property var parts: []
    property string error
    property var bad: []                   // themes that failed since the start: `next` passes them by
    readonly property bool busy: next !== null || playing || held || drop.running || frames.running

    Connections { target: Choice; function onDataChanged() { root.start() } }
    onBusyChanged: if (!busy) Qt.callLater(start)

    function start() {
        if (busy || Choice.data === now) return;
        if (!built(Choice.data.theme)) {
            say(`${Choice.data.theme}: ${json(Choice.data.theme) ? "is not built yet" : "there is no such theme"}`);
            return Choice.set({ theme: now.theme });
        }
        // A mix that was kept or a face that was pinned changes nothing on the screen.
        if (["theme", "look", "wallpaper", "mix", "hidden", "motion"].every(key => JSON.stringify(Choice.data[key]) === JSON.stringify(now[key]))) return now = Choice.data;
        error = "";
        next = Choice.data;
        begun();
        patience.restart();
        // A clock belongs to its desktop: with a new desktop comes a new one.
        for (const part of parts) if (part.name !== "Clock" || next.theme === now.theme) part.prepare(sourceOf(part.name, next));
        look();
    }
    // Every part calls this when it has made its piece or could not.
    function look() {
        if (!next) return;
        if (error) return giveUp();
        if (covered && parts.every(part => part.ready)) commit();
    }
    onCoveredChanged: look()
    Timer { id: patience; interval: 3000; onTriggered: if (root.next && !root.parts.every(part => part.ready)) { root.error = "it was not ready after 3 seconds"; root.giveUp() } }

    function commit() {
        patience.stop();
        const before = now;
        now = next;
        // A desktop that gets its size can let go of its clock while the others are shown.
        for (const part of parts) if (parts.includes(part)) part.show();
        // What Hyprland draws for a theme stands in its hypr.lua, which hypr/init.lua runs.
        frames.running = (before.theme !== now.theme || before.look !== now.look || flooded(before, now.theme) !== flooded(now, now.theme)) && !!(json(before.theme).hypr || json(now.theme).hypr);
        next = null;
        if (!frames.running) done();
    }
    // Loading forgets the timer in hypr/themes.lua that gives the keys back, so nothing of ours goes before it is over.
    Process { id: frames; command: ["hyprctl", "-q", "reload", "config-only"]; onExited: root.done() }
    function done() {
        drop.restart();
        shown();
    }
    function giveUp() {
        const theme = next.theme;
        if (theme !== now.theme) bad = [...bad, theme];
        patience.stop();
        for (const part of parts) part.forget();
        // Not when the owner has already chosen something else.
        if (Choice.data === next) { Choice.set(now); now = Choice.data }
        next = null;
        say(`${theme} has an error, ${json(now.theme).name} stays on: ${error}`);
        failed();
    }
    // The old pieces go when the new ones have been drawn.
    Timer { id: drop; interval: 100; onTriggered: { for (const part of root.parts) part.drop(); gc() } }
}
