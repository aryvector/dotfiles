import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: the desktop comes to the front with all its small windows open, and whoever is in the picture stays free. The
// letter with a line under it in a title is the key of that window; the one that has the keys is striped.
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
    readonly property var about: t.pictures[decodeURIComponent(Look.picture("coldboot")).split("/").pop()] ?? {}
    // Three columns of windows and a free one for the figure of the picture.
    readonly property int mid: about.mid ?? 1280
    readonly property bool early: mid < 1250
    readonly property var xs: early ? [24, 1272, 1896, 648] : [24, 648, 1896, 1272]
    // Where each stands. Upright there are two columns, and the free place is above them.
    readonly property var at: tall ? { todo: [72, 470], focus: [72, 1054], note: [72, 1274], keys: [72, 1534], machine: [72, 1810], loud: [72, 2104], news: [72, 2374],
            days: [768, 470], sky: [768, 1004], song: [768, 1484], work: [728, 1810], shots: [728, 2178] }
        : { todo: [xs[0], 64], focus: [xs[0], 648], note: [xs[0], 868], keys: [xs[0], 1128], days: [xs[1], 64], sky: [xs[1], 598], song: [xs[1], 1078],
            machine: [xs[2], 64], work: [xs[2], 358], loud: [xs[2], 726], shots: [xs[2], 996], news: [xs[2], 1252] }
    property real openedAt: Date.now()

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    function same(a, b) { return board.iso(a) === board.iso(b) }
    // The sign of the weather, and whether it is the sun.
    function sky(code) { return code < 3 ? "sun" : code < 4 ? "cloud" : code < 50 ? "fog" : code < 70 || code > 79 && code < 83 ? "rain" : code < 90 ? "snow" : "storm" }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: 46 * edge; bottom: 48 * edge }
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
        under: !!key
        onChosen: board.goTo(key)
        MouseArea { parent: card; z: -1; anchors.fill: parent; onClicked: if (card.key) card.chosen() }
    }
    component Entry: Field {       // a field to write in
        id: entry
        property string what
        c: root.c
        height: 46
        BoardField {
            anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
            board: root.desk; what: entry.what
            verticalAlignment: TextInput.AlignVCenter
            topPadding: -8
            color: root.c.fg; selectionColor: root.c.lit; selectedTextColor: root.c.litFg
            renderType: Text.NativeRendering
            font { family: root.t.fonts.mono; pixelSize: 32; hintingPreference: Font.PreferNoHinting }
            cursorDelegate: Item { Rectangle { x: 2; y: 6; width: 4; height: 30; color: root.c.hot } }
        }
    }

    FocusScope {
        id: face
        x: (root.wide - root.page[0]) / 2 * root.unit
        y: root.rise * root.unit - root.margins.top
        width: root.page[0]; height: root.page[1]
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        Item {
            x: -(root.wide - root.page[0]) / 2; y: -root.rise
            width: root.wide; height: root.page[1] + 2 * root.rise
            Rectangle { anchors.fill: parent; color: "#0b1440" }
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
                    y: Math.round(Math.max(parent.height - height, Math.min(0, parent.height * 0.36 - height * (root.about.eye ?? 0.36))))
                    source: Look.picture("coldboot"); sourceSize.width: Math.max(root.screen.width, root.screen.height * 16 / 9); asynchronous: true
                }
            }
            MouseArea { anchors.fill: parent; onClicked: board.stop() }
        }

        // ==== what is to do
        Card {
            key: "t"
            x: root.at.todo[0]; y: root.at.todo[1]; width: 600; height: 560
            title: "To do"
            buttons: [["plus", () => board.write()]]
            onChosen: board.write()
            Field {
                visible: board.typing !== "new"
                c: root.c
                x: 6; y: 8; width: 568; height: 46
                Mono { t: root.t; x: 10; y: 1; text: "fri 18:00 call home"; color: root.c.muted }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
            }
            Entry { visible: board.typing === "new"; x: 6; y: 8; width: 568; what: "new" }
            Mono { visible: board.typing === "new" && board.meaning; t: root.t; x: 18; y: 58; width: 540; text: "for " + board.meaning; color: root.c.hot }
            Field {
                id: sheet
                readonly property int above: board.typing === "new" && board.meaning ? 100 : 62
                c: root.c
                x: 6; y: above; width: 568; height: 494 - above
                ListView {
                    id: list
                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: board.tasks.length          // a number: the list stays where it is when one changes
                    readonly property int at: board.tasks.indexOf(board.task)
                    onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                    delegate: Rectangle {
                        id: row
                        required property int index
                        readonly property var task: board.tasks[index] ?? null
                        readonly property bool done: task?.done ?? false
                        readonly property bool mine: !!task && board.task === task
                        readonly property bool edits: board.typing === "edit" && board.edited === task
                        readonly property bool soon: !!task?.when && !done && (root.same(task.when, board.now) || Todo.late(task))
                        readonly property bool picked: board.part === "d" && !!task?.when && root.same(task.when, board.day)
                        readonly property color ink: mine ? root.c.litFg : done ? root.c.muted : root.c.fg
                        width: ListView.view.width; height: 46
                        color: mine ? root.c.lit : over.hovered || picked ? root.c.ghost : "transparent"
                        HoverHandler { id: over }
                        Check { c: row.mine ? Object.assign({}, root.c, { card: root.c.lit, edge: root.c.litFg }) : root.c; x: 10; y: 10; on: row.done || tick.containsMouse; MouseArea { id: tick; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: row.done ? Todo.untick(row.task) : Todo.tick(row.task) } }
                        Mono { id: due; visible: !row.edits; t: root.t; bold: row.soon; anchors { right: parent.right; rightMargin: over.hovered ? 44 : 10 } y: 3; text: row.done ? "done" : (Todo.late(row.task) ? "late " : "") + board.when(row.task); color: row.mine ? root.c.litFg : row.soon ? root.c.hot : root.c.muted }
                        Mono { visible: !row.edits; t: root.t; x: 46; y: 3; width: due.x - x - 14; text: row.task?.what ?? ""; color: row.ink; font.strikeout: row.done; MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.edit(row.task) } }
                        Sign { visible: over.hovered && !row.edits; x: parent.width - 30; y: 16; name: "close"; ink: row.ink; MouseArea { anchors { fill: parent; margins: -12 } onClicked: Todo.remove(row.task) } }
                        Loader { active: row.edits; x: 40; sourceComponent: Entry { width: 516; what: "edit" } }
                    }
                }
                Mono { visible: !board.tasks.length; t: root.t; x: 10; y: 4; text: "nothing to do. t writes one"; color: root.c.muted }
            }
        }

        // ---- time for one of them
        Card {
            key: "f"
            x: root.at.focus[0]; y: root.at.focus[1]; width: 600; height: 196
            title: "Focus"
            onChosen: { board.goTo("f"); Pomodoro.toggle() }
            Mono { t: root.t; size: 64; x: 12; y: 8; text: Pomodoro.time; color: root.c.fg }
            Level { c: root.c; high: false; x: 196; y: 20; width: 372; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }
            Mono { t: root.t; x: 198; y: 44; width: 370; text: Pomodoro.task?.what ?? (Pomodoro.begun ? Pomodoro.about : Todo.next?.what ?? Pomodoro.today + " today"); color: root.c.muted }
            Row {
                anchors { right: parent.right; rightMargin: 12 }
                y: 82
                spacing: 8
                Press { visible: Pomodoro.begun; t: root.t; c: root.c; height: 48; text: Pomodoro.task ? "Finish" : "Reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                Press { t: root.t; c: root.c; height: 48; width: 180; art: Pomodoro.running ? "s-pause" : "s-play"; text: Pomodoro.running ? "Pause" : Pomodoro.begun ? "Go on" : "Start"; onClicked: !Pomodoro.begun && Todo.next ? Pomodoro.on(Todo.next) : Pomodoro.toggle() }
            }
        }

        // ---- the note
        Card {
            key: "n"
            x: root.at.note[0]; y: root.at.note[1]; width: 600; height: 236
            title: "Note"
            onChosen: board.note()
            Field {
                c: root.c
                x: 6; y: 8; width: 568; height: 160
                Flickable {
                    id: leaf
                    anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: leaf.width; height: leaf.contentHeight
                        topPadding: -6
                        color: root.c.fg; selectionColor: root.c.lit; selectedTextColor: root.c.litFg
                        renderType: Text.NativeRendering
                        font { family: root.t.fonts.mono; pixelSize: 32; hintingPreference: Font.PreferNoHinting }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Item { Rectangle { visible: note.writes; x: 2; y: 8; width: 4; height: 30; color: root.c.hot } }
                    }
                }
                Mono { visible: Memo.trouble || !Memo.text && board.typing !== "note"; t: root.t; x: 10; y: 2; width: 540; text: Memo.trouble || "nothing written yet"; color: Memo.trouble ? root.c.hot : root.c.muted }
            }
        }

        // ---- the eight switches, each with its number
        Card {
            x: root.at.keys[0]; y: root.at.keys[1]; width: 600; height: 252
            title: "Switches"
            Repeater {
                model: 8
                Plate {
                    id: key
                    required property int index
                    readonly property var one: board.switches[index]
                    readonly property string sign: ({ wifi: "s-net", bluetooth: "s-bt", vpn: "s-shield", quiet: one.on ? "s-quiet" : "s-bell", night: "s-moon", light: "s-sun", awake: "s-cup", power: "s-bolt" })[one.name]
                    c: root.c
                    on: one.on; hot: press.containsMouse
                    opacity: one.here ? 1 : 0.5
                    x: 6 + (index >> 2) * 287; y: 6 + index % 4 * 46; width: 281; height: 42
                    Mono { t: root.t; size: 16; x: 8; y: 6; text: key.index + 1; color: root.c.muted }
                    Art { x: 26; y: 4; name: key.sign; night: !!root.c.night }
                    Mono { t: root.t; x: 70; y: 1; width: 204; text: ({ night: "night", light: "day look", power: key.one.here ? key.one.detail : "power" })[key.one.name] ?? key.one.label; color: root.c.fg }
                    MouseArea { id: press; anchors.fill: parent; enabled: key.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? key.one.more() : key.one.press() }
                }
            }
        }

        // ==== the month
        Card {
            id: days
            key: "d"
            x: root.at.days[0]; y: root.at.days[1]; width: 600; height: 510
            title: "Days"
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(by && root.same(new Date(to.getFullYear(), to.getMonth(), board.now.getDate()), board.now) ? new Date() : to) }
            Repeater { model: [-1, 1]; Press { id: turner; required property int modelData; t: root.t; c: root.c; x: modelData < 0 ? 6 : 538; y: 8; width: 36; height: 36; onClicked: days.turn(modelData); Sign { anchors.centerIn: parent; name: turner.modelData < 0 ? "left" : "arr"; ink: root.c.fg } } }
            Mono { t: root.t; bold: true; y: 6; width: 580; horizontalAlignment: Text.AlignHCenter; text: Qt.locale("en").toString(board.day, "MMMM yyyy") + (board.day.getMonth() === board.now.getMonth() && board.day.getFullYear() === board.now.getFullYear() ? ", week " + board.week : ""); color: root.c.fg }
            Field {
                c: root.c
                x: 6; y: 52; width: 568; height: 346
                Repeater { model: Settings.weekdays; Mono { required property string modelData; required property int index; t: root.t; x: 2 + index * 79; width: 79; y: 4; horizontalAlignment: Text.AlignHCenter; text: modelData; color: root.c.muted } }
                Repeater {
                    model: 42
                    Rectangle {
                        id: cell
                        required property int index
                        readonly property var one: board.month[index]
                        x: 2 + index % 7 * 79; y: 48 + Math.floor(index / 7) * 48; width: 79; height: 48
                        color: one.marked ? root.c.hot : one.today ? root.c.lit : near.containsMouse ? root.c.ghost : "transparent"
                        border { width: one.picked ? 4 : 0; color: root.c.hot }
                        Mono { t: root.t; anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: cell.one.date.getDate(); color: cell.one.marked ? root.c.card : cell.one.today ? root.c.litFg : cell.one.tasks ? root.c.hot : root.c.fg; opacity: cell.one.inside || cell.one.today || cell.one.marked ? 1 : 0.4 }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                    }
                }
            }
            Mono { visible: board.typing !== "day"; t: root.t; x: 10; y: 406; width: 560; color: root.c.muted
                text: board.part !== "d" ? "click a day twice to write" : Settings.date(board.day, "ddd d MMM").toLowerCase() + ": " + (board.on(board.day).filter(task => !task.done).map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || "free") }
            Entry { visible: board.typing === "day"; x: 6; y: 402; width: 568; what: "day" }
        }

        // ---- the sky, by the hour and by the day
        Card {
            x: root.at.sky[0]; y: root.at.sky[1]; width: 600; height: 456
            z: town.open ? 1 : 0
            title: "Weather"
            Mono { id: degrees; t: root.t; size: 64; x: 12; y: 8; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" : "?"; color: root.c.fg }
            Mono { t: root.t; x: degrees.x + degrees.width + 14; y: 6; width: 566 - x; text: Weather.now ? Weather.name(Weather.now.current.weather_code) + (Weather.feels ? ", feels " + Weather.feels : "") : Weather.place ? "no answer yet" : "no place yet"; color: root.c.fg }
            Mono { t: root.t; x: 14; y: 84; width: 556; text: !Weather.now ? "" : Weather.rainWords || "it stays dry"; color: Weather.rainWords ? root.c.acc : root.c.muted }
            component Row6: Field {
                id: row6
                property var list: []
                property bool both: false
                c: root.c
                x: 6; width: 568; height: 124
                Repeater {
                    model: row6.list.length
                    Item {
                        id: hour
                        required property int index
                        readonly property var one: row6.list[index] ?? row6.list[0]
                        readonly property string sign: root.sky(one.code)
                        x: Math.round(index * 560 / row6.list.length); width: Math.round(560 / row6.list.length); height: 116
                        Mono { t: root.t; y: 2; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone; text: hour.one.at; color: root.c.muted }
                        Sign { x: Math.round((parent.width - width) / 2); y: 50 - Math.round(height / 2) + 6; name: hour.sign; ink: hour.sign === "sun" ? root.c.hot : root.c.acc }
                        Mono { t: root.t; y: 76; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone; text: hour.one.warm + (row6.both && hour.one.cold ? " " + hour.one.cold : ""); color: root.c.fg }
                    }
                }
                Mono { visible: !row6.list.length; t: root.t; x: 10; y: 4; text: "not known"; color: root.c.muted }
            }
            Row6 { y: 126; list: Weather.hours }
            Row6 { y: 258; list: Weather.days; both: true }
            Town { id: town; x: degrees.x + degrees.width + 14; y: 32; width: open ? 566 - x : 566 - x; size: 32; t: root.t; ink: root.c.muted; accent: root.c.hot }
        }

        // ---- the song
        Card {
            x: root.at.song[0]; y: root.at.song[1]; width: 600; height: 302
            title: "Music"
            buttons: Mpris.players.values.length > 1 ? [["again", () => { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(Media.player) + 1) % all.length].dbusName }]] : []
            Field {
                c: root.c
                x: 8; y: 8; width: 92; height: 92
                Art { visible: cover.status !== Image.Ready; anchors.centerIn: parent; name: "s-note"; size: 4; night: !!root.c.night }
                Image { id: cover; anchors.fill: parent; source: Media.cover; sourceSize: Qt.size(42, 42); fillMode: Image.PreserveAspectCrop; smooth: false; asynchronous: true }
            }
            Mono { t: root.t; bold: true; x: 114; y: 6; width: 454; text: Media.player ? Media.title : "nothing plays"; color: root.c.fg }
            Mono { t: root.t; x: 114; y: 48; width: 270; text: Media.player ? Media.artist || Media.time : "start a player"; color: root.c.muted }
            Row {
                anchors { right: parent.right; rightMargin: 8 }
                y: 46
                spacing: 6
                Press { t: root.t; c: root.c; width: 56; art: "s-prev"; usable: Media.canPrevious; onClicked: Media.previous() }
                Press { t: root.t; c: root.c; width: 56; art: Media.playing ? "s-pause" : "s-play"; usable: !!Media.player; onClicked: Media.toggle() }
                Press { t: root.t; c: root.c; width: 56; art: "s-next"; usable: Media.canNext; onClicked: Media.next() }
            }
            Seek { c: root.c; x: 8; y: 110; width: 564 }
            Field {
                id: below
                readonly property bool sung: Lyrics.here || !!Lyrics.line
                c: root.c
                x: 8; y: 142; width: 564; height: 92
                Mono { visible: below.sung; t: root.t; x: 10; y: 4; width: 536; text: Lyrics.line || "…"; color: root.c.fg }
                Mono { visible: below.sung; t: root.t; x: 10; y: 42; width: 536; text: Lyrics.next; color: root.c.muted }
                Repeater {      // how loud it was, in blocks
                    model: below.sung ? 0 : 24
                    Repeater {
                        id: tower
                        required property int index
                        readonly property int high: Math.min(10, Math.round(14 * (Media.peaks[index] ?? 0)))
                        model: high
                        Rectangle { required property int index; x: 8 + 23 * tower.index; y: 74 - 8 * index; width: 18; height: 6; color: index > 7 ? root.c.pink : index > 3 ? root.c.acc : root.c.ice }
                    }
                }
            }
        }

        // ==== the machine
        Card {
            x: root.at.machine[0]; y: root.at.machine[1]; width: 640; height: 270
            title: "Machine"
            Repeater {
                id: machine
                function load(name, load, heat) { return { name, value: load / 100 || 0, says: isNaN(load) ? "not known" : Math.round(load) + "%" + (isNaN(heat) ? "" : " " + Math.round(heat) + "°") } }
                readonly property var rows: [load("cpu", Stats.cpu, Stats.cpuHeat), load("gpu", Stats.gpu, Stats.gpuHeat), { name: "memory", value: Stats.memory / Math.max(1, Stats.memoryAll), says: `${Stats.memory.toFixed(1)} of ${Math.round(Stats.memoryAll)} gb` },
                    ...Stats.disks.slice(0, 2).map(disk => ({ name: disk.path === "/" ? "disk" : disk.name, value: disk.used / disk.all, says: Math.round(disk.all - disk.used) + " gb free", path: disk.path }))]
                model: rows.length
                Item {
                    id: meter
                    required property int index
                    readonly property var one: machine.rows[index] ?? machine.rows[0]
                    x: 6; y: 6 + index * 40; width: 608; height: 40
                    Rectangle { visible: open.containsMouse; anchors.fill: parent; color: root.c.ghost }
                    Mono { t: root.t; x: 6; width: 118; text: meter.one.name; color: root.c.fg }
                    Level { c: root.c; x: 128; y: 8; width: 206; value: meter.one.value }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 6 } text: meter.one.says; color: root.c.muted }
                    MouseArea { id: open; anchors.fill: parent; enabled: !!meter.one.path; hoverEnabled: enabled; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", meter.one.path]) } }
                }
            }
        }

        // ---- what keeps it busy
        Card {
            key: "p"
            x: root.at.work[0]; y: root.at.work[1]; width: 640; height: 344
            title: "Programs"
            Field {
                c: root.c
                x: 6; y: 6; width: 608; height: 272
                Mono { visible: !board.programs.length; t: root.t; x: 10; y: 4; text: "counting"; color: root.c.muted }
                Repeater {
                    model: Math.min(5, board.programs.length)
                    Rectangle {
                        id: work
                        required property int index
                        readonly property var one: board.programs[index] ?? null
                        readonly property bool mine: board.part === "p" && board.at === index
                        readonly property color ink: mine ? root.c.litFg : root.c.fg
                        y: index * 53; width: 600; height: 52
                        color: mine ? root.c.lit : over.containsMouse ? root.c.ghost : "transparent"
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                        Thing { t: root.t; x: 8; y: 8; size: 36; app: work.one }
                        Mono { t: root.t; x: 56; y: 6; width: 268; text: work.one?.name ?? ""; color: work.ink }
                        Mono { t: root.t; anchors { right: parent.right; rightMargin: 178 } y: 6; text: Math.round(work.one?.cpu ?? 0) + "%"; color: work.ink }
                        Mono { t: root.t; anchors { right: parent.right; rightMargin: 48 } y: 6; text: (work.one?.memory ?? 0).toFixed(1) + " gb"; color: work.mine ? root.c.litFg : root.c.muted }
                        Sign { x: 572; y: 19; name: "close"; ink: cut.containsMouse ? root.c.hot : work.ink; MouseArea { id: cut; anchors { fill: parent; margins: -14 } hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } } }
                    }
                }
            }
        }

        // ---- how loud each is
        Card {
            key: "v"
            x: root.at.loud[0]; y: root.at.loud[1]; width: 640; height: 246
            title: "Volume"
            buttons: Audio.speakers.length > 1 ? [["speaker", () => board.output()]] : []
            Repeater {
                model: Math.min(4, board.voices.length)
                Rectangle {
                    id: voice
                    required property int index
                    readonly property int place: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                    readonly property var one: board.voices[place] ?? null
                    readonly property bool mine: board.part === "v" && board.at === place
                    visible: !!one
                    x: 6; y: 6 + index * 45; width: 608; height: 45
                    color: mine ? root.c.litSoft : "transparent"
                    Mono { t: root.t; x: 6; y: 1; width: 176; text: voice.one?.name ?? ""; color: root.c.fg }
                    Track { x: 186; y: 3; width: 350; t: root.t; c: root.c; dim: voice.one?.muted ?? false; value: voice.one?.volume ?? 0; onMoved: value => { board.goTo("v"); board.at = voice.place; board.loud(voice.one, value) } }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 8 } y: 1; text: voice.one?.muted ? "off" : Math.round(100 * (voice.one?.volume ?? 0)); color: voice.one?.muted ? root.c.muted : root.c.fg; MouseArea { anchors { fill: parent; margins: -6 } onClicked: board.mute(voice.one) } }
                }
            }
        }

        // ---- the last pictures
        Card {
            key: "s"
            x: root.at.shots[0]; y: root.at.shots[1]; width: 640; height: 232
            title: "Screenshots"
            buttons: [["folder", () => Shots.show()]]
            Mono { visible: !board.shots.length; t: root.t; x: 12; y: 8; text: "no pictures yet"; color: root.c.muted }
            Repeater {
                model: Math.min(3, board.shots.length)
                Rectangle {
                    id: photo
                    required property int index
                    readonly property int place: (board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0) + index
                    readonly property var one: board.shots[place] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: 8 + index * 204; y: 8; width: 196; height: 118
                    color: root.c.card
                    border { width: mine ? 4 : 2; color: mine ? root.c.hot : root.c.edge }
                    Image { anchors { fill: parent; margins: 6 } source: photo.one?.url ?? ""; sourceSize.width: 400; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.place } onDoubleClicked: board.run() }
                }
            }
            Mono { t: root.t; x: 12; y: 128; width: 600; text: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "newest " + board.shots[0].when : ""); color: root.c.muted }
        }

        // ---- the updates
        Card {
            key: "u"
            x: root.at.news[0]; y: root.at.news[1]; width: 640; height: 128
            title: "Updates"
            Mono { t: root.t; x: 12; y: 14; width: Updates.list.length ? 430 : 600; color: root.c.fg
                text: Updates.busy ? "looking" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "not known" : !Updates.list.length ? "nothing new" : Updates.list.length + (Updates.list.length === 1 ? " waits" : " wait") + (Updates.restart ? ", then a restart" : "")
                MouseArea { anchors.fill: parent; enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") } }
            Press { visible: Updates.list.length > 0; t: root.t; c: root.c; anchors { right: parent.right; rightMargin: 10 } y: 8; text: "Install"; onClicked: { board.goTo("u"); Updates.install() } }
        }

        // ==== in the free column: the way out, and the question
        Row {
            x: (root.tall ? 748 : root.xs[3]) + (600 - width) / 2; y: root.tall ? 2432 : 1328
            spacing: 12
            Press { t: root.t; c: root.c; art: "s-key"; text: "Keys"; onClicked: board.help = true }
            Press { t: root.t; c: root.c; text: "Close"; onClicked: root.leave() }
        }
        Win {
            readonly property var q: board.question
            visible: !!q
            t: root.t; c: root.c
            active: true
            x: root.tall ? 420 : root.xs[3]; y: root.tall ? 90 : 960; width: 600; height: 340
            title: "Really?"
            buttons: [["close", () => board.answer(false)]]
            MouseArea { anchors.fill: parent }
            Art { x: 18; y: 20; name: "ask" }
            Mono { t: root.t; bold: true; x: 108; y: 16; width: 460; text: parent.parent.q?.title ?? ""; color: root.c.fg }
            Mono { t: root.t; x: 108; y: 56; width: 460; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 38; lineHeightMode: Text.FixedHeight; text: parent.parent.q?.line ?? ""; color: root.c.fg }
            Row {
                anchors { right: parent.right; rightMargin: 12 }
                y: 180
                spacing: 10
                Press { t: root.t; c: root.c; bold: !board.sure; dots: !board.sure; text: board.question?.no ?? ""; onClicked: board.answer(false) }
                Press { t: root.t; c: root.c; bold: board.sure; dots: board.sure; text: board.question?.yes ?? ""; onClicked: board.answer(true) }
            }
            Mono { t: root.t; x: 18; y: 240; width: 550; text: "arrows choose, enter does it"; color: root.c.muted }
        }

        // ---- the keys
        MouseArea { visible: board.help; x: -2000; y: -root.rise; width: 6560; height: root.page[1] + 2 * root.rise; hoverEnabled: true; onClicked: board.help = false }
        Win {
            visible: board.help
            t: root.t; c: root.c
            active: true
            x: (root.page[0] - width) / 2; y: (root.page[1] - height) / 2 - 20; width: 1120; height: 560
            title: "Keys"
            buttons: [["close", () => board.help = false]]
            Repeater {
                model: board.keys
                Key { required property var modelData; required property int index; t: root.t; c: root.c; x: 24 + 540 * (index >> 3); y: 18 + 58 * (index & 7); cap: modelData[0]; label: modelData[1] }
            }
        }
    }
}
