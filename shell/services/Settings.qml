pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "when.js" as When

// What the owner has set in the settings window, and the window itself: is it open, and where. Choice keeps the choices.
// Every time and every date on the screen is written by `time` and `date` here.
Singleton {
    id: root

    // ---- time and date
    readonly property bool twelve: Choice.data.hours === "12"
    readonly property bool monthFirst: Choice.data.dates === "month"
    readonly property int firstDay: Choice.data.week === "sunday" ? 0 : 1       // as getDay() counts
    function time(date) { return When.time(date, twelve) }                      // "19:05" or "7:05 pm"
    function hour(date) { return When.hour(date, twelve) }                      // "19" or "7", for a clock in pieces
    function half(date) { return When.half(date, twelve) }                      // "" or "pm"
    function date(date, format) { return When.date(date, format, monthFirst) }  // "fri 25 dec" is "ddd d MMM" and stays Fri 25 Dec or becomes Fri Dec 25
    // For a calendar: the heads of its seven columns, and how many columns stand before that of a date.
    readonly property var weekdays: { const all = ["su", "mo", "tu", "we", "th", "fr", "sa"]; return [...all.slice(firstDay), ...all.slice(0, firstDay)] }
    function column(date) { return (date.getDay() - firstDay + 7) % 7 }

    // ---- programs. The terminal is ours to choose, for the others the desktop has one place that every program asks.
    readonly property string terminal: Choice.data.terminal || Quickshell.env("TERMINAL") || "kitty"
    property var programs: ({})     // kind: { now: id, all: [{ id, name, run }] }
    function setProgram(kind, id) {
        if (kind === "terminal") return Choice.set({ terminal: programs.terminal.all.find(p => p.id === id).run });
        if (lister.running) return said = "one moment, the last one is still running";
        programs = Object.assign({}, programs, { [kind]: Object.assign({}, programs[kind], { now: id }) });
        lister.exec(["python3", lister.file, kind, id]);
    }
    Process {
        id: lister
        readonly property string file: Quickshell.shellPath("services/programs.py")
        command: ["python3", file]
        stdout: StdioCollector { onStreamFinished: { try { root.programs = JSON.parse(text) } catch (e) { } } }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.said = text.trim().split("\n").pop().slice(0, 120) }
    }

    // ---- the window
    property bool open: false
    property string section: "general"
    readonly property var sections: ["general", "weather", "programs", "notifications", "timer", "theme", "shortcuts", "about"]
    // From anywhere: Settings.show(), or Settings.show("weather").
    function show(where) {
        if (sections.includes(where)) section = where;
        if (Busy.popout && !open) Busy.popout.visible = false;
        Busy.sheet = "";
        Command.done();
        open = true;
    }
    onOpenChanged: { said = ""; if (open) lister.exec(["python3", lister.file]) }

    // What another part of aryshell does goes through its command line, one after the other; its last line is the answer.
    property string said
    readonly property bool working: tool.running
    signal told
    function tell(words) {
        if (tool.running) return said = "one moment, the last one is still running";
        said = "";
        tool.exec([Quickshell.shellPath("../bin/aryshell"), ...words]);
    }
    Process {
        id: tool
        stdout: StdioCollector { id: good }
        stderr: StdioCollector { id: bad }
        onExited: code => Qt.callLater(() => {
            root.said = (code && bad.text.trim() || good.text.trim()).split("\n").pop().slice(0, 120);
            root.told();
        })
    }

    Connections {
        target: Mode.full ? Hyprland : null
        function onRawEvent(event) {
            if (event.name !== "custom" || !/^aryshell settings( |$)/.test(event.data)) return;
            if (root.open) root.open = false; else root.show(event.data.split(" ")[2]);
        }
    }
    IpcHandler {
        target: "settings"
        function open(section: string): bool { if (Mode.full) root.show(section); return root.open }
        // For tools/check-settings.py.
        function state(): string {
            return Quickshell.env("ARYSHELL_BENCH") !== "1" ? "" : JSON.stringify({ open: root.open, section: root.section, said: root.said, time: root.time(new Date(2026, 11, 25, 19, 5)), midnight: root.time(new Date(2026, 11, 25, 0, 5)),
                date: root.date(new Date(2026, 11, 25), "ddd d MMM"), long: root.date(new Date(2026, 11, 25), "dddd d MMMM yyyy"), weekdays: root.weekdays, column: root.column(new Date(2026, 11, 27)), terminal: root.terminal });
        }
    }
}
