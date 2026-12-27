import QtQuick
import qs.services

// The machine as she sees it: load is focus, heat is a blush, and the disk is a diary.
Win {
    id: root
    signal opened
    title: "status"; sub: "the machine"
    buttons: [["max", () => root.opened()]]
    readonly property var rows: [
        ["focus", isNaN(Stats.cpu) ? 0 : Stats.cpu / 100, isNaN(Stats.cpu) ? "…" : `cpu ${Math.round(Stats.cpu)}%`],
        ["blush", isNaN(Stats.cpuHeat) ? 0 : Stats.cpuHeat / 100, isNaN(Stats.cpuHeat) ? "…" : Math.round(Stats.cpuHeat) + "°C"],
        ["memory", Stats.memory / Math.max(1, Stats.memoryAll), `${Math.round(Stats.memory)} / ${Math.floor(Stats.memoryAll)} GB`],
        ["diary", Stats.disk / Math.max(1, Stats.diskAll), Math.round(100 * Stats.disk / Math.max(1, Stats.diskAll)) + "% full"]
    ]
    Repeater {
        model: 4
        Item {
            required property int index
            readonly property var row: root.rows[index]
            y: 8 + 48 * index
            width: parent?.width ?? 0; height: 48
            Hand { size: 14; x: 18; anchors.verticalCenter: parent.verticalCenter; text: parent.row[0]; color: root.c.fg }
            Hearts { x: 164; anchors.verticalCenter: parent.verticalCenter; size: 13; count: 8; gap: 2; value: Math.round(16 * parent.row[1]) / 16 }
            Mono { t: root.t; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: parent.row[2]; color: root.c.muted }
        }
    }
    MouseArea { anchors.fill: parent; onClicked: root.opened() }
}
