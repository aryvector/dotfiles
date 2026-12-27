import QtQuick
import qs.core
import qs.services
import "kit.js" as Kit

// The week: seven folded papers on the red cord. On the last fold a knot for each thing of that day, three at most.
Item {
    id: root
    required property var s
    required property var today        // midnight
    width: 1150; height: 140
    readonly property var days: Array.from({ length: 7 }, (_, i) => {
        const day = new Date(today); day.setDate(day.getDate() - Settings.column(day) + i);
        return { day, off: Math.round((day - today) / 86400000), name: Settings.date(day, "ddd").toLowerCase(), date: day.getDate(), things: Todo.tasks.filter(task => task.when && new Date(task.when).setHours(0, 0, 0, 0) === day.getTime()).length };
    })
    // The middle of a fold, in this item.
    function fold(i, n) {
        const now = days[i].off === 0, w = now ? 66 : 56, h = now ? 38 : 33, x = 66 + i * 147.14, u = x / 1150, t = Kit.folds(x, 6 + 68 * u * (1 - u) + 12, w, h, 3)[n];
        return Qt.point((t[0][0] + t[2][0]) / 2, (t[0][1] + t[2][1]) / 2);
    }
    Draw {
        anchors.fill: parent
        pad: 14
        on: [root.s, root.days.map(day => day.off).join()]
        draw: c => {
            for (let i = 0; i < 7; i++) {
                const now = root.days[i].off === 0, x = 66 + i * 147.14, u = x / 1150, y = 6 + 68 * u * (1 - u) + 12;
                if (now) Kit.shide(c, x, y, 66, 38, 3, [Kit.C.red, "#d5341b"], "#ff9a7c");
                else if (root.days[i].off < 0) Kit.shide(c, x, y, 56, 33, 3, ["#a8a5a8", "#8b888d"], "#777479");
                else Kit.shide(c, x, y, 56, 33, 3);
            }
            Kit.cord(c, [0, 6], [575, 40], [1150, 6], 17);
        }
    }
    Repeater {
        model: 7
        Item {
            id: day
            required property int index
            readonly property var one: root.days[index]
            readonly property bool now: one.off === 0
            readonly property color ink: now ? "#fdfcf8" : "#1a1718"
            readonly property point a: root.fold(index, 0)
            readonly property point b: root.fold(index, 1)
            readonly property point d: root.fold(index, 2)
            Mono { s: root.s; mid: day.a.x; base: day.a.y + 5; color: day.now ? "#190402" : day.ink; font { pixelSize: day.now ? 17 : 14; bold: true } text: day.one.name }
            Big { s: root.s; mid: day.b.x; base: day.b.y + (day.now ? 10 : 8); color: day.ink; font { pixelSize: day.now ? 26 : 22; letterSpacing: 0 } text: day.one.date }
            Row {
                visible: day.one.things > 0
                x: day.d.x - width / 2; y: day.d.y - 5
                spacing: 4
                Repeater { model: Math.min(3, day.one.things); Rectangle { width: 9; height: 9; rotation: 45; antialiasing: true; color: day.now ? "#190402" : Kit.C.red2 } }
            }
            MouseArea { x: day.b.x - 40; y: 12; width: 80; height: 118; onClicked: Busy.toggle("dashboard") }
        }
    }
}
