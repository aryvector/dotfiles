import QtQuick
import qs.services

// How busy the machine is, on the picture: four flames.
MouseArea {
    id: root
    required property var t
    required property var c
    required property color ink
    readonly property var rows: [["cpu", Stats.cpu / 100], ["gpu", Stats.gpu / 100], ["memory", Stats.memory / Math.max(1, Stats.memoryAll)], ["disk", Stats.disk / Math.max(1, Stats.diskAll)]].filter(row => !isNaN(row[1]))
    width: 100 * rows.length; height: 390
    Repeater {
        model: root.rows.length
        Item {
            id: one
            required property int index
            readonly property var row: root.rows[index] ?? ["", 0]
            readonly property int part: Math.round(100 * row[1])
            x: 100 * index; width: 100; height: parent.height
            Flame { anchors.horizontalCenter: parent.horizontalCenter; y: 262 - height; width: 84; height: 262; c: root.c; value: Math.round(one.part / 4) / 25 }     // a new shape for every percent would cost more than it tells
            Big { t: root.t; size: 38; y: 270; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: one.part; color: root.ink }
            Say { t: root.t; size: 23; y: 318; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: one.row[0]; color: root.ink }
        }
    }
    Say { t: root.t; size: 24; y: 354; anchors.right: parent.right; anchors.rightMargin: 14; text: "the machine"; color: root.ink; font.letterSpacing: 1 }
}
