import QtQuick
import qs.core
import qs.services
import "kit.js" as Kit

// What is to do, on a paper charm: what is done has been cut.
Item {
    id: root
    required property var s
    readonly property var open: Todo.all.filter(task => !task.done)
    // At most two that are done, and never in the place of an open one.
    readonly property var lines: [...Todo.all.filter(task => task.done).slice(0, Math.max(0, Math.min(2, 5 - open.length))), ...open]
    readonly property bool more: open.length > 5
    readonly property color ink: "#171415"
    width: 352; height: 316
    Draw {
        anchors.fill: parent
        pad: 14
        on: root.s
        draw: c => {
            const C = Kit.C, p = [[4, 0], [352, 10], [346, 316], [20, 310], [0, 288]];
            Kit.poly(c, p, C.black, C.black, 10);
            Kit.poly(c, p, "#f3f1ee");
            Kit.poly(c, [[312, 9], [352, 10], [346, 316], [290, 314]], "#dcd9de");
            Kit.poly(c, [[0, 288], [26, 282], [20, 310]], "#aaa6ae");
            Kit.poly(c, [[4, 0], [352, 10], [351, 20], [4, 9]], C.red);
        }
    }
    MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
    Big { s: root.s; x: 26; base: 52; color: root.ink; text: "today" }
    Big { id: count; s: root.s; end: 322; base: 54; color: Kit.C.red2; font.pixelSize: 36; text: root.open.length }
    Mono { s: root.s; end: count.x - 10; base: 51; color: "#4c4648"; text: "left" }
    // The seal says today.
    Item {
        x: 274; y: 206; width: 48; height: 88
        rotation: -5
        Rectangle { anchors.fill: parent; color: Kit.C.red2; antialiasing: true }
        Rectangle { anchors { fill: parent; margins: 4 } color: "transparent"; antialiasing: true; border { width: 2; color: "#f3f1ee" } }
        Repeater { model: ["今", "日"]; Text { required property string modelData; required property int index; anchors.horizontalCenter: parent.horizontalCenter; y: 38 + index * 37 - baselineOffset; color: "#f3f1ee"; font { family: root.s.kanji; pixelSize: 34; weight: Font.Black } text: modelData } }
    }
    Repeater {
        model: 5
        Item {
            id: line
            required property int index
            readonly property var task: root.lines[index] ?? null
            readonly property bool done: !!task?.done
            readonly property bool rest: index === 4 && root.more
            y: 92 + index * 40
            Draw {
                visible: !!line.task && !line.rest
                width: 300; height: 1; pad: 24
                on: [line.done, words.implicitWidth, visible]
                draw: c => {
                    const box = [[28, -14], [46, -16], [44, 3], [26, 4]], ink = String(root.ink);
                    if (!line.done) return Kit.poly(c, box, "", ink, 3);
                    Kit.faint(c, .62, () => Kit.poly(c, box, ink));
                }
            }
            Mono {
                id: words
                visible: !!line.task || line.index === 0
                s: root.s
                x: 62; base: 0.01
                width: Math.min(implicitWidth, line.index > 2 ? 204 : 270)
                color: line.done || !line.task ? "#6a6366" : root.ink
                font { pixelSize: 18; bold: !!line.task && line.task === (Todo.next ?? root.open[0]) }
                text: line.rest ? `and ${root.open.length - 4} more` : line.task ? (line.task.time && !line.done ? Settings.time(line.task.when) + " " : "") + line.task.what : "nothing left"
            }
            Draw {
                visible: line.done
                width: 300; height: 1; pad: 24
                on: [words.width, visible]
                draw: c => Kit.blade(c, 24, 1, 62 + words.width + 14, -14, 6, 3, Kit.C.red2)
            }
            MouseArea { enabled: !!line.task && !line.rest; x: 18; y: -26; width: 36; height: 38; onClicked: line.done ? Todo.untick(line.task) : Todo.tick(line.task) }
        }
    }
}
