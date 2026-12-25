import QtQuick
import Quickshell
import qs.services

// A month, from the first day of the week the owner has chosen. The wheel turns the pages. Days with something in the to-do file are underlined.
Column {
    id: root
    required property var t
    required property var c
    property int turn: 0                 // months from now
    property real row: 30
    property int hovered: -1
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: Qt.locale("en").toString(first, "MMMM yyyy").toLowerCase()
    readonly property string plan: {     // of the day under the mouse
        if (hovered < 0) return "";
        const day = date(hovered), due = tasks(day);
        return Settings.date(day, "ddd d MMM").toLowerCase() + ": " + (due.length ? due.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") : "nothing planned");
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - Settings.column(first) + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }

    SystemClock { id: clock; precision: SystemClock.Hours }

    Row {
        Repeater {
            model: Settings.weekdays
            Mono { required property string modelData; t: root.t; width: root.width / 7; height: root.row; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.c.muted; font.pixelSize: 14 }
        }
    }
    Grid {
        columns: 7
        Repeater {
            model: 7 * Math.ceil((Settings.column(root.first) + new Date(root.first.getFullYear(), root.first.getMonth() + 1, 0).getDate()) / 7)
            Item {
                id: cell
                required property int index
                readonly property date day: root.date(index)
                readonly property bool today: day.toDateString() === clock.date.toDateString()
                width: root.width / 7
                height: root.row
                Rectangle { visible: cell.today || root.hovered === cell.index; anchors { fill: parent; bottomMargin: 2 } color: cell.today ? root.c.acc : root.c.ghost }
                Rectangle { visible: root.tasks(cell.day).length > 0; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: parent.width - 12; height: 3; color: cell.today ? root.c.fg : root.c.acc }
                Mono { t: root.t; anchors.centerIn: parent; text: cell.day.getDate(); color: cell.today ? root.t.dark.onAcc : cell.day.getMonth() === root.first.getMonth() ? root.c.fg : root.c.muted; font { pixelSize: root.row > 40 ? 20 : 16; bold: cell.today } }
                HoverHandler { onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.AllDevices
            property real spun: 0            // a touchpad sends many small ones
            onWheel: event => { spun += event.angleDelta.y; if (Math.abs(spun) >= 120) { root.turn -= Math.sign(spun); spun = 0 } }
        }
    }
}
