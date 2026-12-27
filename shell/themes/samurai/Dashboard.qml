import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin
import "sword.js" as Sword

// The dashboard: the day is a sword. Twenty hours of it, glowing as far as they are gone. What has an hour hangs from it as a paper, rain falls
// on the hours it will fall, and the folded papers on the cord above are the days: one of them turns the blade to that day.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property var paper: Skin.of(t, true)          // paper is paper by day and by night
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // the bar has the same
    readonly property var player: Media.player
    readonly property var desk: board          // inside a component `board: board` would mean itself
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: s.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 42 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    // ---- the hours on the blade. Today it begins three hours ago, another day at six.
    property date pinned: new Date()
    property bool still: false       // the day was picked on the blade: that stays where it is
    Connections { target: board; function onDayChanged() { if (!root.still) root.pinned = board.day } }
    readonly property bool today: board.iso(pinned) === board.iso(board.now)
    readonly property date base: today ? new Date(board.now.getFullYear(), board.now.getMonth(), board.now.getDate(), board.now.getHours() - 3) : new Date(pinned.getFullYear(), pinned.getMonth(), pinned.getDate(), 6)
    function along(date) { return 310 + (date - base) / 3600000 * 110 }
    function dip(x) { return (x - 310) ** 2 / 223200 }       // the blade is a little bent
    function hourAt(x) { return new Date(base.getTime() + Math.round((x - 310) / 55) * 1800000) }
    function writeAt(date) { still = true; board.pick(date); still = false; board.type("day", Qt.formatTime(date, "HH:mm") + " ") }
    readonly property var hours: Array.from({ length: 19 }, (_, i) => new Date(base.getTime() + (i + 1) * 3600000))
    function night(date) {
        const day = Weather.now?.daily, at = d => d.getHours() * 60 + d.getMinutes();
        return !!day?.sunrise?.[0] && (at(date) < at(new Date(day.sunrise[0])) || at(date) > at(new Date(day.sunset[0])));
    }

    // ---- what hangs from it: six papers, the one that is written on, and the last screenshots in the widest gap. They move aside for each other.
    readonly property var hung: board.tasks.filter(task => task.time && task.when >= base && along(task.when) <= 2420).slice(0, 6).sort((a, b) => a.when - b.when)
    readonly property var later: board.tasks.filter(task => !hung.includes(task))
    readonly property bool writing: board.typing === "day"
    readonly property var places: {
        const all = hung.map((task, i) => ({ key: i, at: along(task.when), w: board.edited === task ? 330 : 200 }));
        if (writing && board.meant) { const day = board.meant.day, time = board.meant.time; all.push({ key: "new", at: Math.max(620, Math.min(2420, along(new Date(day + "T" + (time || "12:00"))))), w: 330 }) }
        const settle = all => {
            all.sort((a, b) => a.want - b.want);
            let edge = 596;
            for (const one of all) { one.x = Math.max(one.want, edge); edge = one.x + one.w + 14 }
            edge = 2504;
            for (const one of all.slice().reverse()) { one.x = Math.min(one.x, edge - one.w); edge = one.x - 14 }
            return all;
        };
        for (const one of all) one.want = one.at - Math.min(one.w / 2, 84);
        settle(all);
        const wide = 194 * Math.min(3, board.shots.length) - 16;
        if (wide > 0 && all.reduce((sum, one) => sum + one.w + 14, wide) <= 1908) {
            const ends = [596, ...all.map(one => one.x + one.w + 14)], starts = [...all.map(one => one.x - 14), 2504];
            const gap = ends.map((from, i) => [from, starts[i]]).sort((a, b) => (b[1] - b[0]) - (a[1] - a[0]))[0];
            all.push({ key: "shots", at: 0, w: wide, want: (gap[0] + gap[1] - wide) / 2 });
            settle(all);
        }
        return all.reduce((found, one) => { found[one.key] = one; return found }, {});
    }

    component Chip: Key {
        id: chip
        property string part
        s: root.s
        text: part
        fill: board.part === part ? root.s.acc : root.s.light ? "#171415" : "#f3f1ee"
        ink: board.part === part ? root.s.onRed : root.s.light ? "#fdfcf8" : "#171415"
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: chip.part === "t" ? board.write() : chip.part === "n" ? board.note() : board.goTo(chip.part) }
    }
    component Word: Mono { s: root.s }
    component Box: Item {
        id: box
        required property var task
        width: 24; height: 24
        Draw {
            anchors.fill: parent; pad: 4
            on: box.task?.done ?? false
            draw: (c, w, h) => { const p = [[3, 0], [w, 0], [w - 3, h - 2], [0, h - 2]]; Kit.poly(c, p, box.task?.done ? "#171415" : "#fffdf8", "#171415", 3) }
        }
        MouseArea { anchors { fill: parent; margins: -12 } onClicked: box.task.done ? Todo.untick(box.task) : Todo.tick(box.task) }
    }
    component Line: Lean {         // a field on paper
        id: line
        property string what
        by: 6
        fill: "#ffffff"; edge: Kit.C.red; line: 3
        BoardField {
            anchors { fill: parent; leftMargin: 16; rightMargin: 14 }
            board: root.desk; what: line.what
            verticalAlignment: TextInput.AlignVCenter
            color: "#171415"; selectionColor: root.s.acc; selectedTextColor: root.s.onRed
            font { family: root.s.mono; pixelSize: 19; bold: true }
            cursorDelegate: Rectangle { width: 3; color: Kit.C.red }
        }
    }
    component Slab: Draw {
        id: slab
        property bool cut: false
        pad: 40
        on: [root.s, width, height]
        draw: (c, w, h) => {
            const s = root.s;
            if (slab.cut) Kit.claw(c, w - 120, h + 6, -34, h + 18, 40, 16);
            Kit.slab(c, [[18, 0], [w, 7], [w - 16, h], [0, h - 8]], { fill: s.s1, line: s.hair, tone: () => {
                Kit.poly(c, [[w * .66, -5], [w + 20, -5], [w + 20, h + 5], [w * .5, h + 5]], s.s2);
                Kit.poly(c, [[w * .88, -5], [w + 20, -5], [w + 20, h + 5], [w * .78, h + 5]], s.s3);
                Kit.poly(c, [[0, -4], [w + 20, 0], [w + 20, 11], [0, 7]], s.s4);
            } });
        }
    }

    Draw { anchors.fill: parent; on: root.s; draw: (c, w, h) => { c.scale(h / 1398, h / 1398); c.translate(0, -42); Kit.ground(c, w * 1398 / h, 1440, root.s) } }
    FocusScope {
        id: sheet
        x: (root.width - width * scale) / 2
        y: (root.screen.height - height * scale) / 2 - root.margins.top
        width: 2560; height: 1440
        scale: Math.min(root.unit, root.width / 2560)
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        MouseArea { anchors.fill: parent; onClicked: board.stop() }

        // ---- the days, on the cord
        Draw { x: -20; y: 60; width: 1520; height: 60; pad: 20; draw: c => Kit.cord(c, [0, 12], [780, 42], [1520, 6], 20) }
        Chip { x: 60; y: 52; part: "d" }
        Repeater {
            id: days
            readonly property int first: { const far = Math.round((new Date(board.iso(board.day)) - new Date(board.iso(board.now))) / 86400000); return far >= 0 && far < 14 ? 0 : 7 * Math.floor(far / 7) }
            model: 14
            Item {
                id: day
                required property int index
                readonly property date date: new Date(board.now.getFullYear(), board.now.getMonth(), board.now.getDate() + days.first + index)
                readonly property bool now: board.iso(date) === board.iso(board.now)
                readonly property bool picked: board.iso(date) === board.iso(board.day)
                readonly property bool marked: board.meant?.day === board.iso(date)
                readonly property int count: board.on(date).filter(task => !task.done).length
                x: 108 + index * 98; y: 78 + Math.sin(index / 13 * 3) * 8 + (over.containsMouse ? 4 : 0)
                width: 92; height: 144
                Draw {
                    anchors.fill: parent; pad: 16
                    on: [day.now, day.picked, day.marked, day.count]
                    draw: c => {
                        const pick = day.picked && !day.now || day.marked, tones = pick ? ["#fff3c9", "#f3bf5f"] : day.now ? ["#ff6a50", "#e03c22"] : ["#fbfaf8", "#d6d5dc"], n = Math.min(3, day.count);
                        Kit.poly(c, [[54, -12], [59, -12], [59, 6], [54, 6]], "#e8401f");
                        if (day.picked && board.part === "d") for (const t of Kit.folds(24, 8, 68, 46, 3)) Kit.poly(c, t, Kit.C.gold, Kit.C.gold, 13);
                        Kit.shide(c, 24, 8, 68, 46, 3, tones, pick ? "#c08d35" : day.now ? "#b3240e" : undefined);
                        for (let k = 0; k < n; k++) { const x = 50 + k * 17 - (n - 1) * 8; Kit.poly(c, [[x, 107], [x + 7, 115], [x, 123], [x - 7, 115]], day.now && !pick ? "#171415" : Kit.C.red2) }
                    }
                }
                Word { mid: 51; base: 40; s: root.paper; font { pixelSize: 18; bold: true } text: Settings.date(day.date, "ddd").toLowerCase().slice(0, 2) }
                Big { mid: 49; base: 90; s: root.paper; font.pixelSize: 33; text: day.date.getDate() }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(day.date); onDoubleClicked: board.open(day.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
            }
        }

        // ---- the date, the updates and the switches: guards of a sword, gold while they are on
        Big { id: weekday; x: 1580; base: 122; s: root.s; font.pixelSize: 62; text: Settings.date(board.now, "dddd").toLowerCase() }
        Big { id: month; x: weekday.x + weekday.width + 14; base: 122; s: root.s; color: root.s.accText; font.pixelSize: 40; text: Settings.date(board.now, "d MMMM").toLowerCase() }
        Word { visible: x + width < 2130; x: month.x + month.width + 18; base: 120; color: root.s.sub; text: "week " + board.week }
        Chip { x: 2146; y: 64; part: "u" }
        Word { x: 2186; base: 85; color: Updates.list.length ? root.s.gold : root.s.muted; font.bold: true; text: Updates.busy ? "looking" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates")
            MouseArea { anchors { fill: parent; margins: -8 } enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") } }
        Word { visible: Updates.list.length > 0 && Updates.restart; x: 2186; base: 116; color: root.s.sub; font.pixelSize: 15; text: "then a restart" }
        Btn { visible: Updates.list.length > 0; x: 2340; y: 56; width: 156; height: 44; s: root.s; on: board.part === "u"; sign: "again"; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
        Column { x: 2508; y: 52; spacing: 8; Key { s: root.s; text: "?"; MouseArea { anchors.fill: parent; onClicked: board.help = true } } Key { s: root.s; text: "esc"; MouseArea { anchors.fill: parent; onClicked: root.leave() } } }
        Repeater {
            model: 8
            Item {
                id: guard
                required property int index
                readonly property var one: board.switches[index]
                x: 1564 + index * 117; y: 134; width: 104; height: 100
                opacity: one.here ? 1 : 0.4
                Draw {
                    x: 9; y: 0; width: 66; height: 66; pad: 6
                    on: [guard.one.on, over.containsMouse]
                    draw: c => {
                        const lit = guard.one.on, ring = (r, f) => { c.beginPath(); c.arc(33, 33, r, 0, 7); c.fillStyle = f; c.fill() };
                        ring(over.containsMouse ? 36 : 33, over.containsMouse ? Kit.C.red : Kit.C.black); ring(29, lit ? Kit.C.gold : "#5a5557");
                        c.beginPath(); c.arc(33, 33, 26, 3.5, 5.2); c.strokeStyle = lit ? "#fff0c4" : "#8d888b"; c.lineWidth = 3; c.stroke(); ring(22, lit ? "#3a0a04" : "#171415");
                    }
                }
                Sign { x: 29; y: 20; width: 26; height: 26; name: ({ bluetooth: "bt", quiet: "dnd", night: "moon", light: "sun", power: "bolt" })[guard.one.name] ?? guard.one.name; ink: guard.one.on ? "#fff0c4" : "#c9c5c9" }
                Word { mid: 42; base: 90; color: guard.one.on ? root.s.fg : root.s.muted; font { pixelSize: guard.one.name === "bluetooth" ? 15 : 16; bold: guard.one.on } text: (guard.index + 1) + " " + (over.containsMouse ? guard.one.detail.slice(0, 11) : guard.one.name === "power" ? Switches.profile || "power" : guard.one.label.replace(/ (look|light)$/, "")) }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; enabled: guard.one.here; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? guard.one.more() : guard.one.press() }
            }
        }

        // ---- the weather on her cape, over the same hours as the blade
        Draw {
            x: 60; y: 250; width: 2440; height: 118; pad: 90
            on: root.s
            draw: (c, w, h) => {
                const C = Kit.C, p = [[0, 8], [w - 36, 0], [w, 30], [w - 10, h], [10, h - 4]];
                Kit.claw(c, w - 300, h - 6, w + 80, h + 90, 40, 20, Kit.SEAS);
                Kit.poly(c, p, C.black, C.black, 12);
                Kit.within(c, p, () => {
                    Kit.poly(c, p, "#336069");
                    Kit.path(c, `M900 -10Q980 60 860 ${h + 9}H${w + 9}V-10Z`, C.teal2);
                    Kit.path(c, `M1700 -10Q1760 60 1660 ${h + 9}H${w + 9}V-10Z`, "#1f434c");
                });
                Kit.dashes(c, 16, 20, w - 46, 12, "#0f2025", 2.4); Kit.rivet(c, w - 26, h - 18, 7);
            }
        }
        Item {
            id: sky
            readonly property var now: Weather.now?.current ?? null
            readonly property color white: "#fdfcf8"
            z: town.open ? 5 : 0
            Big { visible: !!sky.now; x: 82; base: 334; s: root.s; color: sky.white; font.pixelSize: 58; text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : "" }
            Word { x: sky.now ? 176 : 86; base: 300; width: 210; color: sky.white; font { pixelSize: 18; bold: true } text: sky.now ? Weather.name(sky.now.weather_code) : Weather.place ? "no answer yet" : "no weather yet" }
            Word { x: 176; base: 324; color: sky.white; font.pixelSize: 15; text: Weather.feels ? "feels " + Weather.feels : "" }
            Town { id: town; x: sky.now ? 174 : 84; y: 326; width: open ? 300 : 200; t: root.t; size: 15; ink: open ? root.s.fg : sky.white; accent: open ? root.s.acc : Kit.C.gold }
        }
        Repeater {
            model: root.hours.length
            Item {
                id: hour
                required property int index
                readonly property date date: root.hours[index]
                readonly property var one: Weather.hourOf(date)
                readonly property bool gone: date < board.now
                readonly property color ink: gone ? "#a9c6ca" : "#fdfcf8"
                readonly property real low: root.dip(x)
                readonly property bool midnight: date.getHours() === 0
                x: root.along(date)
                Sign { visible: !!hour.one; x: -34; y: 290; width: 28; height: 28; ink: hour.ink; name: Kit.sky(hour.one?.code ?? 0, root.night(hour.date)) }
                Word { x: 2; base: 312; color: hour.ink; font { pixelSize: 20; bold: true } text: hour.one?.warm ?? "" }
                Word { mid: 0.01; base: 346; color: sky.white; text: (hour.one?.rain ?? 0) >= 0.1 ? hour.one.rain.toFixed(1) + " mm" : "" }
                Rectangle { x: -1; y: 514 + hour.low; width: 2; height: 8; color: hour.gone ? root.s.muted : root.s.fg }
                Word { mid: 0.01; base: 541 + hour.low; color: hour.gone ? root.s.muted : root.s.fg; font { pixelSize: 19; bold: hour.midnight } text: Settings.hour(hour.date).padStart(2, "0") + Settings.half(hour.date) }
                Word { visible: hour.midnight; x: 20; base: 541 + hour.low; color: root.s.accText; font { pixelSize: 16; bold: true } text: Settings.date(hour.date, "ddd d").toLowerCase() }
            }
        }
        Draw {
            x: 310; y: 372; width: 2190; height: 70
            on: [root.s, root.base.getTime(), root.hours.map(date => Weather.hourOf(date)?.rain ?? 0).join()]
            draw: c => root.hours.forEach((date, i) => {
                const mm = Weather.hourOf(date)?.rain ?? 0;
                if (mm < 0.1) return;
                const n = Math.min(12, Math.round(2 + mm * 3.2));
                Kit.start(3 + i * 7);
                for (let k = 0; k < n; k++) { const x = (i + 1) * 110 - 44 + k * 96 / n, y = 12 + Kit.chance() * 12, l = Math.min(48, 28 + mm * 9); Kit.poly(c, [[x, y], [x + 6, y], [x + 1 - l * .18, y + l], [x - 3 - l * .18, y + l]], root.s.light ? "#0b7f80" : "#5fe9e1") }
            })
        }

        // ---- the blade
        Draw {
            readonly property int hot: Math.round(Math.max(0, Math.min(2222, root.along(board.now) - 310)))
            y: 380; width: 2560; height: 200
            on: hot
            draw: c => { c.translate(0, -380); c.scale(1.86, 1.86); const A = Sword.arc(310 / 1.86, 482 / 1.86, 0, 60000), L = 2222 / 1.86; Sword.hilt(c, A); Sword.steel(c, A, L, 100 + 50 * hot / 2222); Sword.collar(c, A) }
        }
        component Mark: Draw {
            property color ink: root.s.fg
            width: 26; height: 30; pad: 6
            on: ink
            draw: c => Kit.poly(c, [[0, 0], [26, 0], [13, 29]], String(ink), Kit.C.black, 5, true)
        }
        Mark { visible: root.today; x: root.along(board.now) - 13; y: 434 }
        Mark {
            readonly property real at: root.writing && board.meant?.time ? root.along(new Date(board.meant.day + "T" + board.meant.time)) : steel.containsMouse && !board.typing ? root.along(root.hourAt(steel.mouseX + steel.x)) : -99
            visible: at > 300 && at < 2520
            x: at - 13; y: 442 + root.dip(at); ink: Kit.C.gold
        }
        MouseArea {
            id: steel
            x: 366; y: 440; width: 2134; height: 110
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: event => root.writeAt(root.hourAt(event.x + x))
            onWheel: event => board.move(event.angleDelta.y > 0 ? -1 : 1)
        }

        // ---- the papers on it
        component Hang: Draw {
            property real from           // where its hour is on the blade
            property real to
            x: Math.min(from, to) - 4; y: 552; width: Math.abs(to - from) + 8; height: 50
            on: [from, to]
            draw: c => Kit.line(c, [[from - x, root.dip(from)], [to - x, 48]], "#e8401f", 5)
        }
        Repeater {
            model: root.hung.length
            Item {
                id: tag
                required property int index
                readonly property var task: root.hung[index] ?? null
                readonly property var place: root.places?.[index] ?? ({ x: 0, w: 200, at: 0 })
                readonly property bool mine: !!task && board.task === task
                readonly property bool edits: board.typing === "edit" && board.edited === task
                visible: !!task
                Hang { from: tag.place.at; to: Math.max(tag.place.x + 20, Math.min(tag.place.x + tag.place.w - 20, tag.place.at)) }
                Slip { x: tag.place.x; y: 590; width: tag.place.w; height: 170; lit: tag.mine }
                MouseArea { x: tag.place.x; y: 590; width: tag.place.w; height: 170; cursorShape: Qt.IBeamCursor; onClicked: board.edit(tag.task) }
                Box { x: tag.place.x + 18; y: 638; task: tag.task }
                Word { x: tag.place.x + 54; base: 658; s: root.paper; color: Kit.C.red2; font { pixelSize: 20; bold: true } text: (tag.task ? Settings.time(tag.task.when) : "") + (tag.edits && board.meaning ? "  " + board.meaning : "") }
                Word { visible: !tag.edits; x: tag.place.x + 18; y: 676; width: tag.place.w - 34; s: root.paper; font { pixelSize: 20; bold: true; strikeout: tag.task?.done ?? false } wrapMode: Text.Wrap; maximumLineCount: 2; text: tag.task?.what ?? "" }
                Word { visible: !tag.edits; x: tag.place.x + 18; base: 748; s: root.paper; color: root.paper.muted; font.pixelSize: 14; text: Pomodoro.task === tag.task ? "in focus" : "" }
                Loader { active: tag.edits; x: tag.place.x + 14; y: 678; width: tag.place.w - 34; height: 52; sourceComponent: Line { what: "edit" } }
            }
        }
        Item {
            visible: root.writing
            readonly property var place: root.places?.["new"] ?? ({ x: 0, w: 330, at: 0 })
            Hang { from: parent.place.at; to: Math.max(parent.place.x + 20, Math.min(parent.place.x + 310, parent.place.at)) }
            Slip { id: fresh; x: parent.place.x; y: 590; width: 330; height: 170; lit: true }
            Word { x: fresh.x + 18; base: 658; s: root.paper; color: Kit.C.red2; font { pixelSize: 19; bold: true } text: board.meaning }
            Line { x: fresh.x + 14; y: 678; width: 296; height: 52; what: "day" }
        }
        Item {
            readonly property var place: root.places?.["shots"] ?? null
            visible: !!place
            Repeater {
                model: Math.min(3, board.shots.length)
                Item {
                    id: photo
                    required property int index
                    readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                    readonly property var one: board.shots[first + index] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: (parent.place?.x ?? 0) + index * 194; y: 594; width: 178; height: 112
                    Hang { x: 80; y: -40 + root.dip(photo.x + 88) / 2; from: 0; to: 0; width: 10; draw: c => Kit.line(c, [[5, 0], [5, 46]], "#e8401f", 5) }
                    Rectangle {
                        anchors.fill: parent
                        rotation: [-1.5, 1, -0.8][photo.index]
                        color: "#fdfcf8"; antialiasing: true
                        border { width: 4; color: photo.mine ? Kit.C.gold : Kit.C.black }
                        Image { anchors { fill: parent; margins: 8 } source: photo.one?.url ?? ""; sourceSize.width: 360; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; antialiasing: true }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                }
            }
            Chip { x: parent.place?.x ?? 0; y: 732; part: "s" }
            Word { x: (parent.place?.x ?? 0) + 40; base: 753; width: (parent.place?.w ?? 60) - 40; color: Shots.said ? root.s.gold : root.s.sub; font.pixelSize: 17; text: Shots.said || (board.shot ? board.shot.when + ": enter copies, e draws, o opens" : "screenshots, the newest " + (board.shots[0]?.when ?? "")) }
        }

        // ---- the focus
        Chip { x: 62; y: 592; part: "f" }
        Word { x: 104; base: 613; color: root.s.sub; text: Pomodoro.name + (Pomodoro.task ? " on" : "") }
        Word { visible: !!Pomodoro.task; x: 212; base: 613; width: 350; font.bold: true; text: Pomodoro.task?.what ?? "" }
        Draw {
            x: 66; y: 636; width: 320; height: 128; pad: 20
            on: [root.s, Pomodoro.time]
            draw: (c, w, h) => {
                const [m, s] = Pomodoro.time.split(":"), gone = 1 - Pomodoro.left / Math.max(1, Pomodoro.total), o = { y: 0, h, gap: 15, sx: 1, cut: [-2000, 0, 22], cols: root.s.light ? Kit.DAY : Kit.TIME, bg: String(root.s.bg) };
                if (m.length > 2) c.scale(.72, .72);
                Kit.start(3);
                const g = Kit.time(c, m, Object.assign({ x: 0, heat: gone > .5 ? -1 : 2 * gone }, o));
                Kit.time(c, s, Object.assign({ x: g + 38, heat: gone > .5 ? 2 * gone - 1 : -1 }, o));
                for (const y of [34, 76]) Kit.poly(c, [[g + 13, y + 2], [g + 26, y], [g + 26, y + 17], [g + 13, y + 19]], String(root.s.fg));
            }
        }
        Btn { x: 398; y: 640; width: 150; height: 50; s: root.s; on: true; sign: Pomodoro.running ? "pause" : "play"; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: { board.goTo("f"); Pomodoro.toggle() } }
        Btn { visible: Pomodoro.begun || !!Pomodoro.task; x: 398; y: 702; width: 150; height: 50; s: root.s; sign: Pomodoro.task ? "tick" : "again"; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
        Word { x: 66; base: 794; color: root.s.sub; text: Pomodoro.about + (Pomodoro.today ? `, ${Pomodoro.today} done today` : "") }

        // ---- what has no hour here, and the note
        Slip { x: 56; y: 822; width: 560; height: 566; fold: true }
        Chip { x: 92; y: 856; part: "t"; fill: board.part === "t" ? root.s.acc : "#171415"; ink: board.part === "t" ? root.s.onRed : "#fdfcf8" }
        Big { x: 136; base: 890; s: root.paper; font.pixelSize: 42; text: "later" }
        Big { id: many; end: 580; base: 890; s: root.paper; color: Kit.C.red2; font.pixelSize: 42; text: root.later.filter(task => !task.done).length }
        Word { end: many.x - 12; base: 886; s: root.paper; color: root.paper.muted; text: many.text === "0" ? "nothing left" : "left" }
        Lean { x: 88; y: 908; width: 496; height: 52; by: 8; fill: "#fffdf8"; edge: board.typing === "new" ? Kit.C.red : "#171415"; line: board.typing === "new" ? 4 : 2.5 }
        Sign { visible: board.typing !== "new"; x: 110; y: 924; width: 20; height: 20; name: "plus"; ink: Kit.C.red2 }
        Word { visible: board.typing !== "new"; x: 142; base: 941; s: root.paper; color: root.paper.muted; font.pixelSize: 19; text: "fri 18:00 call home" }
        MouseArea { x: 88; y: 908; width: 496; height: 52; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
        Line { x: 96; y: 910; width: 480 - (meaning.text ? meaning.width + 6 : 0); height: 48; visible: board.typing === "new"; fill: "transparent"; edge: "transparent"; what: "new" }
        Word { id: meaning; end: 566; base: 940; s: root.paper; color: Kit.C.red2; font { pixelSize: 15; bold: true } text: board.typing === "new" ? board.meaning : "" }
        ListView {
            id: list
            x: 88; y: 970; width: 500; height: 260
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.later.length           // a number: the list stays where it is when one changes
            readonly property int at: root.later.indexOf(board.task)
            onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
            delegate: Item {
                id: job
                required property int index
                readonly property var task: root.later[index] ?? null
                readonly property bool mine: !!task && board.task === task
                readonly property bool edits: board.typing === "edit" && board.edited === task
                readonly property bool late: !!task && Todo.late(task)
                width: list.width; height: 52
                Rectangle { visible: job.mine || over.hovered; anchors { fill: parent; margins: 2 } color: job.mine ? "#f6dfa8" : "#ece7df" }
                Rectangle { x: 48; y: 51; width: parent.width - 56; height: 1.5; color: "#d3cdc6" }
                HoverHandler { id: over }
                Box { x: 8; y: 15; task: job.task }
                Word { id: words; visible: !job.edits; x: 48; base: 33; width: Math.min(implicitWidth, due.x - 60); s: root.paper; color: job.task?.done ? root.paper.muted : root.paper.fg; font { pixelSize: 20; bold: Pomodoro.task === job.task || board.part === "d" && !!job.task?.when && board.iso(job.task.when) === board.iso(board.day) } text: job.task?.what ?? "" }
                Draw { visible: (job.task?.done ?? false) && !job.edits; x: 2; y: 24; width: 60 + words.width; height: 2; pad: 14; on: [words.width, visible]; draw: c => Kit.blade(c, 0, 4, 48 + words.width, -8, 6, 3, Kit.C.red2) }
                MouseArea { x: 44; width: parent.width - 80; height: 52; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                Word { id: due; visible: !job.edits; x: parent.width - width - (over.hovered ? 38 : 8); base: 33; s: root.paper; color: job.late ? Kit.C.red2 : root.paper.muted; font { pixelSize: 16; bold: true } text: job.task?.done ? "done" : (job.late ? "late, " : "") + board.when(job.task) }
                Item { visible: over.hovered && !job.edits; x: parent.width - 34; width: 32; height: 52; Sign { anchors.centerIn: parent; width: 15; height: 15; name: "x"; ink: bin.containsMouse ? Kit.C.red2 : root.paper.muted } MouseArea { id: bin; anchors.fill: parent; hoverEnabled: true; onClicked: Todo.remove(job.task) } }
                Loader { active: job.edits; x: 42; y: 3; width: parent.width - 48; height: 46; sourceComponent: Line { what: "edit" } }
            }
        }
        Rectangle { x: 92; y: 1240; width: 488; height: 3; color: Kit.C.red2 }
        Word { readonly property int below: root.later.length - Math.round((list.contentY + list.height) / 52); visible: below > 0; end: 580; base: 1246; s: root.paper; color: root.paper.muted; font.pixelSize: 14; text: below + " more below"; Rectangle { z: -1; anchors { fill: parent; margins: -4 } color: "#e9e5df" } }
        Chip { x: 92; y: 1254; part: "n"; fill: board.part === "n" ? root.s.acc : "#171415"; ink: board.part === "n" ? root.s.onRed : "#fdfcf8" }
        Word { x: 132; base: 1275; s: root.paper; font { pixelSize: 19; bold: true } text: "note" }
        Flickable {
            id: leaf
            x: 198; y: 1254; width: 386; height: 116
            clip: true
            contentHeight: Math.max(height, note.implicitHeight)
            boundsBehavior: Flickable.StopAtBounds
            BoardText {
                id: note
                board: root.desk
                width: leaf.width; height: leaf.contentHeight
                color: root.paper.fg; selectionColor: root.s.acc
                font { family: root.s.mono; pixelSize: 18 }
                onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                cursorDelegate: Rectangle { visible: note.writes; width: 3; color: Kit.C.red }
            }
            Word { visible: !note.text && !note.writes; s: root.paper; color: root.paper.muted; font.pixelSize: 18; text: "write something down" }
        }
        Word { visible: !!Memo.trouble; x: 92; base: 1366; s: root.paper; color: Kit.C.red2; font { pixelSize: 14; bold: true } text: Memo.trouble }

        // ---- the song, and how loud everything is: as far as its sword is drawn
        Slab { x: 652; y: 814; width: 1010; height: 576; cut: true }
        Sleeve { x: 690; y: 850; width: 178; height: 178; s: root.s }
        Big { x: 900; base: 890; width: 500; s: root.s; font.pixelSize: 44; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; text: root.player ? Media.title : "silence" }
        Word { x: 900; base: 924; width: 500; color: root.s.sub; font.pixelSize: 20; text: root.player ? Media.artist || "unknown artist" : "play a song to see it here" }
        Tones { visible: !Lyrics.line; x: 900; y: 950; width: 440; tall: 64; levels: Media.wave.filter((_, i) => i % 2 === 0); s: root.s }
        Big { visible: !!Lyrics.line; x: 900; base: 976; width: 700; s: root.s; color: root.s.accText; font.pixelSize: 29; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 19; text: Lyrics.line }
        Big { visible: !!Lyrics.line; x: 900; base: 1014; width: 700; s: root.s; color: root.s.sub; font.pixelSize: 29; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 19; text: Lyrics.next }
        Btn {
            readonly property var all: Mpris.players.values
            visible: all.length > 1
            x: 1420; y: 850; width: 190; height: 46; s: root.s
            text: Notifs.clean(root.player?.identity ?? "", 12).toLowerCase() + " ›"
            onClicked: Media.chosen = all[(all.indexOf(root.player) + 1) % all.length].dbusName
        }
        Rope { visible: !!root.player; x: 694; y: 1056; width: 650; s: root.s }
        Word { visible: !!root.player; x: 694; base: 1108; color: root.s.sub; text: Media.time }
        Btn { x: 1372; y: 1042; width: 58; height: 48; s: root.s; sign: "prev"; opacity: Media.canPrevious ? 1 : 0.35; onClicked: Media.previous() }
        Btn { x: 1438; y: 1042; width: 112; height: 48; s: root.s; on: true; opacity: root.player ? 1 : 0.35; sign: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
        Btn { x: 1558; y: 1042; width: 58; height: 48; s: root.s; sign: "next"; opacity: Media.canNext ? 1 : 0.35; onClicked: Media.next() }
        Chip { x: 688; y: 1132; part: "v" }
        Word { x: 730; base: 1153; color: root.s.sub; font.pixelSize: 17; text: "how far a sword is drawn is how loud it is" }
        Word { end: 1616; base: 1153; width: Math.min(implicitWidth, 360); font { pixelSize: 17; bold: true } color: out.containsMouse ? root.s.accText : root.s.fg; text: Audio.name(Audio.speaker).toLowerCase() + (Audio.speakers.length > 1 ? " ›" : ""); MouseArea { id: out; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: board.output() } }
        Repeater {
            model: Math.min(4, board.voices.length)
            Item {
                id: sword
                required property int index
                readonly property int first: board.part === "v" ? 4 * Math.floor(board.at / 4) : 0
                readonly property var voice: board.voices[first + index] ?? null
                readonly property bool mine: board.part === "v" && board.at === first + index
                visible: !!voice
                x: index % 2 ? 1178 : 682; y: 1172 + (index >> 1) * 100; width: 440; height: 96
                Lean { visible: sword.mine; anchors.fill: parent; by: 10; fill: root.s.over; edge: root.s.gold }
                Word { x: 10; base: 24; width: 320; font { pixelSize: 19; bold: true } text: sword.voice?.name ?? "" }
                Word { end: 430; base: 24; color: sword.voice?.muted ? root.s.muted : root.s.fg; font { pixelSize: 19; bold: true } text: sword.voice?.muted ? "muted" : Math.round(100 * (sword.voice?.volume ?? 0)) + " %"; MouseArea { anchors { fill: parent; margins: -10 } onClicked: board.mute(sword.voice) } }
                Draw {
                    x: 0; y: 30; width: 440; height: 66; pad: 4
                    on: [Math.round(100 * (sword.voice?.volume ?? 0)), sword.voice?.muted ?? false]
                    draw: c => { c.translate(92, 34); c.scale(.56, .56); Sword.sword(c, Sword.arc(0, 0, 0, 40000), 296, Math.min(100, 100 * (sword.voice?.volume ?? 0)), sword.voice?.muted ?? false) }
                }
                MouseArea {
                    y: 32; width: parent.width; height: 62
                    function go(x) { board.loud(sword.voice, (x - 94) / 166) }
                    onPressed: event => { board.goTo("v"); board.at = sword.first + sword.index; go(event.x) }
                    onPositionChanged: event => go(event.x)
                    onWheel: event => board.loud(sword.voice, sword.voice.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                }
            }
        }

        Word { visible: board.voices.length < 2; x: 1190; base: 1196; color: root.s.muted; text: "nothing else plays" }

        // ---- the machine, and who keeps it busy
        Slab { x: 1698; y: 814; width: 800; height: 576 }
        Spirit { id: spirit; x: 1690; y: 806; scale: 0.38; transformOrigin: Item.TopLeft }
        Word { mid: 1776; base: 982; color: spirit.mood === "calm" ? root.s.sea : spirit.mood === "awake" ? root.s.fg : root.s.accText; font.bold: true; text: spirit.mood }
        Repeater {
            id: machine
            function percent(load, heat) { return isNaN(load) ? "not known" : Math.round(load) + " %" + (isNaN(heat) ? "" : "  " + Math.round(heat) + "°") }
            readonly property var rows: [["cpu", percent(Stats.cpu, Stats.cpuHeat), Stats.cpu / 100], ["gpu", percent(Stats.gpu, Stats.gpuHeat), Stats.gpu / 100], ["memory", Stats.memory.toFixed(1) + " gb", Stats.memory / Math.max(1, Stats.memoryAll)]]
            model: 3
            Meter { required property int index; readonly property var one: machine.rows[index]; x: 1874; y: 840 + index * 50; width: 262; s: root.s; name: one[0]; says: one[1]; value: one[2] || 0; ink: value > 0.8 ? root.s.acc : root.s.sea }
        }
        Repeater {
            model: Math.min(2, Stats.disks.length)
            Meter {
                id: disk
                required property int index
                readonly property var one: Stats.disks[index] ?? { name: "", path: "/", used: 0, all: 1 }
                x: 2180; y: 840 + index * 50; width: 274; s: root.s
                name: one.name; says: Math.round(one.all - one.used) + " gb free"; value: one.used / one.all; ink: value > 0.9 ? root.s.acc : value > 0.65 ? root.s.gold : root.s.sea
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
            }
        }
        Word { x: 2180; base: 958; color: root.s.sub; text: Net.online ? `net ${Net.rate} mb/s, ${Net.up} up` : "no connection" }
        Chip { x: 1732; y: 1004; part: "p" }
        Big { x: 1776; base: 1034; s: root.s; text: "busiest programs" }
        Word { end: 2452; base: 1031; color: root.s.sub; font.pixelSize: 17; text: "x closes it, after a yes" }
        Repeater {
            model: board.programs.length
            Item {
                id: work
                required property int index
                readonly property var one: board.programs[index] ?? null
                readonly property bool mine: !!one && board.program === one || board.part === "p" && board.at === index
                visible: !!one
                x: 1729; y: 1052 + index * 62; width: 735; height: 54
                Lean { anchors.fill: parent; by: 5; fill: work.mine || over.containsMouse ? root.s.over : root.s.row; edge: work.mine ? root.s.gold : "transparent" }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                Emblem { x: 13; y: 6; width: 42; height: 42; s: root.s; app: work.one ?? { name: "", emblem: "", icon: "" } }
                Word { x: 73; base: 34; width: 112; font { pixelSize: 20; bold: true } fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13; text: work.one?.name ?? "" }
                Meter { x: 191; y: -3; width: 262; s: root.s; value: (work.one?.cpu ?? 0) / 100; ink: value > 0.5 ? root.s.acc : root.s.sea }
                Word { end: 533; base: 34; color: (work.one?.cpu ?? 0) > 50 ? root.s.accText : root.s.fg; font { pixelSize: 20; bold: true } text: Math.round(work.one?.cpu ?? 0) + " %" }
                Word { end: 649; base: 34; color: root.s.sub; font.pixelSize: 19; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                Sign { x: 687; y: 17; width: 20; height: 20; name: "x"; ink: cut.containsMouse ? root.s.accText : root.s.fg; MouseArea { id: cut; anchors { fill: parent; margins: -14 } hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } } }
            }
        }
        Word { visible: !board.programs.length; x: 1740; base: 1090; color: root.s.muted; text: "counting" }

        // ---- over everything: the question, away from what was clicked, and the keys
        Item {
            visible: !!board.question
            anchors.fill: parent; z: 10
            readonly property var q: board.question ?? { title: "", line: "", no: "", yes: "" }
            Rectangle { anchors.fill: parent; color: "#99080607"; MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.answer(false) } }
            Item {
                x: 980; y: 560; width: 600; height: 236
                Draw { anchors.fill: parent; pad: 40; on: root.s; draw: (c, w, h) => { Kit.claw(c, w + 20, h - 10, -26, h + 14, 34, 16); Kit.sheet(c, [[26, 0], [w, 0], [w, h - 30], [w - 26, h], [0, h], [0, 26]], root.s.sheet2, () => Kit.poly(c, [[0, 0], [w, 0], [w, 8], [0, 8]], Kit.C.red)) } }
                MouseArea { anchors.fill: parent }
                Big { x: 34; base: 78; width: 530; s: root.s; font.pixelSize: 46; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 26; text: parent.parent.q.title }
                Word { x: 34; base: 118; width: 530; color: root.s.sub; font.pixelSize: 17; text: parent.parent.q.line }
                Row {
                    x: 30; y: 158; spacing: 12
                    Btn { s: root.s; height: 48; on: !board.sure; text: parent.parent.parent.q.no; onClicked: board.answer(false) }
                    Btn { s: root.s; height: 48; on: board.sure; text: parent.parent.parent.q.yes; onClicked: board.answer(true) }
                }
            }
        }
        Item {
            visible: board.help
            anchors.fill: parent; z: 11
            Rectangle { anchors.fill: parent; color: "#b3080607"; MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.help = false } }
            Item {
                x: 760; y: 420; width: 1040; height: 600
                Slab { anchors.fill: parent; cut: true }
                Big { x: 60; base: 84; s: root.s; font.pixelSize: 46; text: "keys" }
                Word { end: 980; base: 80; color: root.s.muted; text: "any key closes this" }
                Repeater {
                    model: board.keys
                    Item {
                        id: line
                        required property var modelData
                        required property int index
                        x: 60 + 470 * (index >> 3); y: 124 + 54 * (index & 7)
                        Key { s: root.s; text: line.modelData[0] }
                        Word { x: 130; base: 21; font.pixelSize: 18; text: line.modelData[1] }
                    }
                }
            }
        }
    }
}
