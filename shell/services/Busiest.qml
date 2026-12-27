pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// The programs that work hardest, and the way to stop one. Read only while the dashboard is open.
// A stop has two steps: its windows are asked to close, so that it can offer to save; what still runs after that is
// ended only after a second yes.
Singleton {
    id: root
    property var found: []         // as busiest.py says it
    // The five to show: { key, name, emblem, icon, cpu, memory, windows, pids }
    readonly property var list: {
        const all = [];
        for (const one of found) {
            const pids = one.pids.map(p => Number(p.split(":")[0]));
            const windows = Windows.all.filter(w => pids.includes(w.lastIpcObject.pid));
            const app = windows.length ? Apps.of(windows[0]) : Apps.named(one.name, "", "");
            const same = all.find(other => other.name === app.name);
            if (same) { same.cpu += one.cpu; same.memory += one.memory; same.pids.push(...one.pids); same.windows.push(...windows); }
            else all.push({ key: app.name, name: Notifs.clean(app.name, 24).toLowerCase(), emblem: app.emblem, icon: app.icon ?? "", cpu: one.cpu, memory: one.memory, windows, pids: [...one.pids] });
        }
        // Small helpers that do nothing are nobody's business.
        return all.filter(one => one.windows.length || one.cpu >= 1 || one.memory >= 0.1).sort((a, b) => b.cpu - a.cpu || b.memory - a.memory).slice(0, 5);
    }

    // ---- the question. `asked` is the program it is about, null without one; `hard` when it did not go the first time.
    property var asked: null
    property bool hard: false
    property var stubborn: []      // keys of those that were asked to close and still run
    function ask(one) { if (one) { asked = one; hard = stubborn.includes(one.key) } }
    function no() { asked = null }
    function yes() {
        const one = asked;
        asked = null;
        if (!one) return;
        if (hard) return end("kill", one.pids);
        // One after the other, as services/Windows.qml wants it.
        if (one.windows.length) { closing = one.windows.map(w => w.address); next.start() }
        else end("stop", one.pids);
        waits = [...waits, { key: one.key, until: Date.now() + 5000 }];
    }
    function end(how, pids) { Quickshell.execDetached(["python3", Quickshell.shellPath("services/busiest.py"), how, ...pids]) }
    function show(one) { if (one?.windows.length) { Busy.sheet = ""; Windows.go(one.windows[0]) } }

    property var closing: []
    Timer {
        id: next
        interval: 200; repeat: true; triggeredOnStart: true
        onTriggered: {
            const w = Windows.all.find(w => w.address === root.closing[0]);
            root.closing = root.closing.slice(1);
            Windows.close(w);
            if (!root.closing.length) stop();
        }
    }
    property var waits: []
    onFoundChanged: {
        const there = list.map(one => one.key), over = waits.filter(w => Date.now() > w.until);
        stubborn = [...new Set([...stubborn, ...over.map(w => w.key)])].filter(key => there.includes(key));
        waits = waits.filter(w => !over.includes(w));
        if (asked) asked = list.find(one => one.key === asked.key) ?? null;      // it went by itself
    }

    readonly property bool wanted: Busy.sheet === "dashboard"
    onWantedChanged: if (!wanted) { asked = null; stubborn = []; waits = []; found = [] }
    Process {
        running: root.wanted
        command: ["python3", Quickshell.shellPath("services/busiest.py")]
        stdout: SplitParser { onRead: line => { if (root.wanted) root.found = JSON.parse(line) } }
    }
}
