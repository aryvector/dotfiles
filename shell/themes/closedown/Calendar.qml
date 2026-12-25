import QtQuick
import Quickshell
import qs.services

// A month in blocks, a week in a row: what is over is grey, today is lit. The wheel turns the pages. Days with
// something in the to-do file have a tick.
Column {
    id: root
    required property var t
    property int turn: 0                 // months from now
    property real row: 30
    property int size: 16
    property int hovered: -1
    readonly property var c: t.dark
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: Settings.date(first, "MMMM yyyy").toLowerCase()
    readonly property string plan: {     // of the day under the mouse
        if (hovered < 0) return "";
        const day = date(hovered), due = tasks(day);
        return Settings.date(day, "ddd d").toLowerCase() + ": " + (due.length ? due.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") : "nothing planned");
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - Settings.column(first) + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }

    SystemClock { id: clock; precision: SystemClock.Hours }

    Row {
        Repeater {
            model: Settings.weekdays
            Mono { required property string modelData; t: root.t; width: root.width / 7; height: 0.85 * root.row; horizontalAlignment: Text.AlignHCenter; text: modelData; color: root.c.muted; font.pixelSize: root.size }
        }
    }
    Grid {
        columns: 7
        Repeater {
            model: 42
            Rectangle {
                id: cell
                required property int index
                readonly property date day: root.date(index)
                readonly property bool today: day.toDateString() === clock.date.toDateString()
                readonly property bool inside: day.getMonth() === root.first.getMonth()
                readonly property bool past: day < clock.date
                readonly property bool odd: (index + Math.floor(index / 7)) % 2 === 0
                width: root.width / 7; height: root.row
                color: !inside ? "transparent" : today ? root.c.acc : past ? odd ? root.c.pastOdd : root.c.past : odd ? root.c.castOdd : root.c.cast
                border { width: root.hovered === index ? 3 : 0; color: root.c.fg }
                Rectangle { visible: root.tasks(cell.day).length > 0; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - height; width: 0.4 * parent.width; height: 4; color: cell.today ? "#0a0a08" : cell.past ? root.c.onPast : root.c.accText }
                Mono {
                    t: root.t
                    anchors.centerIn: parent
                    text: cell.day.getDate()
                    color: cell.today ? "#0a0a08" : !cell.inside ? root.c.muted : cell.past ? root.c.onPast : root.c.fg
                    font { pixelSize: root.size; bold: cell.inside }
                }
                HoverHandler { onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
            }
        }
        WheelHandler { acceptedDevices: PointerDevice.AllDevices; onWheel: event => root.turn += event.angleDelta.y > 0 ? -1 : 1 }
    }
}
