pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// $XDG_DATA_HOME/aryshell/todo.txt: one task per line. "2026-12-24 10:00 call" has a date, the time is optional; "x " in front is done.
Singleton {
    id: root
    // What is done, the last ones first: a theme may show them struck out.
    readonly property var done: file.text().split("\n").filter(line => /^x /.test(line)).map(line => line.slice(2).replace(/^\d{4}-\d\d-\d\d\s+(\d\d:\d\d\s+)?/, "").trim()).reverse()
    readonly property var tasks: file.text().split("\n").map(line => line.trim()).filter(line => line && !/^(x |#)/.test(line)).map(line => {
        const [, day, time, what] = /^(?:(\d{4}-\d\d-\d\d)\s+)?(?:(\d\d:\d\d)\s+)?(.*)$/.exec(line);
        return day ? { what, time: time ?? "", when: new Date(day + "T" + (time ?? "23:59")) } : { what: line, when: null };
    })
    readonly property var next: tasks.filter(task => task.when >= clock.date).sort((a, b) => a.when - b.when)[0] ?? null
    // What has a date that is over stays in here until it is done.
    readonly property var rest: tasks.filter(task => task !== next)

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: Windows.bare.length > 0 || Busy.looking || Command.open }
    FileView {
        id: file
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/todo.txt"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
}
