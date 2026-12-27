pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "calc.js" as Calc

// What the launcher finds and does. A theme draws `tiles` and `rows`, shows `sel`, and calls move, go and run.
// An entry: { id, name, note, app (for an Emblem) or null, plain (true: a text to read, not a name), run, ask, stay }.
Singleton {
    id: root
    readonly property var tabs: ["all", "apps", "play", "files", "clipboard", "keys", "projects", "actions"]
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
    // Without the "=" only what can be nothing else: a sign between two numbers, or a function. Not a date.
    readonly property string plainSum: /^[-+(.\d].* (in|to|as) \S+$|[\d)%]\s*[-+*\/^×·÷−]\s*[-.(\d]|[a-z]\(.*\d/i.test(text) && !/^\d+([-\/])\d+\1\d+$/.test(text) ? Calc.calculate(text) : ""
    readonly property bool order: text.startsWith(">")
    readonly property bool emoji: text.startsWith(":")
    readonly property bool task: /^\+ *[a-z]|^\+ +\S/i.test(text)
    // "10 min", "1h30", "timer 10": a bare number is no time.
    readonly property string span: /^timer /i.test(text) ? text.slice(6) : /^\d.*[a-z]/i.test(text) ? text : ""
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
        onTriggered: { Games.refresh(60000); Finder.refreshProjects(); Binds.refresh(); Switches.look(); if (!Brightness.asked) Brightness.look(); root.look() }
    }
    function look() {
        if (!open) return;
        if (tab === "keys") Binds.refresh();
        Finder.look((tab === "files" || tab === "all" && text.length > 2) && !sum && !order && !emoji && !task ? text : "");
    }

    function show(which) {
        query = which === "emoji" ? ":" : "";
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
    // Alt+1 to Alt+9 take a row on the screen. For the key handler of a theme: true when it was one of them.
    //   if (Command.pick(event, root.first, root.shown)) return;      the number of the first row, and how many there are
    function pick(event, first, shown) {
        const nth = event.nativeScanCode - 10;      // the place on the keyboard: on a French one Alt+1 is no 1
        if (!(event.modifiers & Qt.AltModifier) || nth < 0 || nth > 8) return false;
        event.accepted = true;
        if (event.isAutoRepeat || nth >= shown || !rows[first + nth]) return true;
        sel = tiles.length + first + nth;
        go();
        return true;
    }
    function go() { const entry = tiles[sel] ?? rows[sel - tiles.length]; if (entry) run(entry) }
    function run(entry) {
        if (entry.ask && armed !== entry.id) { armed = entry.id; askedAt = Date.now(); return }
        if (entry.ask && Date.now() - askedAt < 500) return;    // a double click is not an answer
        if (!entry.run) return;
        if (/^(app|game|emoji):/.test(entry.id)) count(entry.id);
        if (!entry.stay) done();
        entry.run();
    }

    // ---- starting things. Lists of words, never a line for a shell.
    readonly property var unit: Quickshell.env("UWSM_WAIT_VARNAMES") ? ["uwsm", "app", "--"] : []    // its own place in the session, as with Super+letter
    function start(words, folder) { Quickshell.execDetached({ command: [...unit, ...words], workingDirectory: folder || Finder.home }) }
    function wordsOf(entry) { return [...(entry.runInTerminal ? [Settings.terminal, "-e"] : []), ...entry.command.filter(word => !/^%[a-zA-Z]$/.test(word))] }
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
    readonly property var switches: ({ wifi: "wifi wireless network internet", bluetooth: "headphones wireless", night: "nightlight blue warm red", quiet: "dnd quiet notifications silent" })
    readonly property var commands: [
        command("lock", "lock the screen", "screen", () => tool.ask("lock", ["lock"], true)),
        command("light", "light mode", "theme white day", () => tool.ask("light", ["light"])),
        command("dark", "dark mode", "theme black night", () => tool.ask("dark", ["dark"])),
        ...Switches.here.filter(one => switches[one.name]).map(one => command(one.label, one.detail, switches[one.name], () => press(one))),
        command("stay awake", "no lock, no screen off, no sleep · on or off", "caffeine idle", () => tool.ask("stay awake", ["awake", "toggle"], true)),
        command("volume mute", Audio.muted ? "is on" : "is off", "sound silent speaker unmute", () => Audio.mute()),
        ...["up", "down"].map(way => Object.assign(command("brightness " + way, Brightness.note || Math.round(100 * Brightness.value) + " %", way === "up" ? "brighter screen light" : "darker dim screen",
            () => Brightness.here ? Brightness.put(Brightness.value + (way === "up" ? 0.1 : -0.1)) : say("brightness", Brightness.note)), { stay: Brightness.here })),
        command("timer", Pomodoro.running ? "stop · " + Pomodoro.time : "start · " + Pomodoro.time, "focus pomodoro clock break pause", () => { Pomodoro.toggle(); say("timer", Pomodoro.running ? "runs, " + Pomodoro.time : "stopped") }),
        command("screenshot", "drag to take a part, click to take all", "screen picture capture print", () => Quickshell.execDetached([Quickshell.shellPath("../bin/aryshell"), "screenshot"])),
        command("record", Film.on ? "stop · " + Film.time : "drag to record a part, click to record all", "screen recording film video capture", () => Film.toggle()),
        command("colour", "click a point of the screen to copy its colour", "color picker hex pipette", () => Quickshell.execDetached([Quickshell.shellPath("../bin/aryshell"), "colour"])),
        Object.assign(command("emoji", "type a word after the :", "smiley sign", () => show("emoji")), { stay: true }),
        command("copy text", "read the words or the qr code in a picture or a video", "ocr grab screen read japanese", () => Quickshell.execDetached([Quickshell.shellPath("../bin/aryshell"), "text"])),
        command("wallpaper", "choose a picture", "background picture", () => tool.ask("wallpaper", ["wallpaper"], true)),
        command("theme", "choose a theme", "look style", () => tool.ask("theme", ["theme"], true)),
        command("settings", "clock, weather, programs, sounds, timer, shortcuts", "options preferences config control panel", () => Settings.show()),
        command("sleep", "power · locks first", "power suspend standby", () => tool.ask("sleep", ["lock"], true, () => Quickshell.execDetached(["systemctl", "suspend"])), true),
        command("log out", "power", "power exit leave", () => logOut(), true),
        command("restart", "power", "power reboot", () => Quickshell.execDetached(["systemctl", "reboot"]), true),
        command("shut down", "power", "shutdown power off turn off", () => Quickshell.execDetached(["systemctl", "poweroff"]), true)
    ]
    function logOut() { if (unit.length) Quickshell.execDetached(["uwsm", "stop"]); else Hyprland.dispatch("hl.dsp.exit()") }
    // It says what became of it once the thing itself has answered.
    property var waits: null
    function press(one) { waits = one; Switches.press(one.name) }
    Connections {
        target: Switches
        function onPressedChanged() {
            const one = root.waits;
            if (Switches.pressed || !one) return;
            root.waits = null;
            root.say(one.label, Switches.said.startsWith(one.label) ? one.on ? "on" : "off" : Switches.said);
        }
    }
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
            if (code) root.say(name, last(complaint.text) || "did not work");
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
    // One wrong, missing, extra or swapped letter, but not the first one: "firefx", "setings".
    function near(word, right) {
        let i = 0;
        while (i < word.length && word[i] === right[i]) i++;
        return i > 0 && (right.startsWith(word.slice(i + 1), i) || right.startsWith(word.slice(i + 1), i + 1) || right.startsWith(word.slice(i), i + 1)
            || word[i] === right[i + 1] && word[i + 1] === right[i] && right.startsWith(word.slice(i + 2), i + 2));
    }
    function slip(words, text) {
        const known = text.split(/[^a-z0-9]+/);
        return words.every(word => known.some(right => right.startsWith(word) || word.length > 3 && Math.abs(right.length - word.length) < 3 && near(word, right)));
    }
    // What a kind of entry stands behind, so that a program is not beaten by a window, a command or a key that only begins alike.
    readonly property var behind: ({ window: 0.1, do: 0.6, key: 2.2 })
    function filter(entries, words) {
        if (!words.length) return entries;
        // Among equals: what is started often, then the shorter name.
        const place = (score, entry) => [score + (behind[entry.id.split(":")[0]] ?? 0) - Math.min(0.5, (used[entry.id] ?? 0) / 20), entry];
        let found = [];
        for (const entry of entries) {
            const scores = [fit(words, entry.find, entry.also ?? ""), entry.called ? fit(words, entry.called, "") : -1].filter(score => score >= 0);
            if (scores.length) found.push(place(Math.min(...scores), entry));
        }
        // Nothing, or only letters that happen to be in there: then it may be a slip.
        if (!found.some(f => f[0] < 5)) {
            const slips = entries.filter(entry => entry.find.length < 200).map(entry => place(slip(words, entry.find + " " + (entry.called ?? "")) ? 3 : slip(words, entry.also ?? "") ? 4 : 99, entry)).filter(f => f[0] < 90);
            found = [...slips, ...found.filter(f => !slips.some(other => other[1] === f[1]))];
        }
        // The windows of a program that was meant come right after it.
        const key = entry => entry.app.emblem || entry.app.name;
        for (const f of found) {
            if (!f[1].id.startsWith("window:") || f[0] >= 1) continue;
            const own = found.filter(other => other[1].id.startsWith("app:") && key(other[1]) === key(f[1])).map(other => other[0]);
            if (own.length) f[0] = Math.min(...own) + f[0] / 10000;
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
                find: root.plain(entry.name), called: root.plain(Apps.ofEntry(entry).name), also: root.plain([entry.id, entry.genericName, ...entry.keywords].join(" ")) };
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
                return { id: "window:" + w.address, name: title || app.name, note: (title ? app.name + " · " : "") + "open in " + Windows.called(team), app,
                    run: () => Windows.go(w), find: plain(app.name + " " + w.title), also: "" };
            });
    }

    function answer(result) { return { id: "sum", name: result, note: "enter copies it", app: null, run: () => copy(result.split(" ")[0], result) } }      // of "8.04672 km" the number
    function timerEntry() { return { id: "timer", name: span.trim(), note: "enter starts a timer", app: { emblem: "settings", name: "timer" }, run: () => { if (Pomodoro.count(span)) say("timer", "runs, " + Pomodoro.time) } } }
    // It shows how the words were understood.
    function taskEntry() {
        const read = Todo.read(text.slice(1)), day = read.day ? Settings.date(new Date(read.day + "T12:00"), "ddd d MMM").toLowerCase() : "", time = read.time ? Settings.time(new Date(read.day + "T" + read.time)) : "";
        return { id: "task", name: read.what, note: [day, time, "onto the to-do list"].filter(part => part).join(" · "), plain: true, app: null, run: () => say("to-do", Todo.add(text.slice(1)) ? "added" : "could not be written") };
    }
    // Read when the first ":" is typed. A line: the sign, its name, other words.
    property bool signsWanted: false
    onEmojiChanged: if (emoji) signsWanted = true
    FileView { id: signFile; path: root.signsWanted ? Quickshell.shellPath("services/emoji.txt") : ""; blockLoading: true }
    readonly property var signs: signsWanted ? signFile.text().split("\n").filter(line => line && !line.startsWith("#")).map(line => {
        const [sign, name, also] = line.split("\t");
        return { id: "emoji:" + sign, name: sign + "  " + name, note: also, plain: true, app: null, run: () => copy(sign, sign), find: name, also };
    }) : []
    // The address goes to the default browser. The words leave the machine only on Enter.
    function webEntry() {
        return { id: "web", name: text, note: "search the web", plain: true, app: { emblem: "", name: "web", icon: "web-browser" }, run: () => start(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(text)]) };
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
    readonly property var binds: Binds.list.map(bind => ({ id: "key:" + bind.keys, name: bind.what, note: bind.keys, group: bind.group, plain: true, app: null, find: plain(bind.what),
        also: [bind.keys, bind.keys.replace(/ \+ /g, "+"), bind.group, / to \d$/.test(bind.keys) ? "1 2 3 4 5 6 7 8 9" : ""].join(" ") }))
    readonly property var clips: Clipboard.items.map((item, i) => ({
        id: "clip:" + i, name: item.picture ? "picture" : item.text.trim().slice(0, 200).replace(/\s+/g, " "), note: [item.pinned ? "pinned" : "", item.text.length > 80 ? item.text.length + " characters" : ""].filter(part => part).join(" · "),
        plain: true, app: null, clip: item, run: () => copy(item, "clipboard"), find: item.picture ? "picture image screenshot" : plain(item.text.slice(0, 5000)), also: ""
    }))

    readonly property var tiles: open && home ? appsByUse.slice(0, 8) : []
    readonly property var rows: {
        if (!open) return [];
        if (sum) {
            const result = Calc.calculate(text.slice(1));
            return result ? [answer(result)] : [];
        }
        if (task) return [taskEntry()];
        const words = plain(order || emoji ? text.slice(1) : text).split(/\s+/).filter(word => word);
        if (order) return filter(commands, words);
        if (emoji) return (words.length ? filter(signs, words) : [...signs].sort((a, b) => (used[b.id] ?? 0) - (used[a.id] ?? 0))).slice(0, 100);
        const found = entries => filter(entries, words);
        const files = () => filter(Finder.files.map(fileEntry), words).slice(0, 50);
        switch (tab) {
        case "apps": return found(words.length ? apps : appsByUse);
        case "play": return found(games);
        case "files": return files();
        case "clipboard": return found(clips);
        case "keys": return found(binds);
        case "projects": return found(projects);
        case "actions": return found(commands);
        }
        if (!words.length) return (games.length ? games : windows()).slice(0, 6);
        // The files come late and must not push away what is already chosen, so they stand below. The web is the last: it waits for them.
        return [...plainSum ? [answer(plainSum)] : [], ...Pomodoro.read(span) ? [timerEntry()] : [], ...filter([...windows(), ...apps, ...games, ...projects, ...commands, ...binds.filter((bind, i) => binds.findIndex(other => other.name === bind.name) === i)], words).slice(0, 40), ...files(), ...Finder.searching ? [] : [webEntry()]];
    }
    // What the list is, or why it is empty.
    readonly property string about: {
        if (sum) return "sum";
        if (order) return "commands";
        if (emoji) return "emoji";
        if (task) return "to-do";
        if (home) return games.length ? "play" : "open windows";
        return tab === "all" ? "found" : tab;
    }
    readonly property string empty: {
        if (sum) return "a sum, like = 12 * (3 + 4)";
        if (emoji) return "no emoji with that name";
        if (tab === "files" && !order) return Finder.searching ? "looking …" : text.length < 2 ? "type at least two letters" : "no file with that name";
        if (text) return tab === "all" ? "looking …" : "nothing with that name";
        return ({ all: "", play: "no games found", clipboard: "nothing copied yet", projects: "no git project found", keys: "" })[tab] ?? "";
    }
}
