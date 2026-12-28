import QtQuick
import Quickshell
import qs.services

// What is to do: the next four. A click on one ticks it.
Win {
    id: root
    title: "Today"
    signal opened
    readonly property int most: 4
    readonly property var rows: Todo.all.length > most ? Todo.all.slice(0, most - 1) : Todo.all
    width: 476; height: 76 + 42 * Math.max(1, Math.min(most, Todo.all.length))
    function when(task) {
        if (task.done) return "done";
        if (!task.when) return "";
        const days = Math.round((new Date(task.when).setHours(0, 0, 0, 0) - new Date(clock.date).setHours(0, 0, 0, 0)) / 86400000);
        return days === 0 ? task.time ? Settings.time(task.when) : "today" : days < 0 ? "late" : Settings.date(task.when, days < 7 ? "ddd" : "d MMM").toLowerCase();
    }
    Field {
        c: root.c
        x: 6; y: 6
        width: root.width - 32; height: root.height - 68
        Repeater {
            model: root.rows
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool near: Todo.late(modelData) || !modelData.done && modelData.when?.toDateString() === clock.date.toDateString()
                y: 42 * index; width: parent?.width ?? 0; height: 42
                Rectangle { visible: over.containsMouse; anchors.fill: parent; color: root.c.ghost }
                Check { c: root.c; x: 10; anchors.verticalCenter: parent.verticalCenter; on: row.modelData.done }
                Mono {
                    t: root.t
                    x: 46; anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - x - at.width - 26)
                    text: row.modelData.what
                    color: row.modelData.done ? root.c.muted : root.c.fg
                    Rectangle { visible: row.modelData.done; y: 14; width: parent.width; height: 2; color: root.c.muted }
                }
                Mono { id: at; t: root.t; bold: row.near; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: root.when(row.modelData); color: row.near ? root.c.hot : root.c.muted }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: row.modelData.done ? Todo.untick(row.modelData) : Todo.tick(row.modelData) }
            }
        }
        MouseArea {
            visible: root.rows.length < Todo.all.length || !Todo.all.length
            y: 42 * root.rows.length; width: parent.width; height: 42
            hoverEnabled: true
            onClicked: root.opened()
            Mono { t: root.t; x: Todo.all.length ? 46 : 10; anchors.verticalCenter: parent.verticalCenter; text: Todo.all.length ? `${Todo.all.length - root.rows.length} more` : "nothing to do"; color: parent.containsMouse ? root.c.acc : root.c.muted }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
