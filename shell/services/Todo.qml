pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "todo.js" as Words

// $XDG_DATA_HOME/aryshell/todo.txt: one task per line. "2026-12-24 10:00 call" has a date, the time is optional; "x " in front is done.
// The owner may edit it too: every change reads it again, touches one line and replaces the file whole.
Singleton {
    id: root
    // A task: { what, time ("10:00" or ""), when (a Date or null), done, text (to change it in a field) }
    readonly property var every: file.text().split("\n").map((raw, at) => {
        const line = raw.trim(), done = line.startsWith("x "), text = done ? line.slice(2).trim() : line;
        if (!text || text.startsWith("#")) return null;
        const [, day, time, what] = /^(?:(\d{4}-\d\d-\d\d)\s+)?(?:(\d\d:\d\d)\s+)?(.*)$/.exec(text);
        const when = day ? new Date(day + "T" + (time ?? "23:59")) : null;
        return when && !isNaN(when) ? { what, time: time ?? "", when, done, text, raw, at } : { what: text, time: "", when: null, done, text, raw, at };
    }).filter(task => task)
    // Every open task, as in the file: `next` is in here too, `rest` is all but `next`.
    readonly property var tasks: every.filter(task => !task.done)
    // For a list to work with: the open ones by their time, then those without one, then what is done, the last ones first.
    readonly property var all: [...tasks.filter(task => task.when).sort((a, b) => a.when - b.when), ...tasks.filter(task => !task.when), ...every.filter(task => task.done).reverse()]
    // The words of what is done, the last ones first: a theme may show them struck out.
    readonly property var done: every.filter(task => task.done).map(task => task.what).reverse()
    readonly property var next: tasks.filter(task => task.when >= clock.date).sort((a, b) => a.when - b.when)[0] ?? null
    // What has a date that is over stays in here until it is done.
    readonly property var rest: tasks.filter(task => task !== next)
    function late(task) { return !task.done && !!task.when && task.when < clock.date }

    // ---- changing it. Each is false when nothing was changed: no words, or the line is not in the file any more.
    // What a text will become, to show it while it is typed: { what, day: "2026-12-26" or "", time: "09:30" or "" }.
    function read(text) { return Words.read(Notifs.clean(text, 500).replace(/\s+/g, " "), new Date()) }
    function add(text) {
        const line = Words.line(read(text));
        return !!line && write(lines => { while (lines.length && !lines[lines.length - 1].trim()) lines.pop(); lines.push(line, "") });
    }
    function change(task, text) { const line = Words.line(read(text)); return !!line && replace(task, [(task.done ? "x " : "") + line]) }
    function tick(task) { return !task.done && replace(task, ["x " + task.raw.trim()]) }
    function untick(task) { return task.done && replace(task, [task.text]) }
    function remove(task) { return replace(task, []) }

    function replace(task, by) {
        return write(lines => {
            const i = lines[task.at] === task.raw ? task.at : lines.indexOf(task.raw);
            if (i < 0) return false;
            lines.splice(i, 1, ...by);
        });
    }
    function write(edit) {
        file.reload();
        file.waitForJob();
        // A file that is there and cannot be read must not be replaced by an empty one.
        if (!file.loaded && file.problem !== FileViewError.FileNotFound) return false;
        const lines = file.loaded ? file.text().split("\n") : [];
        if (edit(lines) === false) return false;
        file.saved = false;
        file.setText(lines.join("\n"));
        file.waitForJob();
        if (!file.saved) file.reload();
        return file.saved;
    }

    // ---- a task whose time has come says so once; one with a day only at nine. What came while the computer was off is told
    // at the next start. The file holds until when it has been looked at, so a date that is put in later than that is not news.
    property real told: Number(toldFile.text()) || 0
    function due(task) { return task.time ? task.when.getTime() : new Date(task.when).setHours(9, 0, 0, 0) }
    function tell() {
        const from = told || Date.now(), now = Date.now(), come = tasks.filter(task => task.when && due(task) > from && due(task) <= now);
        if (come.length > 3) Quickshell.execDetached(["notify-send", "-a", "to-do", "--", come.length + " tasks for now", come.map(task => task.what).join(", ")]);
        else for (const task of come) Quickshell.execDetached(["notify-send", "-a", "to-do", "--", task.what, task.time ? (now - due(task) > 120000 ? "was due at " : "now, ") + task.time : "today"]);
        told = now;
        return come.length > 0;
    }
    function keep() { toldFile.setText(told + "\n") }
    onTasksChanged: soon.restart()
    Timer { id: soon; interval: 3000; onTriggered: { root.tell(); root.keep() } }     // at the start nobody takes notifications yet
    FileView { id: toldFile; path: Mode.dir + "/todo-told"; blockLoading: true; printErrors: false }

    // ---- the same list in the plan of pawday, once `aryshell pawday` has connected it: tools/pawday.py carries over what changed on
    // either side. A moment after a change here, whenever the owner looks, and every other minute for what changed there.
    FileView { id: pawday; path: Mode.dir + "/pawday.json"; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoadFailed: compare.stop(); onLoaded: compare.restart() }
    Timer { id: compare; interval: 120000; repeat: true; triggeredOnStart: true; onTriggered: if (pawday.loaded) sync.running = true }
    Timer { id: changed; interval: 2000; onTriggered: if (pawday.loaded) { if (sync.running) restart(); else sync.running = true } }
    Connections { target: Busy; function onLookingChanged() { if (Busy.looking && pawday.loaded) sync.running = true } }
    Process { id: sync; command: ["python3", Quickshell.shellPath("../tools/pawday.py"), "sync"] }

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: Windows.bare.length > 0 || Busy.looking || Command.open || root.tasks.some(task => task.when); 
        onDateChanged: {
            if (!file.loaded) file.reload();       // a file that was not there cannot be watched
            if (root.tell()) root.keep();
        }
    }
    FileView {
        id: file
        property int problem: 0
        property bool saved: false
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/todo.txt"
        blockLoading: true
        blockWrites: true
        printErrors: false
        watchChanges: true
        onFileChanged: { reload(); changed.restart() }
        onLoadFailed: error => problem = error
        onSaved: saved = true
    }
}
