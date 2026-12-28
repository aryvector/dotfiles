import QtQuick
import Quickshell
import qs.services

// What is to do, on the picture: the next four. A click on one ticks it, a click on the heading opens the plan.
Column {
    id: root
    required property var t
    required property var c
    required property color ink
    required property color due
    readonly property int most: 4
    readonly property var rows: Todo.all.length > most ? Todo.all.slice(0, most - 1) : Todo.all
    signal opened
    width: 600
    function when(task) {
        if (task.done) return "done";
        if (!task.when) return "";
        const days = Math.round((new Date(task.when).setHours(0, 0, 0, 0) - new Date(clock.date).setHours(0, 0, 0, 0)) / 86400000);
        return days === 0 ? task.time ? Settings.time(task.when) : "today" : days < 0 ? "late" : days === 1 ? "tomorrow" : Settings.date(task.when, days < 7 ? "dddd" : "d MMM").toLowerCase();
    }
    Say { t: root.t; size: 24; height: 40; text: "to do"; color: root.ink; font.letterSpacing: 1; MouseArea { anchors { fill: parent; margins: -6 } onClicked: root.opened() } }
    Repeater {
        model: root.rows
        Item {
            id: row
            required property var modelData
            readonly property bool near: Todo.late(modelData) || !modelData.done && modelData.when?.toDateString() === clock.date.toDateString()
            width: root.width; height: 52
            Rectangle { y: 13; width: 26; height: 26; radius: 13; color: row.modelData.done || over.containsMouse ? root.ink : "transparent"; border { width: 4; color: root.ink } }
            Say {
                t: root.t; size: 32
                x: 40; anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - x - at.width - 20)
                text: row.modelData.what; color: root.ink
                font.strikeout: row.modelData.done
            }
            Big { id: at; t: root.t; size: 27; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.when(row.modelData); color: row.near ? root.due : root.ink }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: row.modelData.done ? Todo.untick(row.modelData) : Todo.tick(row.modelData) }
        }
    }
    Say {
        visible: root.rows.length < Todo.all.length || !Todo.all.length
        t: root.t; size: 32
        height: 52; verticalAlignment: Text.AlignVCenter
        leftPadding: Todo.all.length ? 40 : 0
        text: Todo.all.length ? `${Todo.all.length - root.rows.length} more` : "nothing"
        color: root.ink
        font.underline: more.containsMouse
        MouseArea { id: more; anchors.fill: parent; hoverEnabled: true; onClicked: root.opened() }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
