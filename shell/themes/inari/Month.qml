import QtQuick
import Quickshell
import qs.services

// A month, from the first day of the week the owner has chosen. The wheel turns the pages. Days with something to do are marked.
Item {
    id: root
    required property var t
    required property var c
    property int turn: 0                 // months from now
    property int row: 48
    property int size: 25
    property int hovered: -1
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: Qt.locale("en").toString(first, turn && first.getFullYear() !== clock.date.getFullYear() ? "MMMM yyyy" : "MMMM").toLowerCase()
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
        Say { required property string modelData; required property int index; t: root.t; size: root.size - 1; x: index * root.width / 7; width: root.width / 7; height: root.row; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.c.muted }
    }
    Repeater {
        model: 42
        Item {
            id: cell
            required property int index
            readonly property date day: root.date(index)
            readonly property bool today: day.toDateString() === clock.date.toDateString()
            readonly property bool inside: day.getMonth() === root.first.getMonth()
            readonly property bool due: root.tasks(day).length > 0
            x: Math.round(index % 7 * root.width / 7); y: root.row * (1 + Math.floor(index / 7))
            width: Math.round(root.width / 7); height: root.row
            Slab { visible: cell.today || root.hovered === cell.index; anchors.centerIn: parent; width: Math.min(parent.width - 4, height * 1.15); height: parent.height - 6; lean: 8; lit: cell.today; fill: cell.today ? root.c.lit : root.c.ghost }
            Big { visible: cell.today; t: root.t; size: root.size; anchors.centerIn: parent; text: cell.day.getDate(); color: root.c.litFg }
            Say { visible: !cell.today; t: root.t; size: root.size; anchors.centerIn: parent; text: cell.day.getDate(); color: cell.due ? root.c.hot : cell.inside ? root.c.fg : root.c.muted }
            Slash { visible: cell.due; x1: parent.width / 2 - 13; y1: parent.height - 5; x2: x1 + 26; y2: y1 - 2; thick: 4; glow: false; ink: cell.today ? root.c.litFg : root.c.acc }
            HoverHandler { onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.AllDevices
        property real spun: 0            // a touchpad sends many small ones
        onWheel: event => { spun += event.angleDelta.y; if (Math.abs(spun) >= 120) { root.turn -= Math.sign(spun); spun = 0 } }
    }
}
