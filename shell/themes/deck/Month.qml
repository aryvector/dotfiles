import QtQuick
import Quickshell
import qs.services

// A month, from Monday to Sunday. The wheel turns the pages, a line under a day is something to do on it.
Column {
    id: root
    required property var k
    property int turn: 0                 // months from now
    property int hovered: -1
    property int small: 14               // the size of the names of the days
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: first.toLocaleDateString(Qt.locale("en_US"), "MMMM yyyy").toLowerCase()
    readonly property int week: {        // of this day, or of the first of another month
        const day = turn ? first : clock.date, monday = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 3 - (day.getDay() + 6) % 7);
        return 1 + Math.round((monday - new Date(monday.getFullYear(), 0, 4)) / 604800000);
    }
    readonly property string plan: {     // of the day under the mouse
        if (hovered < 0) return "";
        const due = tasks(date(hovered));
        return due.length ? due.map(task => (task.time ? task.time + " " : "") + task.what).join(", ") : "nothing planned";
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7 + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }

    SystemClock { id: clock; precision: SystemClock.Hours }
    Row {
        Repeater {
            model: ["mo", "tu", "we", "th", "fr", "sa", "su"]
            Mono { required property string modelData; k: root.k; width: root.width / 7; height: 36; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.k.c.muted; font.pixelSize: root.small }
        }
    }
    Grid {
        columns: 7
        Repeater {
            model: 7 * Math.ceil(((root.first.getDay() + 6) % 7 + new Date(root.first.getFullYear(), root.first.getMonth() + 1, 0).getDate()) / 7)
            Rectangle {
                id: cell
                required property int index
                readonly property date day: root.date(index)
                readonly property bool today: day.toDateString() === clock.date.toDateString()
                width: root.width / 7; height: 36
                color: today ? root.k.c.acc : over.hovered ? root.k.c.track : "transparent"
                Rectangle { visible: root.tasks(cell.day).length > 0; anchors.bottom: parent.bottom; width: parent.width; height: 3; color: cell.today ? root.k.c.fg : root.k.c.acc }
                Mono {
                    k: root.k
                    anchors.centerIn: parent
                    text: cell.day.getDate()
                    color: cell.today ? root.k.c.onAcc : cell.day.getMonth() === root.first.getMonth() ? root.k.c.fg : root.k.c.muted
                    font.bold: cell.today
                }
                HoverHandler { id: over; onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
            }
        }
        WheelHandler { onWheel: event => root.turn += event.angleDelta.y > 0 ? -1 : 1 }
    }
}
