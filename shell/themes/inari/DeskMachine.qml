import QtQuick
import qs.services

// How busy the machine is: four swords that stand in the wall. The blade glows from the tip as far as it is in use.
MouseArea {
    id: root
    required property var t
    required property var c
    readonly property var rows: [["chip", Stats.cpu / 100], ["card", Stats.gpu / 100], ["memory", Stats.memory / Math.max(1, Stats.memoryAll)], ["disk", Stats.disk / Math.max(1, Stats.diskAll)]].filter(row => !isNaN(row[1]))
    width: 124 * rows.length; height: 340
    Repeater {
        model: root.rows.length
        Item {
            id: one
            required property int index
            readonly property var row: root.rows[index] ?? ["", 0]
            readonly property int part: Math.max(0, Math.min(100, Math.round(100 * row[1])))
            x: 124 * index + 36; width: 124; height: parent.height
            Sword { x: 0; y: parent.height; rotation: [5, -4, 3, -6][one.index % 4]; part: one.part / 100 }
            Big { t: root.t; size: one.part > 99 ? 44 : 62; x: 24; y: one.height - (one.part > 99 ? 150 : 166); text: one.part; color: root.c.over; style: Text.Outline; styleColor: "#c0000000" }
            Sign { x: 28; y: one.height - 92; size: 30; name: one.row[0]; ink: "#fbf4ea" }
        }
    }
}
