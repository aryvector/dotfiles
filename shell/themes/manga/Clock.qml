import QtQuick
import Quickshell
import qs.core
import qs.services
import "room.js" as Room
import "skin.js" as Skin

// The time painted on a wall that bends: digits with a thick edge, a hard shadow and screentone that grows towards their feet.
// Text cannot bend, so their outlines are drawn, once a minute. In the room it leaves the middle to the girl, and Desktop.qml
// says where the wall is; anywhere else it is one word on a small wall of its own.
Item {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var room: parent?.room ?? null         // Room.plan
    implicitWidth: room ? 2560 : 760
    implicitHeight: room ? 760 : 240
    transformOrigin: Item.TopLeft

    readonly property string hour: Settings.hour(clock.date)
    readonly property string minute: Qt.formatTime(clock.date, "mm")
    readonly property string half: Settings.half(clock.date)
    readonly property real sharp: (room?.k ?? scale) * Screen.devicePixelRatio
    onHourChanged: paper.requestPaint()
    onMinuteChanged: paper.requestPaint()
    onHalfChanged: paper.requestPaint()
    onRoomChanged: paper.requestPaint()
    onSChanged: paper.requestPaint()

    Canvas {
        id: paper
        renderStrategy: Canvas.Threaded       // half the work, 25 ms, goes to a thread of its own
        width: Math.ceil(root.implicitWidth * root.sharp); height: Math.ceil(root.implicitHeight * root.sharp)
        scale: 1 / root.sharp
        transformOrigin: Item.TopLeft
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), black = "#0a0a0a";
            c.reset();
            c.scale(root.sharp, root.sharp);
            c.lineJoin = "round";
            const trace = lines => {
                c.beginPath();
                for (const line of lines) { line.forEach((p, i) => i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1])); c.closePath() }
            };
            let wall, parts, small = null, g;       // g: the size of edge, shadow and dots, 1 in the room
            if (root.room) {
                g = root.room.tall ? 0.8 : 1;
                wall = { x: Room.X, y: Room.Y };
                const [later, after] = Room.time(root.room, wall, root.minute, "minutes", root.half);
                parts = [...Room.time(root.room, wall, root.hour, "hours", root.half), later];
                small = after?.lines ?? null;
            } else {
                g = 0.4;
                wall = { x: 380, y: -2360 };
                const end = 8.3 - (root.half ? 2.3 : 0);
                const all = Room.fill(wall, root.hour + ":" + root.minute, -8.3, end, 2394, 2574, 0);
                parts = [all];
                if (root.half) small = Room.write(wall, root.half, all.a + 0.4, all.foot, 0.082, 0.1);
            }
            const lines = [].concat(...parts.map(part => part.lines));
            const ink = (lines, thick, dx, dy) => { c.save(); c.translate(dx * g, dy * g); trace(lines); c.lineWidth = thick * g; c.strokeStyle = black; c.stroke(); c.fillStyle = black; c.fill(); c.restore() };
            if (small) ink(small, 30, 6, 8);
            ink(lines, 46, 14, 18);
            ink(lines, 26, 0, 0);
            c.fillStyle = root.t.dark.fg;
            if (Look.light) c.fillStyle = root.t.light.card;
            trace(lines); c.fill();
            if (small) { trace(small); c.fillStyle = root.t.dark.acc; c.fill() }
            // the screentone, in rows that follow the bend
            trace(lines);
            c.clip();
            c.fillStyle = black;
            const foot = Math.max(...parts.map(part => part.foot)), tall = root.room ? 463 * g : 176, tone = root.room ? g : 0.62;
            const from = foot - 0.55 * tall, turn = 15.74 * tone / foot, wide = Math.asin(Math.min(1, root.implicitWidth / 2 / foot));
            for (let r = from, row = 0; r < foot + 4; r += 8 * tone, row++) {
                const size = (0.9 + 5.4 * Math.pow((r - from) / (0.572 * tall), 1.5)) * tone;
                c.beginPath();
                for (let a = -wide + row % 2 * turn / 2; a < wide; a += turn) {
                    if (root.room && Math.abs(a) < 0.05) continue;       // behind her
                    const x = wall.x + r * Math.sin(a), y = wall.y + r * Math.cos(a);
                    c.moveTo(x + size, y);
                    c.arc(x, y, size, 0, 2 * Math.PI);
                }
                c.fill();
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
