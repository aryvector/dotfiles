import QtQuick
import qs.services
import "Words.js" as Words

// The list on paper, under a strip of tape: on the desktop, to read. Todos.qml is the one to write on.
Item {
    id: note
    required property var t
    required property var c
    required property date now
    readonly property var open: [Todo.next, ...Todo.rest].filter(task => task)
    // What was done last stands on top, struck out, while there is room for it.
    readonly property var done: Todo.done.slice(0, Math.max(0, Math.min(2, 5 - open.length))).reverse()
    readonly property var lines: [...done.map(what => ({ what, done: true })), ...open].slice(0, 5)
    width: 410; height: 340
    rotation: -2
    Rectangle { x: 9; y: 9; width: parent.width; height: parent.height; radius: 6; color: note.c.shade; antialiasing: true }
    Rectangle { anchors.fill: parent; radius: 6; color: note.c.paper; border { width: 3; color: note.c.ink } antialiasing: true }
    component Written: Mono { t: note.t; y: 38; color: note.c.ink; font { pixelSize: 14; bold: true; letterSpacing: 1.1 } }
    Written { x: 29; text: "// to-do" }
    Written { anchors { right: parent.right; rightMargin: 29 } text: note.lines.length ? Todo.done.length ? `${Todo.done.length} of ${Todo.done.length + note.open.length}` : note.open.length + " open" : "" }
    Repeater {
        model: note.lines
        Item {
            id: task
            required property var modelData
            required property int index
            readonly property string due: Words.due(modelData, note.now, Settings.date)
            x: 29; y: 68 + 46 * index
            width: 352; height: 46
            Rectangle { y: 12; width: 22; height: 22; radius: 6; color: task.modelData.done ? note.c.acc : "transparent"; border { width: 3; color: note.c.ink } }
            Serif { t: note.t; x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (chip.visible ? chip.width + 10 : 0); text: task.modelData.what; color: task.modelData.done ? "#665f4a" : note.c.ink; font.strikeout: !!task.modelData.done }
            Rectangle {
                id: chip
                visible: task.due
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: day.implicitWidth + 20; height: 26
                radius: 10
                color: ["today", "late"].includes(task.due) ? note.t.dark.pink : note.t.dark.cream
                border { width: 2; color: note.c.ink }
                Mono { id: day; t: note.t; anchors.centerIn: parent; text: task.due; color: note.c.ink; font { pixelSize: 15; bold: true } }
            }
            Dashes { visible: task.index < note.lines.length - 1; y: 44; width: parent.width; color: "#c9c1a8" }
        }
    }
    Serif { t: note.t; visible: !note.lines.length; x: 29; y: 116; text: "nothing left to do."; color: note.c.ink; font.pixelSize: 26 }
    Mono { t: note.t; visible: !note.lines.length; x: 29; y: 158; width: 358; wrapMode: Text.Wrap; maximumLineCount: 3; text: "write the next one on the paper\nof the dashboard: click the clock."; color: "#5c594f"; font.pixelSize: 15 }
    Tape { x: 133; y: -15; width: 150; rotation: 3; color: note.c.acc; stripe: "#a8d900" }
}
