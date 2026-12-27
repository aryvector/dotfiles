import QtQuick
import qs.services

// The days of a month, with jam under those that have a task.
Grid {
    id: root
    required property var t
    required property var c
    required property date today
    required property var dates          // the tasks with a day
    property int turn: 0                 // months from now
    property date hovered: new Date(NaN)
    property real row: weeks > 5 ? 30 : 36
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + turn, 1)
    readonly property int lead: Settings.column(first)
    readonly property int weeks: Math.max(5, Math.ceil((lead + new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()) / 7))
    function due(day) { return dates.filter(task => task.when.toDateString() === day.toDateString()) }
    // The wheel turns the pages where that is wanted.
    property bool turns: false
    WheelHandler { enabled: root.turns; acceptedDevices: PointerDevice.AllDevices; onWheel: event => root.turn += event.angleDelta.y > 0 ? -1 : 1 }
    columns: 7
    width: 268
    Repeater {
        model: Settings.weekdays
        Word { required property string modelData; t: root.t; width: root.width / 7; height: 34; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.c.muted; font.pixelSize: 17 }
    }
    Repeater {
        model: 42
        Item {
            id: cell
            required property int index
            readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), 1 - root.lead + index)
            readonly property bool inside: day.getMonth() === root.first.getMonth()
            readonly property bool today: day.toDateString() === root.today.toDateString()
            visible: index < 7 * root.weeks
            width: root.width / 7; height: root.row
            Rectangle { visible: cell.today; anchors.centerIn: parent; width: Math.min(44, parent.width + 4); height: Math.min(38, root.row + 2); radius: 15; color: root.c.acc; border { width: 3; color: root.c.line } }
            Rectangle { visible: !cell.today && root.due(cell.day).length > 0; anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter } width: Math.min(26, parent.width - 6); height: 5; radius: 2.5; color: root.c.acc }
            Big { t: root.t; anchors.centerIn: parent; text: cell.day.getDate(); color: cell.today ? root.c.onAcc : cell.inside ? root.c.fg : root.c.muted; font.pixelSize: Math.min(20, root.row * .56) }
            HoverHandler { onHoveredChanged: if (hovered) root.hovered = cell.day; else if (root.hovered.getTime() === cell.day.getTime()) root.hovered = new Date(NaN) }
        }
    }
}
