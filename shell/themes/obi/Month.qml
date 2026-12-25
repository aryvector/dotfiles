import QtQuick
import Quickshell
import qs.services

// A month. The wheel turns the pages; a day under the mouse says what is due on it.
Grid {
    id: root
    required property var t
    required property var c
    property real row: 30
    property int size: 18
    property int turn: 0                 // months from now
    property int hovered: -1
    readonly property string today: clock.date.toDateString()
    readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property int lead: Settings.column(first)
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property int weeks: Math.ceil((lead + days) / 7)
    readonly property string name: Settings.date(first, "MMMM yyyy").toLowerCase()
    readonly property string plan: {
        if (hovered < 0) return "";
        const day = date(hovered), due = tasks(day);
        return due.length ? due.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") : Settings.date(day, "ddd d MMM").toLowerCase() + ": nothing planned";
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - lead + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }
    width: 544
    columns: 7
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Repeater {
        model: Settings.weekdays
        Mono { required property string modelData; t: root.t; width: root.width / 7; height: 28; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.c.muted; font.pixelSize: 16 }
    }
    Repeater {
        model: 42
        Item {
            id: cell
            required property int index
            readonly property date day: root.date(index)
            readonly property bool inside: index >= root.lead && index < root.lead + root.days
            readonly property bool today: inside && day.toDateString() === root.today
            visible: index < 7 * root.weeks
            width: root.width / 7; height: root.row
            Rectangle { visible: cell.today || cell.inside && root.hovered === cell.index; anchors { fill: parent; margins: 2 } color: "transparent"; border { width: 1; color: cell.today ? root.c.acc : root.c.line } }
            Rectangle { visible: cell.inside && root.tasks(cell.day).length > 0; anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.c.muted }
            Mono { t: root.t; visible: cell.inside; anchors.centerIn: parent; text: cell.day.getDate(); color: cell.today ? root.c.acc : root.c.fg; font { pixelSize: root.size; bold: cell.today } }
            HoverHandler { enabled: cell.inside; onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
        }
    }
    WheelHandler { acceptedDevices: PointerDevice.AllDevices; onWheel: event => root.turn += event.angleDelta.y > 0 ? -1 : 1 }
}
