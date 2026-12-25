pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "calc.js" as Calc

// What the launcher finds and does. A theme draws `tiles` and `rows`, shows `sel`, and calls move, go and run.
// An entry: { id, name, note, app (for an Emblem) or null, plain (true: a text to read, not a name), run, ask }.
Singleton {
    id: root
    readonly property var tabs: ["all", "apps", "play", "files", "clipboard", "keys", "projects"]
    property bool open: false
    property string tab: "all"
    property string query: ""
    property int sel: 0            // counts through the tiles, then the rows
    property string armed: ""      // the entry that has asked and waits for a second Enter
    property real askedAt
    property var word: null        // what the last command did, for the theme to show: { name, says }
    signal done                    // the launcher may close

    readonly property string text: query.trim()
    readonly property bool sum: text.startsWith("=")
    readonly property bool order: text.startsWith(">")
    readonly property bool home: tab === "all" && !text

    onQueryChanged: { sel = 0; armed = "" }
    onTabChanged: { sel = 0; armed = ""; look() }
    onTextChanged: look()
    onSelChanged: armed = ""
    onOpenChanged: {
        if (!open) { Finder.look(""); return }
        later.start();
    }
    // Everything that starts a program waits until the first frame is out.
    Timer {
        id: later
        interval: 100
        onTriggered: { Games.refresh(60000); Finder.refreshProjects(); root.look() }
    }
    function look() {
        if (!open) return;
        if (tab === "keys") Binds.refresh();
        Finder.look((tab === "files" || tab === "all" && text.length > 2) && !sum && !order ? text : "");
    }

    function show(which) {
        query = "";
        tab = tabs.includes(which) ? which : "all";
        sel = 0;
        armed = "";
    }
    function nextTab(by) { tab = tabs[(tabs.indexOf(tab) + by + tabs.length) % tabs.length] }

    // Up and down go through the rows, with the tiles as one row above them.
    function move(by) {
        const first = tiles.length, last = first + rows.length - 1;
        if (sel < first) { if (by > 0 && rows.length) sel = Math.min(last, first + by - 1) }
        else if (first && sel + by < first) sel = 0;
        else sel = Math.max(first, Math.min(last, sel + by));
    }
    function moveTile(by) {
        if (sel >= tiles.length) return false;
        sel = Math.max(0, Math.min(tiles.length - 1, sel + by));
        return true;
    }
    function go() { const entry = tiles[sel] ?? rows[sel - tiles.length]; if (entry) run(entry) }
    function run(entry) {
        if (entry.ask && armed !== entry.id) { armed = entry.id; askedAt = Date.now(); return }
        if (entry.ask && Date.now() - askedAt < 500) return;    // a double click is not an answer
        if (!entry.run) return;
        if (/^(app|game):/.test(entry.id)) count(entry.id);
        done();
        entry.run();
    }

    // ---- starting things. Lists of words, never a line for a shell.
    readonly property var unit: Quickshell.env("UWSM_WAIT_VARNAMES") ? ["uwsm", "app", "--"] : []    // its own place in the session, as with Super+letter
    function start(words, folder) { Quickshell.execDetached({ command: [...unit, ...words], workingDirectory: folder || Finder.home }) }
    function wordsOf(entry) { return [...(entry.runInTerminal ? [Quickshell.env("TERMINAL") || "kitty", "-e"] : []), ...entry.command.filter(word => !/^%[a-zA-Z]$/.test(word))] }
    function copy(text, what) { Clipboard.copy(text); say(what, "copied") }
    function say(name, says) { word = null; word = { name, says } }

    // ---- how often what was started, for "most used"
    property var used: { try { return JSON.parse(usedFile.text() || "{}") } catch (e) { return {} } }
    function count(id) {
        used = Object.assign({}, used, { [id]: (used[id] ?? 0) + 1 });
        usedFile.setText(JSON.stringify(used));
    }
    FileView { id: usedFile; path: Mode.dir + "/used.json"; blockLoading: true; printErrors: false }

    // ---- commands. One press each. What another part of aryshell does goes through its command line:
    //   aryshell lock           back once the screen is locked, an error when it is not
    //   aryshell awake toggle   shows the new state itself
    //   aryshell light | dark
    //   aryshell wallpaper      the picture chooser
    //   aryshell theme          the theme switcher
    // A part that is not there yet makes aryshell print its help and fail without an error text.
    readonly property var commands: [
        command("lock", "lock the screen", "screen", () => tool.ask("lock", ["lock"], true)),
        command("light", "light mode", "theme white day", () => tool.ask("light", ["light"])),
        command("dark", "dark mode", "theme black night", () => tool.ask("dark", ["dark"])),
        command("stay awake", "no lock, no screen off, no sleep · on or off", "caffeine idle", () => tool.ask("stay awake", ["awake", "toggle"], true)),
        command("do not disturb", Notifs.quiet ? "is on" : "is off", "quiet notifications silent", () => { Notifs.toggleQuiet(); say("do not disturb", Notifs.quiet ? "on" : "off") }),
        command("record", Film.on ? "stop · " + Film.time : "drag to record a part, click to record all", "screen recording film video capture", () => Film.toggle()),
        command("copy text", "read the words in a picture or a video, japanese too", "ocr grab screen read", () => Quickshell.execDetached([Quickshell.shellPath("../bin/aryshell"), "text"])),
        command("wallpaper", "choose a picture", "background picture", () => tool.ask("wallpaper", ["wallpaper"], true)),
        command("theme", "choose a theme", "look style", () => tool.ask("theme", ["theme"], true)),
        command("suspend", "power · locks first", "power sleep", () => tool.ask("suspend", ["lock"], true, () => Quickshell.execDetached(["systemctl", "suspend"])), true),
        command("log out", "power", "power exit leave", () => unit.length ? Quickshell.execDetached(["uwsm", "stop"]) : Hyprland.dispatch("hl.dsp.exit()"), true),
        command("reboot", "power", "power restart", () => Quickshell.execDetached(["systemctl", "reboot"]), true),
        command("power off", "power", "shutdown shut down", () => Quickshell.execDetached(["systemctl", "poweroff"]), true)
    ]
    function command(name, note, also, run, ask) { return { id: "do:" + name, name, note, app: { emblem: "settings", name }, run, ask: !!ask, find: plain(name), also: plain(also) } }

    Process {
        id: tool
        property string name
        property bool silent           // the part shows for itself that it worked
        property var then: null
        function ask(what, words, quiet, next) {
            if (running) return root.say(what, "one moment, " + name + " is still running");
            name = what;
            silent = !!quiet;
            then = next ?? null;
            command = [Quickshell.shellPath("../bin/aryshell"), ...words];
            running = true;
        }
        stdout: StdioCollector { id: said }
        stderr: StdioCollector { id: complaint }
        onExited: code => Qt.callLater(() => {
            const last = text => text.trim().split("\n").pop().slice(0, 80);
            if (code) root.say(name, last(complaint.text) || "not in this version yet");
            else if (then) then();
            else if (!silent) root.say(name, "on");
        })
    }

    // ---- searching. `find` is the name and `also` other words, both in small letters without accents.
    function plain(text) { return (text ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }
    // Smaller is better, -1 is no: the start of the name, the start of a word in it, inside a word, another word, letters in order from the first.
    function fit(words, name, also) {
        let all = 0;
        for (const word of words) {
            const i = name.indexOf(word);
            if (i === 0) continue;
            if (i > 0) { all += /[a-z0-9]/.test(name[i - 1]) ? 2 : 1; continue }
            if (also.includes(word)) { all += 3; continue }
            let at = -1;
            if (word.length < 3 || word[0] !== name[0] || ![...word].every(letter => (at = name.indexOf(letter, at + 1)) >= 0)) return -1;
            all += 5;
        }
        return all + name.length / 1000;
    }
    function filter(entries, words) {
        if (!words.length) return entries;
        const found = [];
        for (const entry of entries) {
            const score = fit(words, entry.find, entry.also ?? "");
            // Among equals: an open window, then what is started often, then the shorter name.
            if (score >= 0) found.push([score - (entry.id.startsWith("window:") ? 0.6 : Math.min(0.5, (used[entry.id] ?? 0) / 20)), entry]);
        }
        return found.sort((a, b) => a[0] - b[0]).map(f => f[1]);
    }

    // Quickshell reads all of them again, one change after the other, whenever anything is written near their folders.
    property var apps: []
    readonly property var installed: DesktopEntries.applications.values
    onInstalledChanged: settle.restart()
    Timer {
        id: settle
        interval: 300
        onTriggered: root.apps = root.installed.filter(entry => !entry.noDisplay).map(entry => {
            // Copies, because an entry is gone once they are read again.
            const words = root.wordsOf(entry), folder = entry.workingDirectory;
            return { id: "app:" + entry.id, name: entry.name, note: entry.genericName || entry.comment, app: Apps.ofEntry(entry), words, run: () => root.start(words, folder),
                find: root.plain(entry.name), also: root.plain([entry.id, entry.genericName, ...entry.keywords].join(" ")) };
        })
    }
    readonly property var usual: ["brave", "kitty", "code", "dolphin", "blender", "obs", "claude", "steam"]
    readonly property var appsByUse: {
        const rank = entry => { const i = usual.indexOf(entry.app.emblem); return i < 0 ? 99 : i };
        return [...apps].sort((a, b) => (used[b.id] ?? 0) - (used[a.id] ?? 0) || rank(a) - rank(b) || a.find.localeCompare(b.find));
    }

    readonly property var games: Games.list.map(game => ({
        id: "game:" + game.run.join(" "), name: game.name, app: game.launcher === "faugus" ? { emblem: "", name: "faugus", icon: "io.github.Faugus.faugus-launcher" } : { emblem: game.launcher, name: game.launcher },
        note: [game.launcher, game.store, game.hours ? game.hours + " h" : "", since(game.last)].filter(part => part).join(" · "),
        run: () => start(game.run), find: plain(game.name), also: plain(game.launcher + " " + game.store + " game")
    }))
    function since(seconds) {
        if (!seconds) return "";
        const day = time => Math.round(new Date(time).setHours(12, 0, 0, 0) / 86400000), days = day(Date.now()) - day(seconds * 1000);
        return days < 1 ? "today" : days < 2 ? "yesterday" : days < 7 ? days + " days ago" : days < 14 ? "last week" : days < 60 ? Math.floor(days / 7) + " weeks ago" : days < 730 ? Math.floor(days / 30) + " months ago" : Math.floor(days / 365) + " years ago";
    }

    // The focused window last: there is no need to go where you are.
    function windows() {
        return [].concat(...Windows.teams.map(team => team.windows.map(w => ({ team, w }))))
            .sort((a, b) => (a.w === Windows.active) - (b.w === Windows.active) || Windows.age(a.w) - Windows.age(b.w))
            .map(({ team, w }) => {
                const app = Apps.of(w), title = Apps.title(w);
                return { id: "window:" + w.address, name: title || app.name, note: (title ? app.name + " · " : "") + "open in " + team.name, app,
                    run: () => Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${w.address}" })`), find: plain(app.name + " " + w.title), also: "" };
            });
    }

    function short(path) { return path.startsWith(Finder.home + "/") ? "~" + path.slice(Finder.home.length) : path }
    function fileEntry(file) {
        const cut = file.path.lastIndexOf("/");
        return { id: "file:" + file.path, name: file.path.slice(cut + 1), note: short(file.path.slice(0, cut)), plain: true, app: { emblem: file.folder ? "dolphin" : "editor", name: "file" },
            run: () => start(["xdg-open", file.path]), find: plain(file.path.slice(cut + 1)), also: "" };
    }
    readonly property var editor: apps.find(app => app.app.emblem === "code")
    readonly property var projects: Finder.projects.map(path => ({
        id: "project:" + path, name: path.slice(path.lastIndexOf("/") + 1), note: short(path), app: { emblem: editor ? "code" : "dolphin", name: "project" },
        run: () => start([...(editor?.words ?? ["xdg-open"]), path]),
        find: plain(path.slice(path.lastIndexOf("/") + 1)), also: plain("project " + short(path))
    }))
    readonly property var binds: Binds.list.map(bind => ({ id: "key:" + bind.keys, name: bind.what, note: bind.keys, plain: true, app: null, find: plain(bind.what), also: bind.keys + " " + bind.keys.replace(/ \+ /g, "+") }))
    readonly property var clips: Clipboard.list.map((text, i) => ({
        id: "clip:" + i, name: text.trim().slice(0, 200).replace(/\s+/g, " "), note: text.length > 80 ? text.length + " characters" : "", plain: true, app: null,
        run: () => copy(text, "clipboard"), find: plain(text.slice(0, 5000)), also: ""
    }))

    readonly property var tiles: open && home ? appsByUse.slice(0, 8) : []
    readonly property var rows: {
        if (!open) return [];
        if (sum) {
            const result = Calc.calculate(text.slice(1));
            return result ? [{ id: "sum", name: result, note: "enter copies it", app: null, run: () => copy(result, result) }] : [];
        }
        const words = plain(order ? text.slice(1) : text).split(/\s+/).filter(word => word);
        if (order) return filter(commands, words);
        const found = entries => filter(entries, words);
        const files = () => filter(Finder.files.map(fileEntry), words).slice(0, 50);
        switch (tab) {
        case "apps": return found(words.length ? apps : appsByUse);
        case "play": return found(games);
        case "files": return files();
        case "clipboard": return found(clips);
        case "keys": return found(binds);
        case "projects": return found(projects);
        }
        if (!words.length) return (games.length ? games : windows()).slice(0, 6);
        // The files come last, because they come late and must not push away what is already chosen.
        return [...filter([...windows(), ...apps, ...games, ...projects, ...commands], words).slice(0, 40), ...files()];
    }
    // What the list is, or why it is empty.
    readonly property string about: {
        if (sum) return "sum";
        if (order) return "commands";
        if (home) return games.length ? "play" : "open windows";
        return tab === "all" ? "found" : tab;
    }
    readonly property string empty: {
        if (sum) return "a sum, like = 12 * (3 + 4)";
        if (tab === "files" && !order) return Finder.searching ? "looking …" : text.length < 2 ? "type at least two letters" : "no file with that name";
        if (text) return "nothing with that name";
        return ({ all: "", play: "no games found", clipboard: "nothing copied yet", projects: "no git project found", keys: "" })[tab] ?? "";
    }
}
