import QtQuick
import qs.services

// How hard the machine works, in four numbers with the last two minutes behind each. Chartreuse from 80 percent on.
Item {
    id: root
    required property var t
    required property var g
    readonly property var c: t.dark
    readonly property var parts: [
        { name: "processor", big: Math.round(Stats.cpu || 0), small: "%", part: (Stats.cpu || 0) / 100, note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
        { name: "graphics", big: Math.round(Stats.gpu), small: "%", part: Stats.gpu / 100, note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
        { name: "memory", big: Stats.memory.toFixed(1), small: "of " + Math.round(Stats.memoryAll) + " gb", part: Stats.memory / Stats.memoryAll, note: Math.round(100 * Stats.memory / Stats.memoryAll) + "%", past: Stats.past.memory },
        { name: "disk", big: Math.round(Stats.disk), small: "of " + Math.round(Stats.diskAll) + " gb", part: Stats.disk / Stats.diskAll, note: Math.round(Stats.diskAll - Stats.disk) + " gb free", past: null }
    ].filter(p => !isNaN(p.part))

    Grid {
        id: grid
        columns: 2
        spacing: 36
        Repeater {
            model: root.parts.length
            Card {
                id: card
                required property int index
                readonly property var one: root.parts[index]
                t: root.t
                width: (root.width - 36) / 2; height: 593
                on: one.part >= 0.8
                text: one.name
                Display { id: big; t: root.t; x: 30; y: 66; text: card.one.big; color: card.ink; font.pixelSize: 250 }
                Display { t: root.t; anchors { left: big.right; leftMargin: 14 } y: 236; text: card.one.small; color: card.ink; font.pixelSize: 80 * (card.one.small.length > 1 ? 0.6 : 1); topPadding: card.one.small.length > 1 ? 16 : -20 }
                Slant {
                    visible: card.one.note
                    anchors { right: parent.right; rightMargin: 30 }
                    lean: 0
                    y: 24
                    width: heat.implicitWidth + 32; height: 64
                    Rectangle { anchors.fill: parent; antialiasing: true; color: card.on ? root.c.bg : root.c.deep }
                    Display { id: heat; t: root.t; anchors.centerIn: parent; text: card.one.note; color: root.c.fg; font.pixelSize: 44 }
                }
                // the last two minutes, or how full it is
                Row {
                    id: bars
                    readonly property real pitch: (card.width - 64) / 60
                    visible: card.one.past
                    x: 32
                    anchors { bottom: parent.bottom; bottomMargin: 30 }
                    Repeater {
                        model: card.one.past ? 60 : 0
                        Item {
                            required property int index
                            width: bars.pitch; height: 210
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width - 4; height: 4 + 2.06 * (card.one.past?.[parent.index] ?? 0); antialiasing: true; color: card.on ? root.c.bg : parent.index === 59 ? root.c.acc : root.c.fg }
                        }
                    }
                }
                Track { visible: !card.one.past; lean: 0; t: root.t; x: 32; anchors { bottom: parent.bottom; bottomMargin: 30 } width: parent.width - 60; height: 110; count: 24; fixed: true; value: card.one.part; full: card.on ? root.c.bg : root.c.acc }
            }
        }
    }
}
