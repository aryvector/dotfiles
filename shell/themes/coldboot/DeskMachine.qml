import QtQuick
import qs.services

// How busy the machine is, on the desktop.
Win {
    id: root
    title: "Machine"
    readonly property var rows: [["cpu", Stats.cpu / 100], ["gpu", Stats.gpu / 100], ["memory", Stats.memory / Math.max(1, Stats.memoryAll)], ["disk", Stats.disk / Math.max(1, Stats.diskAll)]].filter(row => !isNaN(row[1]))
    width: 476; height: 76 + 42 * rows.length
    Field {
        c: root.c
        x: 6; y: 6
        width: root.width - 32; height: 42 * root.rows.length + 8
        Repeater {
            model: root.rows.length
            Item {
                id: row
                required property int index
                readonly property var one: root.rows[index] ?? ["", 0]
                y: 42 * index; width: parent?.width ?? 0; height: 42
                Mono { t: root.t; x: 10; anchors.verticalCenter: parent.verticalCenter; text: row.one[0]; color: root.c.fg }
                Level { c: root.c; x: 130; y: 10; width: 236; value: row.one[1] }
                Mono { t: root.t; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: Math.round(100 * row.one[1]); color: root.c.fg }
            }
        }
    }
}
