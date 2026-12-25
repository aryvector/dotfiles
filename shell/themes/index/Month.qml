import QtQuick
import Quickshell
import qs.services

// A month with the numbers of its weeks. The wheel turns the pages. A day with something in the to-do file has a line under it.
Item {
    id: root
    required property var s
    property int turn: 0                 // months from now
    property real row: 32
    property int size: 15
    property int hovered: -1
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: Settings.date(first, "MMMM yyyy").toLowerCase()
    readonly property int soon: { const from = new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate()); return Todo.tasks.filter(task => task.when && task.when >= from && task.when - from < 7 * 86400000).length }
    readonly property string plan: {     // of the day under the mouse
        if (hovered < 0) return "";
        const day = date(hovered), due = tasks(day);
        return Settings.date(day, "ddd d").toLowerCase() + ": " + (due.length ? due.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") : "nothing planned");
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - Settings.column(first) + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }
    // ISO: the week that its Thursday is in.
    function week(i) { const th = date(7 * i + (4 - Settings.firstDay)); return 1 + Math.floor(Math.round((th - new Date(th.getFullYear(), 0, 1)) / 86400000) / 7) }
    readonly property real cell: (width - 44) / 7
    height: 7 * row

    SystemClock { id: clock; precision: SystemClock.Hours }
    Repeater {
        model: Settings.weekdays
        Mono { required property string modelData; required property int index; x: 44 + index * root.cell; width: root.cell; height: root.row; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: modelData }
    }
    Repeater {
        model: 6
        Mono { required property int index; y: (index + 1) * root.row; height: root.row; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: root.week(index) }
    }
    Repeater {
        model: 42
        Item {
            id: day
            required property int index
            readonly property date date: root.date(index)
            readonly property bool today: date.toDateString() === clock.date.toDateString()
            readonly property bool inside: date.getMonth() === root.first.getMonth()
            x: 44 + index % 7 * root.cell; y: (1 + Math.floor(index / 7)) * root.row
            width: root.cell; height: root.row
            Rectangle { visible: day.today || root.hovered === day.index; anchors { fill: parent; topMargin: 1; bottomMargin: 1 } color: day.today ? "transparent" : root.s.ghost; border { width: day.today ? 1 : 0; color: root.s.acc } }
            Mono { anchors.centerIn: parent; s: root.s; color: day.today ? root.s.accText : day.inside ? root.s.fg : root.s.muted; font { pixelSize: root.size; strikeout: !day.inside } text: day.date.getDate() }
            Rectangle { visible: root.tasks(day.date).length > 0; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: parent.width - 12; height: 2; color: day.today ? root.s.acc : root.s.fg }
            HoverHandler { onHoveredChanged: if (hovered) root.hovered = day.index; else if (root.hovered === day.index) root.hovered = -1 }
        }
    }
    WheelHandler {
        property int turned: 0      // a touchpad sends many small steps
        acceptedDevices: PointerDevice.AllDevices
        onWheel: event => {
            turned += event.angleDelta.y;
            if (Math.abs(turned) < 120) return;
            root.turn += turned > 0 ? -1 : 1;
            turned = 0;
        }
    }
}
