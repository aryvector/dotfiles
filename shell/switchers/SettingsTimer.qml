import QtQuick
import qs.services

// The rows of "timer" in the settings. Work goes in steps of five minutes.
QtObject {
    readonly property int work: Pomodoro.work / 60
    readonly property int rest: Pomodoro.rest / 60
    readonly property var rows: [
        { id: "work", name: "work", note: "then a notification calls the break", kind: "step", value: work + " min", by: n => Pomodoro.setLengths(Math.max(5, 5 * (n > 0 ? Math.floor(work / 5) + 1 : Math.ceil(work / 5) - 1)), rest) },
        { id: "rest", name: "break", note: "", kind: "step", value: rest + " min", by: n => Pomodoro.setLengths(work, Math.max(1, rest + n)) }
    ]
}
