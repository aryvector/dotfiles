import QtQuick
import Quickshell
import qs.services

// A month. The wheel turns the pages. A day with something in the to-do file has a line under it.
Item {
    id: root
    required property var s
    property int turn: 0                 // months from now
    property real row: 32
    property int size: 16
    property bool ahead: false           // what is over is pale and what comes is bold
    property int hovered: -1
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: Settings.date(first, "MMMM yyyy").toLowerCase()
    readonly property string plan: {     // of the day under the mouse
        if (hovered < 0) return "";
        const day = date(hovered), due = tasks(day);
        return Settings.date(day, "ddd d").toLowerCase() + ": " + (due.length ? due.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") : "nothing planned");
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - Settings.column(first) + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }
    // ISO: the week that its Thursday is in.
    function weekOf(th) { return 1 + Math.floor(Math.round((th - new Date(th.getFullYear(), 0, 1)) / 86400000) / 7) }
    readonly property real cell: width / 7
    readonly property int thisWeek: weekOf(new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate() + 3 - (clock.date.getDay() + 6) % 7))
    readonly property int weeks: Math.ceil((Settings.column(first) + new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()) / 7)
    height: (1 + Math.max(5, weeks)) * row

    SystemClock { id: clock; precision: SystemClock.Hours }
    Repeater {
        model: Settings.weekdays
        Mono { required property string modelData; required property int index; x: index * root.cell; width: root.cell; height: root.row; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.ahead ? root.s.hush : root.s.muted; font.pixelSize: root.size; text: modelData }
    }
    Repeater {
        model: 7 * root.weeks
        Item {
            id: day
            required property int index
            readonly property date date: root.date(index)
            readonly property bool today: date.toDateString() === clock.date.toDateString()
            readonly property bool gone: root.ahead && date < clock.date && !today
            readonly property bool inside: date.getMonth() === root.first.getMonth()
            visible: inside
            x: index % 7 * root.cell; y: (1 + Math.floor(index / 7)) * root.row
            width: root.cell; height: root.row
            Rectangle { visible: day.today || root.hovered === day.index; antialiasing: true; anchors { fill: parent; topMargin: 1; bottomMargin: 1 } color: day.today ? root.s.acc : root.s.ghost }
            Mono { anchors.centerIn: parent; s: root.s; color: day.today ? root.s.black : day.gone ? root.s.hush : root.s.fg; font { pixelSize: root.size; bold: day.today || root.ahead && !day.gone } text: day.date.getDate() }
            Rectangle { visible: root.tasks(day.date).length > 0; antialiasing: true; anchors { bottom: parent.bottom; bottomMargin: day.today && root.ahead ? 4 : 0; horizontalCenter: parent.horizontalCenter } width: parent.width - 12; height: 3; color: day.today ? root.s.black : root.s.fg }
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
