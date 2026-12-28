import QtQuick
import Quickshell
import qs.services

// A month, from the first day of the week the owner has chosen. The wheel turns the pages. Days with something to do are red.
Item {
    id: root
    required property var t
    required property var c
    property int turn: 0                 // months from now
    property int row: 40
    property int hovered: -1
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: Qt.locale("en").toString(first, "MMMM yyyy")
    readonly property string plan: {     // of the day under the mouse
        if (hovered < 0) return "";
        const day = date(hovered), due = tasks(day);
        return Settings.date(day, "ddd d MMM").toLowerCase() + ": " + (due.length ? due.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") : "free");
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - Settings.column(first) + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }
    height: 7 * row

    SystemClock { id: clock; precision: SystemClock.Hours }
    Repeater {
        model: Settings.weekdays
        Mono { required property string modelData; required property int index; t: root.t; x: index * root.width / 7; width: root.width / 7; height: root.row; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.c.muted }
    }
    Repeater {
        model: 42
        Rectangle {
            id: cell
            required property int index
            readonly property date day: root.date(index)
            readonly property bool today: day.toDateString() === clock.date.toDateString()
            readonly property bool inside: day.getMonth() === root.first.getMonth()
            x: Math.round(index % 7 * root.width / 7); y: root.row * (1 + Math.floor(index / 7))
            width: Math.round(root.width / 7); height: root.row
            color: today ? root.c.lit : root.hovered === index ? root.c.ghost : "transparent"
            Mono { t: root.t; width: parent.width; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: cell.day.getDate(); color: cell.today ? root.c.litFg : root.tasks(cell.day).length ? root.c.hot : root.c.fg; opacity: cell.inside || cell.today ? 1 : 0.4 }
            HoverHandler { onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.AllDevices
        property real spun: 0            // a touchpad sends many small ones
        onWheel: event => { spun += event.angleDelta.y; if (Math.abs(spun) >= 120) { root.turn -= Math.sign(spun); spun = 0 } }
    }
}
