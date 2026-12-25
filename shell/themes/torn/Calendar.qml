import QtQuick
import Quickshell
import qs.services

// A month, a week in a row: what is over is dim, today is a plate of light. The wheel turns the pages. Days with
// something in the to-do file have a line under them.
Column {
    id: root
    required property var t
    property int turn: 0                 // months from now
    property real row: 32
    property int size: 22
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
            Dot { required property string modelData; t: root.t; width: root.width / 7; height: root.row; horizontalAlignment: Text.AlignHCenter; text: modelData; color: root.c.muted; cast: root.c.cast; font.pixelSize: root.size }
        }
    }
    Grid {
        columns: 7
        Repeater {
            model: 42
            Item {
                id: cell
                required property int index
                readonly property date day: root.date(index)
                readonly property bool today: day.toDateString() === clock.date.toDateString()
                readonly property bool inside: day.getMonth() === root.first.getMonth()
                readonly property bool bright: inside && !(day < clock.date)
                readonly property color ink: today ? root.c.onPlate : bright ? root.c.fg : root.c.muted
                width: root.width / 7; height: root.row
                Rectangle { visible: cell.today; x: 5; y: 4; width: parent.width - 4; height: parent.height - 2; color: root.c.hot }
                Rectangle { visible: cell.today; width: parent.width - 4; height: parent.height - 2; color: root.c.plate }
                Rectangle { visible: root.hovered === cell.index && !cell.today; width: parent.width - 4; height: parent.height - 2; color: "transparent"; border { width: 2; color: root.c.fg } }
                Dot { t: root.t; width: parent.width - 4; height: parent.height - 2; horizontalAlignment: Text.AlignHCenter; text: cell.day.getDate(); opacity: cell.inside || cell.today ? 1 : 0.65; color: cell.ink; cast: cell.today ? 0 : root.c.cast; font.pixelSize: root.size }
                Rectangle { visible: root.tasks(cell.day).length > 0; x: 0.25 * parent.width - 2; y: parent.height - 6; width: 0.5 * parent.width; height: 3; color: cell.ink }
                HoverHandler { onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
            }
        }
        WheelHandler { acceptedDevices: PointerDevice.AllDevices; onWheel: event => root.turn += event.angleDelta.y > 0 ? -1 : 1 }
    }
}
