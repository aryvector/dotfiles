import QtQuick
import Quickshell
import qs.services

// A month, from Monday to Sunday. The wheel turns the pages. Days with something in the to-do file are underlined.
Column {
    id: root
    required property var t
    property int turn: 0                 // months from now
    property real row: 34
    property int hovered: -1
    readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + turn, 1)
    readonly property string name: Qt.locale("en").toString(first, "MMMM yyyy").toLowerCase()
    readonly property string plan: {     // of the day under the mouse
        if (hovered < 0) return "";
        const day = date(hovered), due = tasks(day);
        return Qt.locale("en").toString(day, "ddd d").toLowerCase() + ": " + (due.length ? due.map(task => (task.time ? task.time + " " : "") + task.what).join(", ") : "nothing planned");
    }
    function date(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7 + i) }
    function tasks(day) { return Todo.tasks.filter(task => task.when && task.when.toDateString() === day.toDateString()) }

    SystemClock { id: clock; precision: SystemClock.Hours }

    Row {
        Repeater {
            model: ["mo", "tu", "we", "th", "fr", "sa", "su"]
            Mono { required property string modelData; t: root.t; width: root.width / 7; height: root.row; align: Text.AlignHCenter; text: modelData; color: root.t.dark.muted }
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
                width: root.width / 7
                height: root.row
                Slant {
                    visible: cell.today || root.hovered === cell.index
                    anchors { fill: parent; bottomMargin: 2 }
                    Rectangle { anchors.fill: parent; antialiasing: true; color: cell.today ? root.t.dark.acc : root.t.dark.line }
                }
                Rectangle {
                    visible: root.tasks(cell.day).length > 0
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    width: parent.width - 12; height: 3
                    color: cell.today ? root.t.dark.fg : root.t.dark.acc
                }
                Mono {
                    t: root.t
                    anchors.centerIn: parent
                    text: cell.day.getDate()
                    color: cell.today ? root.t.dark.bg : cell.inside ? root.t.dark.fg : "#7d7d7d"
                    font { pixelSize: 16; bold: cell.today }
                }
                HoverHandler { onHoveredChanged: if (hovered) root.hovered = cell.index; else if (root.hovered === cell.index) root.hovered = -1 }
            }
        }
        WheelHandler { onWheel: event => root.turn += event.angleDelta.y > 0 ? -1 : 1 }
    }
}
