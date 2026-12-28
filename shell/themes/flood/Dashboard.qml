import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: windows around the figure of the picture. They sleep; the one that has the keys burns and looks at you, and the
// letter with a line under it in a title is its key.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property bool tall: screen.height > screen.width
    readonly property var page: tall ? [1440, 2560] : [2560, 1440]
    readonly property real unit: Math.min(screen.height / page[1], screen.width / page[0])
    readonly property real edge: Math.min(screen.height / 1440, screen.width / 2000)      // the unit of the two panels
    readonly property real wide: screen.width / unit
    readonly property real rise: (screen.height / unit - page[1]) / 2      // the room above and below on a screen that is less wide
    readonly property var desk: board          // inside a component `board: board` would mean itself
    readonly property var about: t.hung[Look.light ? "light" : "dark"]
    readonly property string own: t.dir.split("/").slice(-2)[0]      // the name of this folder, and of the one with its pictures
    readonly property string file: { const hung = Look.picture(own); return t.pictures[decodeURIComponent(hung).split("/").pop()] || !hung ? Themes.pictures + own + "/" + encodeURIComponent(about.file) : hung }      // as in Desktop.qml
    // Three columns of windows and a free one for the figure of the picture.
    readonly property int mid: about.mid ?? 1280
    readonly property bool early: mid < 1250
    readonly property var xs: early ? [24, 1272, 1896, 648] : [24, 648, 1896, 1272]
    // Where each stands. Upright there are two columns, and the free place is above them.
    readonly property var at: tall ? { todo: [72, 400], focus: [72, 956], note: [72, 1198], keys: [72, 1456], machine: [72, 1768], loud: [72, 2072], news: [72, 2352],
            days: [768, 400], sky: [768, 948], song: [768, 1438], work: [728, 1770], shots: [728, 2108] }
        : { todo: [xs[0], 16], focus: [xs[0], 572], note: [xs[0], 814], keys: [xs[0], 1072], days: [xs[1], 16], sky: [xs[1], 564], song: [xs[1], 1054],
            machine: [xs[2], 16], work: [xs[2], 320], loud: [xs[2], 658], shots: [xs[2], 938], news: [xs[2], 1202] }
    property real openedAt: Date.now()

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    function same(a, b) { return board.iso(a) === board.iso(b) }
    // The sign of the weather.
    function sky(code) { return code < 3 ? "sun" : code < 4 ? "cloud" : code < 50 ? "wind" : code < 70 || code > 79 && code < 83 ? "drop" : code < 90 ? "snow" : "bolt" }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: 64 * edge
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    component Card: Win {
        id: card
        property string key
        signal chosen
        t: root.t; c: root.c
        active: !!key && board.part === key
        lively: Look.motion === "full" && !Busy.on
        under: !!key
        eyes: !!key || buttons.length > 0
        onChosen: board.goTo(key)
        MouseArea { parent: card; z: -1; anchors.fill: parent; onClicked: if (card.key) card.chosen() }
    }
    component Entry: Field {       // a field to write in
        id: entry
        property string what
        c: root.c
        hot: true
        height: 52
        BoardField {
            anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
            board: root.desk; what: entry.what
            verticalAlignment: TextInput.AlignVCenter
            color: root.c.fg; selectionColor: root.c.lit; selectedTextColor: root.c.litFg
            font { family: root.t.fonts.text; pixelSize: 26; weight: Font.Bold }
            cursorDelegate: Item { Rectangle { x: 1; y: 5; width: 4; height: 30; color: root.c.steps ? root.c.acc : root.c.hot } }
        }
    }

    FocusScope {
        id: face
        x: (root.wide - root.page[0]) / 2 * root.unit
        y: root.rise * root.unit
        width: root.page[0]; height: root.page[1]
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        Item {
            x: -(root.wide - root.page[0]) / 2; y: -root.rise
            width: root.wide; height: root.page[1] + 2 * root.rise
            Rectangle { anchors.fill: parent; color: root.c.ink }
            Item {
                anchors.fill: parent
                clip: true
                Image {       // cut as on the desktop (Desktop.qml); a figure that stands elsewhere is brought into the free column
                    readonly property real part: root.mid / 2560
                    readonly property real aim: root.tall ? root.wide / 2 : (root.wide - 2560) / 2 + root.xs[3] + 300
                    readonly property real fills: Math.max(parent.width / Math.max(1, implicitWidth), parent.height / Math.max(1, implicitHeight))
                    readonly property real needs: Math.max(aim / part, (parent.width - aim) / (1 - part)) / Math.max(1, implicitWidth)
                    readonly property real grown: needs > 1.06 * fills ? needs : fills
                    width: implicitWidth * grown; height: implicitHeight * grown
                    x: Math.round(Math.max(parent.width - width, Math.min(0, aim - width * part)))
                    y: Math.round(Math.max(parent.height - height, Math.min(0, parent.height * 0.45 - height * (root.about.eye ?? 0.45))))
                    source: root.file; sourceSize.width: Math.max(root.screen.width, root.screen.height * 16 / 9); asynchronous: true
                }
            }
            MouseArea { anchors.fill: parent; onClicked: board.stop() }
        }

        // ==== what is to do
        Card {
            key: "t"
            x: root.at.todo[0]; y: root.at.todo[1]; width: 600; height: 528
            title: "to do"
            buttons: [["plus", () => board.write()]]
            onChosen: board.write()
            Field {
                visible: board.typing !== "new"
                c: root.c
                x: 16; y: 12; width: 552; height: 52
                Say { t: root.t; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "fri 18:00 call home"; color: root.c.muted }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
            }
            Entry { visible: board.typing === "new"; x: 16; y: 12; width: 552; what: "new" }
            Say { visible: board.typing === "new" && board.meaning; t: root.t; size: 24; x: 26; y: 68; width: 530; text: "for " + board.meaning; color: root.c.hot }
            ListView {
                id: list
                y: board.typing === "new" && board.meaning ? 106 : 74
                x: 8; width: 568; height: 452 - y
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: board.tasks.length          // a number: the list stays where it is when one changes
                readonly property int at: board.tasks.indexOf(board.task)
                onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                delegate: Item {
                    id: row
                    required property int index
                    readonly property var task: board.tasks[index] ?? null
                    readonly property bool done: task?.done ?? false
                    readonly property bool mine: !!task && board.task === task
                    readonly property bool edits: board.typing === "edit" && board.edited === task
                    readonly property bool soon: !!task?.when && !done && (root.same(task.when, board.now) || Todo.late(task))
                    readonly property bool picked: board.part === "d" && !!task?.when && root.same(task.when, board.day)
                    readonly property color ink: mine ? root.c.litFg : done ? root.c.muted : root.c.fg
                    width: ListView.view.width; height: 54
                    Sheet { visible: row.mine || over.hovered || row.picked; anchors.fill: parent; fill: row.mine ? root.c.lit : root.c.ghost; seed: 8 }
                    HoverHandler { id: over }
                    Check { c: root.c; ink: row.mine ? root.c.litFg : root.c.muted; x: 10; anchors.verticalCenter: parent.verticalCenter; on: row.done || tick.containsMouse; MouseArea { id: tick; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: row.done ? Todo.untick(row.task) : Todo.tick(row.task) } }
                    Say { id: due; visible: !row.edits; t: root.t; size: 24; anchors { right: parent.right; rightMargin: over.hovered ? 48 : 12; verticalCenter: parent.verticalCenter } text: row.done ? "done" : (Todo.late(row.task) ? "late " : "") + board.when(row.task); color: row.mine ? root.c.litFg : row.soon ? root.c.hot : root.c.muted }
                    Say { visible: !row.edits; t: root.t; x: 56; anchors.verticalCenter: parent.verticalCenter; width: due.x - x - 14; text: row.task?.what ?? ""; color: row.ink; font.strikeout: row.done; MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.edit(row.task) } }
                    Sign { visible: over.hovered && !row.edits; x: parent.width - 38; anchors.verticalCenter: parent.verticalCenter; size: 24; thick: 3; name: "x"; ink: row.ink; MouseArea { anchors { fill: parent; margins: -10 } onClicked: Todo.remove(row.task) } }
                    Loader { active: row.edits; x: 48; y: 1; sourceComponent: Entry { width: 516; what: "edit" } }
                }
            }
            Say { visible: !board.tasks.length; t: root.t; x: 26; y: list.y + 8; text: "nothing to do. t writes one"; color: root.c.muted }
        }

        // ---- time for one of them
        Card {
            key: "f"
            x: root.at.focus[0]; y: root.at.focus[1]; width: 600; height: 214
            title: "focus"
            onChosen: { board.goTo("f"); Pomodoro.toggle() }
            Big { t: root.t; size: 56; x: 18; y: 2; text: Pomodoro.time; color: root.c.fg }
            Level { c: root.c; high: false; x: 262; y: 38; width: 304; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }
            Say { t: root.t; x: 20; y: 92; width: go.x - 34; text: Pomodoro.task?.what ?? (Pomodoro.begun ? Pomodoro.about : Todo.next?.what ?? Pomodoro.today + " today"); color: root.c.muted }
            Row {
                id: go
                anchors { right: parent.right; rightMargin: 18 }
                y: 80
                spacing: 10
                Press { visible: Pomodoro.begun; t: root.t; c: root.c; height: 54; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                Press { t: root.t; c: root.c; height: 54; width: 150; sign: Pomodoro.running ? "pause" : "play"; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && Todo.next ? Pomodoro.on(Todo.next) : Pomodoro.toggle() }
            }
        }

        // ---- the note
        Card {
            key: "n"
            x: root.at.note[0]; y: root.at.note[1]; width: 600; height: 230
            title: "note"
            onChosen: board.note()
            Flickable {
                id: leaf
                x: 20; y: 10; width: 548; height: 144
                clip: true
                contentHeight: Math.max(height, note.implicitHeight)
                boundsBehavior: Flickable.StopAtBounds
                BoardText {
                    id: note
                    board: root.desk
                    width: leaf.width; height: leaf.contentHeight
                    color: root.c.fg; selectionColor: root.c.lit; selectedTextColor: root.c.litFg
                    font { family: root.t.fonts.text; pixelSize: 26; weight: Font.Bold }
                    onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                    cursorDelegate: Item { Rectangle { visible: note.writes; x: 1; y: 3; width: 4; height: 30; color: root.c.steps ? root.c.acc : root.c.hot } }
                }
            }
            Say { visible: Memo.trouble || !Memo.text && board.typing !== "note"; t: root.t; x: 20; y: 10; width: 540; text: Memo.trouble || "nothing written yet"; color: Memo.trouble ? root.c.hot : root.c.muted }
        }

        // ---- the eight switches, each with its number
        Card {
            x: root.at.keys[0]; y: root.at.keys[1]; width: 600; height: 284
            title: "switches"
            Repeater {
                model: 8
                Tile {
                    id: key
                    required property int index
                    readonly property var one: board.switches[index]
                    t: root.t; c: root.c
                    on: one.on; usable: one.here
                    sign: ({ wifi: "net", bluetooth: "bt", vpn: "shield", quiet: "bell", night: "moon", light: "sun", awake: "eye", power: "bolt" })[one.name]
                    text: ({ night: "night", light: "day look", power: key.one.here ? key.one.detail : "power" })[one.name] ?? one.label
                    tint: root.t.tints[({ wifi: 0, bluetooth: 1, vpn: 4, quiet: 2, night: 3, light: 4, awake: 5, power: 0 })[one.name]]
                    turn: [-0.7, 0.5, -0.4, 0.6, 0.5, -0.6, 0.4, -0.5][index]
                    x: 16 + index % 4 * 140; y: 8 + (index >> 2) * 104; width: 132; height: 98
                    onClicked: one.press()
                    onMore: one.more()
                    Say { t: root.t; size: 18; x: 9; y: 3; text: key.index + 1; color: key.word }
                }
            }
        }

        // ==== the month
        Card {
            id: days
            key: "d"
            x: root.at.days[0]; y: root.at.days[1]; width: 600; height: 520
            title: "days"
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(by && root.same(new Date(to.getFullYear(), to.getMonth(), board.now.getDate()), board.now) ? new Date() : to) }
            Repeater { model: [-1, 1]; Press { required property int modelData; t: root.t; c: root.c; x: modelData < 0 ? 474 : 526; y: 8; width: 44; height: 44; sign: modelData < 0 ? "left" : "right"; onClicked: days.turn(modelData) } }
            Big { id: moon; t: root.t; size: 30; x: 20; y: 6; text: Qt.locale("en").toString(board.day, board.day.getFullYear() === board.now.getFullYear() ? "MMMM" : "MMMM yyyy").toLowerCase(); color: root.c.fg }
            Say { visible: board.day.getMonth() === board.now.getMonth() && board.day.getFullYear() === board.now.getFullYear(); t: root.t; size: 24; anchors { left: moon.right; leftMargin: 16; baseline: moon.baseline } text: "week " + board.week; color: root.c.muted }
            Repeater { model: Settings.weekdays; Say { required property string modelData; required property int index; t: root.t; size: 24; x: 12 + index * 80; width: 80; y: 60; horizontalAlignment: Text.AlignHCenter; text: modelData; color: root.c.muted } }
            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    readonly property color ink: one.marked ? root.c.onTab : one.today ? root.c.litFg : one.tasks ? root.c.hot : one.inside ? root.c.fg : root.c.muted
                    x: 12 + index % 7 * 80; y: 98 + Math.floor(index / 7) * 50; width: 80; height: 50
                    Sheet { visible: cell.one.marked || cell.one.today || cell.one.picked || near.containsMouse; anchors { fill: parent; margins: 2 } off: 1; seed: 4; fill: cell.one.marked ? root.c.tab : cell.one.today ? root.c.lit : root.c.ghost; ink: cell.one.marked ? root.c.ink : root.c.rim; thick: cell.one.picked || cell.one.marked && root.c.steps ? 4 : 0 }
                    Big { visible: cell.one.today; t: root.t; size: 26; anchors.centerIn: parent; text: cell.one.date.getDate(); color: cell.ink }
                    Say { visible: !cell.one.today; t: root.t; anchors.centerIn: parent; text: cell.one.date.getDate(); color: cell.ink }
                    Rectangle { visible: cell.one.tasks > 0; anchors.horizontalCenter: parent.horizontalCenter; y: 40; width: 18; height: 4; color: cell.ink }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                }
            }
            Say { visible: board.typing !== "day"; t: root.t; size: 24; x: 20; y: 406; width: 548; color: root.c.muted
                text: board.part !== "d" ? "click a day twice to write" : Settings.date(board.day, "ddd d MMM").toLowerCase() + ": " + (board.on(board.day).filter(task => !task.done).map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || "free") }
            Entry { visible: board.typing === "day"; x: 16; y: 398; width: 552; height: 50; what: "day" }
        }

        // ---- the sky, by the hour and by the day
        Card {
            x: root.at.sky[0]; y: root.at.sky[1]; width: 600; height: 462
            z: town.open ? 1 : 0
            title: "weather"
            Big { id: degrees; t: root.t; size: 68; x: 18; y: 0; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" : "?"; color: root.c.fg }
            Say { t: root.t; x: degrees.x + degrees.width + 18; y: 12; width: 564 - x; text: Weather.now ? Weather.name(Weather.now.current.weather_code) + (Weather.feels ? ", feels " + Weather.feels : "") : Weather.place ? "no answer yet" : "no place yet"; color: root.c.fg }
            Say { t: root.t; size: 24; x: 20; y: 102; width: 548; text: !Weather.now ? "" : Weather.rainWords || "it stays dry"; color: Weather.rainWords ? root.c.acc : root.c.muted }
            component Row6: Item {
                id: row6
                property var list: []
                property bool both: false
                x: 8; width: 568; height: 118
                Sheet { x: 12; width: 544; height: 4; off: 0.8; seed: 2; fill: root.c.line }
                Repeater {
                    model: row6.list.length
                    Item {
                        id: hour
                        required property int index
                        readonly property var one: row6.list[index] ?? row6.list[0]
                        readonly property string sign: root.sky(one.code)
                        x: Math.round(index * 568 / row6.list.length); width: Math.round(568 / row6.list.length); height: 118
                        Say { t: root.t; size: 23; y: 8; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone; text: hour.one.at; color: root.c.muted }
                        Sign { anchors.horizontalCenter: parent.horizontalCenter; y: 44; size: 34; name: hour.sign; ink: hour.sign === "sun" && !root.c.steps ? root.c.hot : root.c.acc }
                        Say { t: root.t; size: 25; y: 80; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone; text: hour.one.warm + (row6.both && hour.one.cold ? " " + hour.one.cold : ""); color: root.c.fg }
                    }
                }
                Say { visible: !row6.list.length; t: root.t; x: 12; y: 16; text: "not known"; color: root.c.muted }
            }
            Row6 { y: 144; list: Weather.hours }
            Row6 { y: 268; list: Weather.days; both: true }
            Town { id: town; x: degrees.x + degrees.width + 18; y: 48; width: 564 - x; size: 26; t: root.t; family: root.t.fonts.text; ink: root.c.muted; accent: root.c.hot }
        }

        // ---- the song
        Card {
            x: root.at.song[0]; y: root.at.song[1]; width: 600; height: 304
            title: "music"
            buttons: Mpris.players.values.length > 1 ? [["again", () => { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(Media.player) + 1) % all.length].dbusName }]] : []
            Sheet { x: 18; y: 12; width: 100; height: 100; seed: 14; fill: root.c.ghost }
            Sign { visible: cover.status !== Image.Ready; x: 44; y: 38; size: 48; name: "tape"; ink: root.c.acc }
            Image { id: cover; x: 21; y: 15; width: 94; height: 94; source: Media.cover; sourceSize: Qt.size(188, 188); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            Say { t: root.t; size: 28; x: 136; y: 8; width: 430; text: Media.player ? Media.title : "nothing plays"; color: root.c.fg }
            Say { t: root.t; x: 136; y: 64; width: 236; text: Media.player ? Media.artist || Media.time : "start a player"; color: root.c.muted }
            Row {
                anchors { right: parent.right; rightMargin: 18 }
                y: 58
                spacing: 6
                Press { t: root.t; c: root.c; width: 56; height: 54; sign: "prev"; usable: Media.canPrevious; onClicked: Media.previous() }
                Press { t: root.t; c: root.c; width: 56; height: 54; sign: Media.playing ? "pause" : "play"; usable: !!Media.player; onClicked: Media.toggle() }
                Press { t: root.t; c: root.c; width: 56; height: 54; sign: "next"; usable: Media.canNext; onClicked: Media.next() }
            }
            Seek { c: root.c; x: 18; y: 128; width: 548 }
            Item {
                id: below
                readonly property bool sung: Lyrics.here || !!Lyrics.line
                x: 18; y: 150; width: 548; height: 82
                Say { visible: below.sung; t: root.t; y: 2; width: 548; text: Lyrics.line || "…"; color: root.c.fg }
                Say { visible: below.sung; t: root.t; size: 24; y: 42; width: 548; text: Lyrics.next; color: root.c.muted }
                Repeater {      // how loud it was
                    model: below.sung ? 0 : 24
                    Rectangle { required property int index; readonly property real loud: Math.min(1, Media.peaks[index] ?? 0); x: 23 * index; y: 76 - height; width: 17; height: 4 + 64 * loud; color: loud > 0.7 ? root.c.hot : root.c.acc }
                }
            }
        }

        // ==== the machine: the busier, the higher it burns
        Card {
            x: root.at.machine[0]; y: root.at.machine[1]; width: 640; height: 276
            title: "machine"
            Repeater {
                id: machine
                function load(name, load, heat) { return { name, value: load / 100 || 0, says: isNaN(load) ? "?" : Math.round(load) + "%", more: isNaN(heat) ? "" : Math.round(heat) + "°" } }
                readonly property var rows: [load("cpu", Stats.cpu, Stats.cpuHeat), load("gpu", Stats.gpu, Stats.gpuHeat), { name: "memory", value: Stats.memory / Math.max(1, Stats.memoryAll), says: Stats.memory.toFixed(1), more: `of ${Math.round(Stats.memoryAll)} gb` },
                    ...Stats.disks.slice(0, 2).map(disk => ({ name: disk.path === "/" ? "disk" : disk.name, value: disk.used / disk.all, says: Math.round(100 * disk.used / disk.all) + "%", more: Math.round(disk.all - disk.used) + " gb free", path: disk.path }))]
                model: rows.length
                Item {
                    id: meter
                    required property int index
                    readonly property var one: machine.rows[index] ?? machine.rows[0]
                    readonly property real each: 608 / machine.rows.length
                    x: 8 + index * each; y: 0; width: each; height: 206
                    Sheet { visible: open.containsMouse; anchors { fill: parent; margins: 2 } fill: root.c.ghost; seed: 6 }
                    Flame { c: Object.assign({}, root.c, root.c.steps ? {} : { ink: root.c.flame }); anchors.horizontalCenter: parent.horizontalCenter; y: 4; width: 74; height: 98; value: meter.one.value }
                    Big { t: root.t; size: 28; y: 102; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: meter.one.says; color: root.c.fg }
                    Say { t: root.t; size: 23; y: 141; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: meter.one.name; color: root.c.fg }
                    Say { t: root.t; size: 20; y: 172; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: meter.one.more; color: root.c.muted }
                    MouseArea { id: open; anchors.fill: parent; enabled: !!meter.one.path; hoverEnabled: enabled; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", meter.one.path]) } }
                }
            }
        }

        // ---- what keeps it busy
        Card {
            key: "p"
            x: root.at.work[0]; y: root.at.work[1]; width: 640; height: 310
            title: "programs"
            Say { visible: !board.programs.length; t: root.t; x: 20; y: 12; text: "counting"; color: root.c.muted }
            Repeater {
                model: Math.min(5, board.programs.length)
                Item {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    readonly property bool mine: board.part === "p" && board.at === index
                    readonly property color ink: mine ? root.c.litFg : root.c.fg
                    x: 8; y: 4 + index * 47; width: 608; height: 47
                    Sheet { visible: work.mine || over.containsMouse; anchors.fill: parent; fill: work.mine ? root.c.lit : root.c.ghost; seed: 8 }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    AppSign { t: root.t; ink: work.mine ? root.c.litFg : root.c.acc; x: 12; anchors.verticalCenter: parent.verticalCenter; size: 32; app: work.one ?? ({}) }
                    Say { t: root.t; x: 58; anchors.verticalCenter: parent.verticalCenter; width: 290; text: work.one?.name ?? ""; color: work.ink }
                    Say { t: root.t; anchors { right: parent.right; rightMargin: 166; verticalCenter: parent.verticalCenter } text: Math.round(work.one?.cpu ?? 0) + "%"; color: work.ink }
                    Say { t: root.t; size: 24; anchors { right: parent.right; rightMargin: 56; verticalCenter: parent.verticalCenter } text: (work.one?.memory ?? 0).toFixed(1) + " gb"; color: work.mine ? root.c.litFg : root.c.muted }
                    Sign { x: 570; anchors.verticalCenter: parent.verticalCenter; size: 24; thick: 3; name: "x"; ink: cut.containsMouse && !work.mine ? root.c.hot : work.ink; MouseArea { id: cut; anchors { fill: parent; margins: -11 } hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } } }
                }
            }
        }

        // ---- how loud each is
        Card {
            key: "v"
            x: root.at.loud[0]; y: root.at.loud[1]; width: 640; height: 252
            title: "volume"
            buttons: Audio.speakers.length > 1 ? [["phones", () => board.output()]] : []
            Repeater {
                model: Math.min(4, board.voices.length)
                Item {
                    id: voice
                    required property int index
                    readonly property int place: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                    readonly property var one: board.voices[place] ?? null
                    readonly property bool mine: board.part === "v" && board.at === place
                    visible: !!one
                    x: 8; y: index * 45; width: 608; height: 45
                    Sheet { visible: voice.mine; anchors.fill: parent; fill: root.c.ghost; seed: 8 }
                    Say { t: root.t; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 184; text: voice.one?.name ?? ""; color: root.c.fg }
                    Track { x: 190; y: -14; width: 330; t: root.t; c: root.c; dim: voice.one?.muted ?? false; value: voice.one?.volume ?? 0; onMoved: value => { board.goTo("v"); board.at = voice.place; board.loud(voice.one, value) } }
                    Big { t: root.t; size: 25; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: voice.one?.muted ? "off" : Math.round(100 * (voice.one?.volume ?? 0)); color: voice.one?.muted ? root.c.muted : root.c.fg; MouseArea { anchors { fill: parent; margins: -6 } onClicked: board.mute(voice.one) } }
                }
            }
        }

        // ---- the last pictures
        Card {
            key: "s"
            x: root.at.shots[0]; y: root.at.shots[1]; width: 640; height: 236
            title: "screenshots"
            buttons: [["folder", () => Shots.show()]]
            Say { visible: !board.shots.length; t: root.t; x: 20; y: 12; text: "no pictures yet"; color: root.c.muted }
            Repeater {
                model: Math.min(3, board.shots.length)
                Item {
                    id: photo
                    required property int index
                    readonly property int place: (board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0) + index
                    readonly property var one: board.shots[place] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: 16 + index * 202; y: 8; width: 190; height: 112
                    Sheet { anchors.fill: parent; seed: 40 + photo.index; fill: photo.mine ? root.c.tab : root.c.line; ink: root.c.ink; thick: photo.mine && root.c.steps ? 4 : 0 }
                    Image { anchors { fill: parent; margins: photo.mine ? 7 : 3 } source: photo.one?.url ?? ""; sourceSize.width: 380; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.place } onDoubleClicked: board.run() }
                }
            }
            Say { t: root.t; size: 24; x: 18; y: 126; width: 588; text: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "newest " + board.shots[0].when : ""); color: root.c.muted }
        }

        // ---- the updates
        Card {
            key: "u"
            x: root.at.news[0]; y: root.at.news[1]; width: 640; height: 132
            title: "updates"
            Say { t: root.t; x: 20; y: 11; width: Updates.list.length ? 430 : 588; color: root.c.fg
                text: Updates.busy ? "looking" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "not known" : !Updates.list.length ? "nothing new" : Updates.list.length + (Updates.list.length === 1 ? " waits" : " wait") + (Updates.restart ? ", then a restart" : "")
                MouseArea { anchors.fill: parent; enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") } }
            Press { visible: Updates.list.length > 0; t: root.t; c: root.c; anchors { right: parent.right; rightMargin: 16 } y: 5; height: 50; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
        }

        // ==== in the free column: the way out, and the question
        Row {
            x: (root.tall ? 768 : root.xs[3]) + (600 - width) / 2; y: root.tall ? 2400 : 1284
            spacing: 14
            Press { t: root.t; c: root.c; sign: "key"; text: "keys"; onClicked: board.help = true }
            Press { t: root.t; c: root.c; sign: "x"; text: "close"; onClicked: root.leave() }
        }
        Win {
            id: really
            readonly property var q: board.question
            visible: !!q
            t: root.t; c: root.c
            active: true
            x: root.tall ? 420 : root.xs[3]; y: root.tall ? 60 : 900; width: 600; height: 344
            title: "really?"
            buttons: [["close", () => board.answer(false)]]
            MouseArea { anchors.fill: parent }
            Eye { c: root.c; r: 44; count: 4; seed: 6; x: 22; y: 22; socket: root.c.steps !== "" }
            Big { t: root.t; size: 28; x: 134; y: 16; width: 430; text: really.q?.title ?? ""; color: root.c.fg }
            Say { t: root.t; x: 134; y: 62; width: 430; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 35; lineHeightMode: Text.FixedHeight; text: really.q?.line ?? ""; color: root.c.fg }
            Row {
                anchors { right: parent.right; rightMargin: 20 }
                y: 172
                spacing: 12
                Press { t: root.t; c: root.c; main: !board.sure; text: board.question?.no ?? ""; onClicked: board.answer(false) }
                Press { t: root.t; c: root.c; main: board.sure; text: board.question?.yes ?? ""; onClicked: board.answer(true) }
            }
            Say { t: root.t; size: 22; x: 22; y: 236; width: 550; text: "arrows choose, enter does it"; color: root.c.muted }
        }

        // ---- the keys
        MouseArea { visible: board.help; x: -2000; y: -root.rise; width: 6560; height: root.page[1] + 2 * root.rise; hoverEnabled: true; onClicked: board.help = false }
        Win {
            visible: board.help
            t: root.t; c: root.c
            active: true
            x: (root.page[0] - width) / 2; y: (root.page[1] - height) / 2 - 20; width: 1040; height: 580
            title: "keys"
            buttons: [["close", () => board.help = false]]
            Repeater {
                model: board.keys
                Key { required property var modelData; required property int index; t: root.t; c: root.c; x: 28 + 500 * (index >> 3); y: 24 + 58 * (index & 7); cap: modelData[0]; label: modelData[1] }
            }
        }
    }
}
