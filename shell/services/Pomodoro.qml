pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The focus timer: work, then a rest, both as long as the owner likes (Choice.data.work and .rest, in minutes). And a plain
// timer, "timer 10 min", which takes its place: a focus that ran waits, and stands there again afterwards. Each ends with a
// notification and a sound, and starts nothing by itself.
Singleton {
    id: root
    readonly property int work: minutes(Choice.data.work, 25) * 60      // seconds, as all of these
    readonly property int rest: minutes(Choice.data.rest, 5) * 60
    property int plain: 0          // the length of the plain timer, 0 without one
    property bool resting: false
    property bool running: false
    property bool begun: false     // it runs, or was stopped on the way: "from the start" means something
    property int left: work
    readonly property int total: plain || (resting ? rest : work)
    readonly property string name: plain ? "timer" : resting ? "break" : "focus"
    readonly property string about: plain ? `a timer of ${words(plain)}` : resting ? `a break of ${words(rest)}` : `then a break of ${words(rest)}`
    property real end              // when it is over, in ms: right even after the computer slept
    readonly property string time: String(Math.floor(left / 60)).padStart(2, "0") + ":" + String(left % 60).padStart(2, "0")
    readonly property int today: {
        const [day, n] = file.text().trim().split(" ");
        return day === Qt.formatDate(clock.date, "yyyy-MM-dd") ? Number(n) : 0;
    }
    property var waiting: null     // the focus that the plain timer has interrupted
    // What the focus is for: a line of the to-do list, "" without one. It goes when the line does.
    property string line
    readonly property var task: line ? Todo.tasks.find(task => task.raw === line) ?? null : null
    function on(task) { line = task.raw; if (!running && !plain) { if (resting) reset(); toggle() } }
    // The task is done, and with it the focus. False when nothing was changed.
    function finish() { if (!task || !Todo.tick(task)) return false; line = ""; if (!plain) reset(); return true }

    function minutes(n, usual) { return Number.isFinite(n) && n >= 1 ? Math.min(600, Math.round(n)) : usual }
    function words(seconds) { return seconds < 60 ? seconds + " s" : (seconds % 60 ? (seconds / 60).toFixed(1) : seconds / 60) + " min" }
    function setLengths(work, rest) { Choice.set({ work: minutes(work, 25), rest: minutes(rest, 5) }) }
    onTotalChanged: if (!begun) left = total

    function toggle() {
        if (!running) end = Date.now() + left * 1000;
        running = !running;
        begun = true;
    }
    function reset() { if (plain) return back(); running = begun = resting = false; left = work }

    // "10", "10 min", "90 s", "1 h", "1h30", "1 h 30 min" as seconds; 0 when it is none of these or more than a day.
    function read(text) {
        const found = /^(?:(\d{1,2}) ?h(?:ours?)? ?)?(?:(\d{1,4}) ?(m|min|minutes?|s|sec|seconds?)?)?$/i.exec(String(text).trim());
        const seconds = found ? (found[1] ?? 0) * 3600 + (found[2] ?? 0) * (/^s/i.test(found[3] ?? "") ? 1 : 60) : 0;
        return seconds <= 86400 ? seconds : 0;
    }
    // Starts the plain timer with a text like that. False when it is no time.
    function count(text) {
        const seconds = read(text);
        if (!seconds) return false;
        if (!plain) waiting = { left, resting, begun };
        begun = true;
        plain = left = seconds;
        end = Date.now() + seconds * 1000;
        return running = true;
    }
    function back() {
        running = false;
        plain = 0;
        resting = waiting?.resting ?? false;
        begun = waiting?.begun ?? false;
        left = begun ? waiting.left : total;
        waiting = null;
    }
    function over() {
        const said = plain ? ["The timer is over", words(plain)] : resting ? ["The break is over", "Start the next one when you like."] : [words(work) + " done", (task ? task.what + ". " : "") + `Take ${words(rest)}.`];
        if (plain) back();
        else {
            if (!resting) file.setText(Qt.formatDate(new Date(), "yyyy-MM-dd") + " " + (today + 1) + "\n");
            running = false;
            begun = resting = !resting;
            left = total;
        }
        Quickshell.execDetached(["notify-send", "-a", "focus", "-h", "boolean:suppress-sound:true", ...said]);
        Sounds.play("timer");
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: { root.left = Math.max(0, Math.round((root.end - Date.now()) / 1000)); if (!root.left) root.over() }
    }
    SystemClock { id: clock; precision: SystemClock.Hours }
    FileView { id: file; path: Mode.dir + "/focus"; blockLoading: true; printErrors: false }
}
