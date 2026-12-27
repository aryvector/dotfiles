import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core

// The dashboard without a look: which part has the keys, which line in it, and what each key does. The same in every theme.
// A theme puts one in its Dashboard, hands it the keys and draws what it says:
//   Board { id: board; onLeave: root.leave() }      Keys.onPressed: event => board.key(event)
// A BoardField, or for the note a BoardText, shows while `typing` is its name; its text is `draft`.
Scope {
    id: root
    signal leave
    readonly property var parts: ["t", "d", "f", "s", "n", "v", "p", "u"]
    readonly property var names: ({ t: "to do", d: "days", f: "focus", s: "screenshots", n: "note", v: "loudness", p: "programs", u: "updates" })
    property string part: ({ plan: "t", updates: "u" })[Busy.part] ?? ""     // "" until a key or a click chose one
    property int at: 0                   // the line in it: a task, a program, a picture; in "v" 0 is all of it
    property bool help: false            // "?": the theme shows `keys`
    readonly property var keys: [["t", "write a task"], ["d", "days"], ["f", "focus"], ["v", "loudness"], ["p", "programs"], ["n", "note"], ["s", "screenshots"], ["u", "updates"],
        ["1 to 8", "switches"], ["space", "song, or tick a task"], ["↑ ↓ ← →", "in a part"], ["enter", "do it"], ["del", "take it away"], ["tab", "next part"], ["esc", "back, then close"]]

    // ---- the fields. "new": a task, "day": one for `day`, "edit": the words of `edited`, "note"
    property string typing: ""
    property string draft: ""
    property var edited: null
    function type(what, words = "") { draft = words; typing = what }
    function write() { goTo("t"); type("new") }
    function edit(task) { goTo("t"); at = Math.max(0, tasks.indexOf(task)); edited = task; type("edit", task.text) }
    function note() { goTo("n"); type("note", Memo.text) }
    function stop() { if (typing === "note") Memo.keep(); typing = ""; draft = ""; edited = null }
    // Enter in a field. False when the words are nothing.
    function accept() {
        if (typing === "note") return true;
        const words = typing === "day" ? iso(day) + " " + draft : draft, done = !draft.trim() ? false : typing === "edit" ? Todo.change(edited, words) : Todo.add(words);
        if (done && typing !== "new") stop(); else if (done) draft = "";
        return done;
    }
    onDraftChanged: if (typing === "note") Memo.write(draft)
    // How the words were read, { what, day: "2026-12-30" or "", time }, and in words: "wed 30 dec, 09:30".
    readonly property var meant: typing === "new" || typing === "edit" ? Todo.read(draft) : typing === "day" ? Object.assign(Todo.read(iso(day) + " " + draft), { day: iso(day) }) : null
    readonly property string meaning: !meant ? "" : [meant.day ? Settings.date(new Date(meant.day + "T12:00"), "ddd d MMM").toLowerCase() : "", meant.time ? Settings.time(new Date("2026-01-01T" + meant.time)) : ""].filter(word => word).join(", ")

    // ---- the days
    property date day: new Date()
    function iso(date) { return Qt.formatDate(date, "yyyy-MM-dd") }
    function pick(date) { goTo("d"); day = date }
    function open(date) { pick(date); type("day") }
    function move(days) { const to = new Date(day); to.setDate(to.getDate() + days); day = to }
    function on(date) { const that = iso(date); return Todo.all.filter(task => task.when && iso(task.when) === that) }
    // When a task is due, in words: "tomorrow 09:30", "thu", "24 dec", "" without a day.
    function when(task) {
        if (!task?.when) return "";
        const now = clock.date, start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()), far = Math.round((start(task.when) - start(now)) / 86400000);
        return [far === 0 ? "today" : far === 1 ? "tomorrow" : far === -1 ? "yesterday" : Settings.date(task.when, far > 0 && far < 7 ? "ddd" : "d MMM").toLowerCase(), task.time ? Settings.time(task.when) : ""].filter(part => part).join(" ");
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date
    // ISO 8601: the week belongs to the year of its Thursday.
    readonly property int week: { const d = clock.date, th = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7); return 1 + Math.floor(Math.round((th - new Date(th.getFullYear(), 0, 1)) / 86400000) / 7) }
    // The six weeks around `day`, from the first day of the week the owner has chosen: [{ date, inside, today, picked, marked, tasks }]
    readonly property var month: {
        const now = clock.date, first = new Date(day.getFullYear(), day.getMonth(), 1), back = Settings.column(first);
        return Array.from({ length: 42 }, (_, i) => {
            const date = new Date(first.getFullYear(), first.getMonth(), 1 - back + i), id = iso(date);
            return { date, inside: date.getMonth() === first.getMonth(), today: id === iso(now), picked: part === "d" && id === iso(day), marked: meant?.day === id, tasks: on(date).filter(task => !task.done).length };
        });
    }

    // ---- the lists
    readonly property var tasks: Todo.all
    readonly property var task: part === "t" ? tasks[at] ?? null : null
    readonly property var programs: Busiest.list
    readonly property var program: part === "p" ? programs[at] ?? null : null
    readonly property var shots: Shots.list
    readonly property var shot: part === "s" ? shots[at] ?? null : null
    PwObjectTracker { objects: Audio.programs }
    // All of it, then each program that plays: { name, node, volume (0 to 1), muted }
    readonly property var voices: [{ name: "all of it", node: Audio.speaker }, ...Audio.programs.map(node => ({ name: Notifs.clean(node.properties["application.name"] || node.description || node.name, 24).toLowerCase(), node }))]
        .map(v => Object.assign(v, { volume: v.node?.audio?.volume ?? 0, muted: v.node?.audio?.muted ?? false }))
    readonly property int count: ({ t: tasks.length, p: programs.length, s: shots.length, v: voices.length })[part] ?? 0
    onCountChanged: if (at >= count) at = Math.max(0, count - 1)
    function loud(voice, to) { if (!voice?.node?.audio) return; voice.node.audio.volume = Math.max(0, Math.min(1, to)); if (to > 0) voice.node.audio.muted = false }
    function mute(voice) { if (voice?.node?.audio) voice.node.audio.muted = !voice.node.audio.muted }
    function output(by = 1) { const all = Audio.speakers; if (all.length > 1) Audio.use(all[(all.indexOf(Audio.speaker) + by + all.length) % all.length]) }

    // ---- the eight switches: { name, label, sign, on, detail, here, press, more (its list in the control panel) }
    readonly property var switches: [["wifi", "wi-fi", "network"], ["bluetooth", "bluetooth", "bluetooth"], ["vpn", "vpn", ""], ["quiet", "quiet", ""], ["night", "night light", ""], ["light", "light look", ""], ["awake", "awake", ""]]
        .map(([name, label, more]) => {
            const one = Switches.here.find(s => s.name === name);
            return { name, label, here: !!one, on: one?.on ?? false, detail: one?.detail ?? "not here", press: () => Switches.press(name), more: () => Busy.toggle("config", more) };
        }).concat([{ name: "power", label: "power", here: Switches.profiles.length > 0, on: Switches.profile === "fast", detail: Switches.profile || "not here", more: () => Busy.toggle("config"),
            press: () => { const all = Switches.profiles; if (all.length) Switches.setProfile(all[(all.findIndex(p => p.name === Switches.profile) + 1) % all.length].name) } }])

    // ---- the keys
    function goTo(name) { if (typing) stop(); if (part !== name) { part = name; at = 0 } }
    // What enter does in a part, and a double click on its line.
    function run() {
        if (part === "t") { if (task) edit(task); else write() }
        else if (part === "d") type("day");
        else if (part === "f") Pomodoro.toggle();
        else if (part === "s") Shots.copy(shot);
        else if (part === "n") note();
        else if (part === "v") mute(voices[at]);
        else if (part === "p") Busiest.show(program);
        else if (part === "u" && Updates.list.length) Updates.install();
    }
    function away() {
        if (task) Todo.remove(task);
        else if (program) Busiest.ask(program);
        else if (shot) Shots.remove(shot);
    }
    function arrow(dx, dy) {
        if (part === "d") return move(dx + 7 * dy);
        if (part === "v" && dx) return loud(voices[at], voices[at].volume + dx * 0.05);
        const by = part === "s" ? dx || dy : dy;
        if (part === "t" && at === 0 && by < 0) return write();
        if (count) at = Math.max(0, Math.min(count - 1, at + by));
    }
    property bool sure: false            // the answer that is chosen; "no" comes first, so a hasty enter stops nothing
    readonly property var asks: Busiest.asked
    onAsksChanged: sure = false
    // The question in words: { title, line, no, yes }, null without one. "no" stands first.
    readonly property var question: asks ? Busiest.hard ? { title: `end ${asks.name} now?`, line: "It did not close by itself. What is not saved is lost.", no: "let it work", yes: "yes, end it" }
            : { title: `close ${asks.name}?`, line: asks.windows.length ? "It is asked to close, so it can offer to save." : "It has no window. It is asked to stop.", no: "let it work", yes: "yes, close it" }
        : Switches.ask === "vpn" ? { title: "vpn off?", line: "Your real address becomes visible at once.", no: "no, keep it", yes: "yes, turn it off" } : null
    function answer(yes) { sure = false; if (asks) yes ? Busiest.yes() : Busiest.no(); else Switches.answer(yes) }
    // From a field: only what is not text. True when it was taken.
    function fieldKey(event) {
        if (event.key === Qt.Key_Escape) { stop(); return true }
        if (typing === "note") return false;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { accept(); return true }
        if (typing === "new" && event.key === Qt.Key_Down && tasks.length) { stop(); at = 0; return true }
        return false;
    }
    function key(event) {
        const k = event.key, letter = event.text.toLowerCase();
        event.accepted = true;
        if (typing) { event.accepted = fieldKey(event); return }
        if (asks || Switches.ask) {
            if (k === Qt.Key_Left || k === Qt.Key_Right || k === Qt.Key_Tab) sure = !sure;
            else if (k === Qt.Key_Escape) answer(false);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) answer(sure)
            return;
        }
        if (help) return help = false;
        if (k === Qt.Key_Escape) return leave();
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return event.accepted = false;
        const code = event.nativeScanCode, digit = code >= 10 && code <= 17 ? code - 9 : "12345678".indexOf(event.text || " ") + 1;
        if (k === Qt.Key_Up) arrow(0, -1);
        else if (k === Qt.Key_Down) arrow(0, 1);
        else if (k === Qt.Key_Left) arrow(-1, 0);
        else if (k === Qt.Key_Right) arrow(1, 0);
        else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) goTo(parts[(parts.indexOf(part) + (k === Qt.Key_Tab ? 1 : part ? -1 : 0) + parts.length) % parts.length]);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) run();
        else if (k === Qt.Key_Space) { if (task) task.done ? Todo.untick(task) : Todo.tick(task); else Media.toggle() }
        else if (k === Qt.Key_Delete || k === Qt.Key_Backspace || letter === "x" && part === "p") away();
        else if (k === Qt.Key_Home && part === "d") day = new Date();
        else if (letter === "?") help = true;
        else if (part === "s" && letter === "e") Shots.drawOn(shot);
        else if (part === "s" && letter === "o") Shots.open(shot);
        else if (part === "v" && letter === "m") mute(voices[at]);
        else if (part === "v" && letter === "o") output();
        else if (letter === "f" && task && !task.done) Pomodoro.on(task);
        else if (letter === "f") { goTo("f"); Pomodoro.toggle() }
        else if (letter === "t" || letter === "+") write();
        else if (letter === "n") note();
        else if (parts.includes(letter)) goTo(letter);
        else if (digit) switches[digit - 1].press();
        else event.accepted = false;
    }
    Component.onCompleted: Updates.look()

    // For tools/check-board.py.
    IpcHandler {
        target: "board"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1"
        function state(): string {
            return JSON.stringify({ part: root.part, at: root.at, typing: root.typing, draft: root.draft, meaning: root.meaning, day: root.iso(root.day), help: root.help, tasks: root.tasks.map(t => t.raw), marked: root.month.filter(d => d.marked).map(d => root.iso(d.date)),
                month: root.month.filter(d => d.inside).length, first: root.month[0].date.getDay(), programs: root.programs.map(p => ({ name: p.name, cpu: p.cpu, windows: p.windows.length })), asked: root.asks?.name ?? "", hard: Busiest.hard, sure: root.sure,
                voices: root.voices.map(v => [v.name, Math.round(100 * v.volume), v.muted]), shots: root.shots.map(s => s.path), note: Memo.text, kept: Memo.kept, focus: [Pomodoro.running, Pomodoro.task?.what ?? ""], disks: Stats.disks.map(d => d.name),
                rain: Weather.rainWords, switches: root.switches.map(s => [s.name, s.here, s.on]) });
        }
    }
}
