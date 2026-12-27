import QtQuick
import qs.services

// The tasks as a constellation: a star is lit when its task is done, and half lit is the one that is on. A click on a star ticks it.
Win {
    id: root
    signal opened
    readonly property var her: Her {}
    readonly property var now: Todo.next ?? Todo.tasks[0] ?? null
    readonly property var others: Todo.tasks.filter(task => task !== now)
    readonly property var done: Todo.every.filter(task => task.done).slice(-Math.max(2, 4 - others.length - (now ? 1 : 0)))
    readonly property int free: 4 - done.length - (now ? 1 : 0)
    readonly property var rows: [...done, ...now ? [now] : [], ...others.slice(0, free)].slice(0, 4)
    readonly property int more: others.length - Math.min(free, others.length)
    // Where the stars stand.
    readonly property var sky: [[44, 44], [92, 116], [48, 196], [96, 268], [44, 320]]
    title: "star.map"; sub: her.part < 2 ? "today" : "tonight"
    body: c.ink
    buttons: [["plus", () => root.opened()]]
    Repeater {      // far away ones
        model: 60
        Rectangle { required property int index; x: 2 * (index * 137 % 313); y: 2 * (index * 89 % 173); width: 2; height: 2; color: index % 3 ? root.c.shade : root.c.mid }
    }
    Repeater {      // the lines between them, dot by dot: close together as far as it is lit
        model: root.rows.length ? root.rows.length : 0
        Item {
            id: line
            required property int index
            readonly property var from: root.sky[index]
            readonly property var to: root.sky[index + 1]
            readonly property bool lit: !!root.rows[index]?.done
            Repeater { model: line.lit ? 14 : 6; Rectangle { required property int index; readonly property real part: (index + 1) / (line.lit ? 15 : 7); x: 2 * Math.round((line.from[0] + (line.to[0] - line.from[0]) * part) / 2) - 2; y: 2 * Math.round((line.from[1] + (line.to[1] - line.from[1]) * part) / 2) - 2; width: 4; height: 4; color: line.lit ? root.c.lit : root.c.mid } }
        }
    }
    Repeater {
        model: root.rows
        Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool on: modelData === root.now
            width: parent?.width ?? 0
            BorderImage { visible: row.on; x: 132 - 24; y: root.sky[row.index][1] - 26 - 24; width: 484 + 48; height: 52 + 48; source: visible ? Qt.resolvedUrl("art/night/glint.png") : ""; border { left: 40; right: 40; top: 40; bottom: 40 } horizontalTileMode: BorderImage.Repeat; verticalTileMode: BorderImage.Repeat; smooth: false }
            Rectangle { visible: row.on; x: 132; y: root.sky[row.index][1] - 26; width: 484; height: 52; color: root.c.lit }
            Art { name: row.modelData.done ? "star1" : row.on ? "star5" : "star0"; x: root.sky[row.index][0] - 48; y: root.sky[row.index][1] - 48 }
            Mono { id: what; t: root.t; x: 148; y: root.sky[row.index][1] - 14; width: Math.min(implicitWidth, 452 - when.width - 20); text: row.modelData.what; color: row.on ? root.c.ink : row.modelData.done ? root.c.muted : root.c.fg; Rectangle { visible: row.modelData.done; y: 13; width: parent.width; height: 2; color: root.c.muted } }
            Mono { id: when; t: root.t; x: 600 - width; y: root.sky[row.index][1] - 14; text: row.modelData.done ? "done" : Todo.late(row.modelData) ? "late" : !row.modelData.when ? row.on ? "now" : "" : row.modelData.time && row.modelData.when.toDateString() === root.her.clock.date.toDateString() ? Settings.time(row.modelData.when) : Settings.date(row.modelData.when, "d MMM").toLowerCase(); color: row.on ? root.c.ink : root.c.muted }
            MouseArea { x: 120; y: root.sky[row.index][1] - 30; width: 500; height: 60; onClicked: root.opened() }
            MouseArea { x: root.sky[row.index][0] - 36; y: root.sky[row.index][1] - 32; width: 72; height: 64; onClicked: row.modelData.done ? Todo.untick(row.modelData) : Todo.tick(row.modelData) }
        }
    }
    Art { visible: root.rows.length > 0; name: "star-s"; x: root.sky[root.rows.length]?.[0] - 48; y: root.sky[root.rows.length]?.[1] - 48 }
    Mono { t: root.t; x: root.rows.length ? 148 : 40; y: (root.sky[root.rows.length]?.[1] ?? 0) - 14; width: 460; text: !root.rows.length ? "no star yet. what do we do?" : root.more ? `${root.more} more behind the clouds` : root.now ? "??? when all are lit" : "all lit. she is happy"; color: root.rows.length ? root.c.muted : root.c.fg }
}
