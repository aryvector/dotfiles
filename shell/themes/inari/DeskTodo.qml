import QtQuick
import Quickshell
import qs.services

// What is to do, on the picture: the next one large, over a cut, and three more. A click on one ticks it, "more" opens the plan.
Column {
    id: root
    required property var t
    required property var c
    required property color ink          // of the first
    required property color rest         // of the others
    required property color due
    property color shade: "#c0000000"
    readonly property int most: 4
    readonly property var rows: Todo.all.length > most ? Todo.all.slice(0, most - 1) : Todo.all
    signal opened
    width: 640
    function when(task) {
        if (task.done) return "done";
        if (!task.when) return "";
        const days = Math.round((new Date(task.when).setHours(0, 0, 0, 0) - new Date(clock.date).setHours(0, 0, 0, 0)) / 86400000);
        return days === 0 ? task.time ? Settings.time(task.when) : "today" : days < 0 ? "late" : days === 1 ? "tomorrow" : Settings.date(task.when, days < 7 ? "dddd" : "d MMM").toLowerCase();
    }
    Repeater {
        model: root.rows
        Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool first: index === 0 && !modelData.done
            readonly property bool near: Todo.late(modelData) || !modelData.done && modelData.when?.toDateString() === clock.date.toDateString()
            width: root.width; height: first ? 88 : 46
            Slash { visible: row.first; x1: 0; y1: 72; x2: root.width; y2: 66; thick: 7 }
            Big { visible: row.first; t: root.t; size: 58; width: parent.width - at.width - 24; text: row.modelData.what; color: over.containsMouse ? root.due : root.ink; style: Text.Outline; styleColor: root.shade }
            Say { id: name; visible: !row.first; t: root.t; size: 30; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - at.width - 20); text: row.modelData.what; color: over.containsMouse ? root.due : root.rest; style: Text.Outline; styleColor: root.shade }
            Slash { visible: row.modelData.done; x1: -4; x2: name.width + 6; y1: 27; y2: 21; thick: 4; glow: false }
            Say { id: at; t: root.t; size: row.first ? 32 : 26; anchors.right: parent.right; y: row.first ? 16 : 7; text: root.when(row.modelData); color: row.near ? root.due : root.rest; style: Text.Outline; styleColor: root.shade }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: row.modelData.done ? Todo.untick(row.modelData) : Todo.tick(row.modelData) }
        }
    }
    Say {
        visible: root.rows.length < Todo.all.length || !Todo.all.length
        t: root.t; size: 30
        height: 46; verticalAlignment: Text.AlignVCenter
        text: Todo.all.length ? `${Todo.all.length - root.rows.length} more` : "nothing to do"
        color: more.containsMouse ? root.due : root.rest
        style: Text.Outline; styleColor: root.shade
        MouseArea { id: more; anchors.fill: parent; hoverEnabled: true; onClicked: root.opened() }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
