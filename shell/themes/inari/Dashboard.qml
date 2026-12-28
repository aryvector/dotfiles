import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "cut.js" as Shapes
import "sky.js" as Sky

// The dashboard: a screen that her blade cut into five leaning columns of shards. The one in the middle is hers, with the hour and
// the song. The shard that has the keys is lit.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property bool tall: screen.height > screen.width
    readonly property var page: tall ? [1440, 2560] : [2560, 1440]
    readonly property real unit: Math.min(screen.height / page[1], screen.width / page[0])
    readonly property real edge: Math.min(screen.height / 1440, screen.width / 2000)      // the unit of the bar
    readonly property real wide: screen.width / unit
    readonly property real rise: (screen.height / unit - page[1]) / 2      // the room above and below on a screen that is less wide
    readonly property var desk: board          // inside a component `board: board` would mean itself
    readonly property string pieces: Themes.pictures + "inari/pieces/"
    readonly property real lean: 0.05          // how far everything stands to the right, for each pixel it stands higher
    readonly property int base: page[1] - 56   // the line where the columns are measured
    // Where each stands: its left edge on that line, its top, its size. Upright there are two columns.
    readonly property var at: tall ? { todo: [20, 20, 630, 640], note: [20, 674, 630, 340], focus: [20, 1028, 630, 406], loud: [20, 1448, 630, 500], shots: [20, 1962, 630, 236], news: [20, 2212, 308, 292], leave: [342, 2212, 308, 292],
            her: [664, 20, 630, 660], days: [664, 694, 630, 556], sky: [664, 1264, 630, 374], work: [664, 1652, 630, 250], machine: [664, 1916, 630, 588] }
        : { todo: [20, 20, 500, 780], note: [20, 814, 500, 570], days: [534, 20, 520, 556], sky: [534, 590, 520, 374], focus: [534, 978, 520, 406], her: [1068, 20, 520, 1364],
            loud: [1602, 20, 520, 500], work: [1602, 534, 520, 250], machine: [1602, 798, 520, 586], shots: [2136, 20, 342, 700], news: [2136, 734, 342, 330], leave: [2136, 1078, 342, 306] }
    property real openedAt: Date.now()

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    function same(a, b) { return board.iso(a) === board.iso(b) }
    function tidy(text) { return text ? text[0].toUpperCase() + text.slice(1) : "" }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: 42 * edge
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    // A piece of the screen. `key`: its letter on the Board. from(y) is where its words begin at that height.
    component Shard: Item {
        id: shard
        property var place
        property string key
        property string title
        property string sign
        property bool lit: !!key && board.part === key
        property color ground: Look.light ? "#f2fdf6e6" : "#e60a0507"
        readonly property real off: height * root.lean      // how far the upper edge stands to the right
        signal chosen
        function from(y) { return (height - y) * root.lean + 30 }
        x: place[0] + (root.base - place[1] - place[3]) * root.lean; y: place[1]
        width: place[2]; height: place[3]
        onChosen: board.goTo(key)
        Cut { id: outline; visible: shard.lit; path: shard.outer; ink: root.c.halo; thick: 9; layer { enabled: visible; effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 22; autoPaddingEnabled: true } } }
        readonly property string outer: `M${off} 0H${width + off - 22}L${width + off} 22L${width} ${height}H22L0 ${height - 22}Z`
        Cut { path: shard.outer; fill: shard.ground; ink: shard.lit ? root.c.rim : root.c.rimOff; thick: shard.lit ? 3 : 1.5 }
        Cut { path: `M${shard.width + shard.off - 14} -4H${shard.width + shard.off + 4}V14Z`; fill: shard.lit ? root.c.trail : root.c.rimOff }
        MouseArea { x: shard.off / 2; width: shard.width; height: shard.height; onClicked: if (shard.key) shard.chosen(); else board.stop() }
        Sign { visible: shard.sign; x: shard.off + 24; y: 22; size: 28; name: shard.sign; ink: root.c.fg; hole: root.c.bg }
        Big { t: root.t; x: shard.off + 66; y: 11; size: 40; text: shard.title; color: root.c.hot }
    }
    // A sign that can be pressed. `main`: it stands on a red plate.
    component Tap: MouseArea {
        id: tap
        property string sign
        property int size: 24
        property bool main: false
        property color ink: root.c.fg
        width: size + 20; height: size + 20
        hoverEnabled: true
        opacity: enabled ? 1 : 0.4
        Slab { visible: tap.main || tap.containsMouse; anchors { fill: parent; margins: 2 } lean: width * 0.2; lit: tap.main; fill: tap.main ? root.c.lit : root.c.ghost }
        Sign { anchors.centerIn: parent; size: tap.size; name: tap.sign; ink: tap.main ? root.c.litFg : tap.ink; hole: tap.main ? root.c.lit : root.c.bg; spot: tap.main ? root.c.onLit : "#ff2a34" }
    }
    component Entry: Field {       // a field to write in
        id: entry
        property string what
        c: root.c
        hot: true
        height: 48
        BoardField {
            anchors { fill: parent; rightMargin: 6 }
            board: root.desk; what: entry.what
            verticalAlignment: TextInput.AlignVCenter
            color: root.c.fg; selectionColor: root.c.lit; selectedTextColor: root.c.litFg
            font { family: root.t.fonts.text; pixelSize: 26; weight: Font.Medium }
            cursorDelegate: Item { Rectangle { x: 1; y: 4; width: 3; height: 28; color: root.c.acc } }
        }
    }

    // ---- the ground: the picture, far away. Drawn small and once.
    Item {
        anchors.fill: parent
        clip: true
        Rectangle { anchors.fill: parent; color: root.c.bg }
        Hung { t: root.t; anchors { fill: parent; margins: -20 } sourceSize.width: 640; fillMode: Image.PreserveAspectCrop; layer { enabled: true; effect: MultiEffect { blurEnabled: true; blur: 0.5; blurMax: 24; autoPaddingEnabled: false } } }
        Rectangle { anchors.fill: parent; color: root.c.bg; opacity: Look.light ? 0.05 : 0.6 }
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
        MouseArea { x: -(root.wide - root.page[0]) / 2; y: -root.rise; width: root.wide; height: root.page[1] + 2 * root.rise; onClicked: board.stop() }
        Repeater {      // the cuts between the columns
            model: root.tall ? [657] : [527, 1061, 1595, 2129]
            Slash { required property int modelData; y1: -60 - root.rise; y2: root.page[1] + root.rise + 40; x1: modelData + (root.base - y1) * root.lean; x2: modelData + (root.base - y2) * root.lean; thick: 5 }
        }

        // ==== what is to do
        Shard {
            id: todo
            place: root.at.todo; key: "t"
            title: "To do"; sign: "note"
            onChosen: board.write()
            Say { t: root.t; size: 24; x: todo.width + todo.off - 40 - width; y: 14; text: Todo.tasks.length + " left"; color: root.c.muted }
            ListView {
                id: list
                y: 74
                width: todo.width + todo.off; height: todo.height - 104 - y - (hint.visible ? 34 : 0)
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
                    readonly property bool first: index === 0 && !done
                    readonly property bool mine: !!task && board.task === task
                    readonly property bool edits: board.typing === "edit" && board.edited === task
                    readonly property bool soon: !!task?.when && !done && (root.same(task.when, board.now) || Todo.late(task))
                    readonly property bool picked: board.part === "d" && !!task?.when && root.same(task.when, board.day)
                    readonly property color ink: mine ? root.c.litFg : done ? root.c.muted : root.c.fg
                    readonly property real wide: todo.width - 60
                    width: ListView.view.width; height: 84
                    Item {
                        x: todo.from(list.y + row.y - list.contentY + 42); width: row.wide; height: 84
                        Slab { visible: row.mine || over.hovered || row.picked; anchors { fill: parent; topMargin: 10; bottomMargin: 10; leftMargin: -14; rightMargin: -14 } lean: 12; fill: row.mine ? root.c.lit : root.c.ghost }
                        HoverHandler { id: over }
                        Check { c: root.c; ink: row.done && !row.mine ? root.c.lit : row.mine ? root.c.litFg : root.c.fg; anchors.verticalCenter: parent.verticalCenter; on: row.done || tick.containsMouse; MouseArea { id: tick; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: row.done ? Todo.untick(row.task) : Todo.tick(row.task) } }
                        Say { id: due; visible: !row.edits; t: root.t; size: 24; anchors { right: parent.right; rightMargin: over.hovered ? 36 : 0; verticalCenter: parent.verticalCenter } text: row.done ? "" : (Todo.late(row.task) ? "late " : "") + board.when(row.task).replace(/^today (?=\d)/, ""); color: row.mine ? root.c.litFg : row.soon ? root.c.acc : root.c.muted }
                        Big { id: large; visible: row.first && !row.edits; t: root.t; size: 42; x: 50; anchors.verticalCenter: parent.verticalCenter; width: due.x - x - 12; text: row.task?.what ?? ""; color: row.ink }
                        Say { id: words; visible: !row.first && !row.edits; t: root.t; size: 28; x: 50; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, due.x - x - 14); text: row.task?.what ?? ""; color: row.ink }
                        MouseArea { visible: !row.edits; x: 50; width: Math.max(10, due.x - x); height: parent.height; cursorShape: Qt.IBeamCursor; onClicked: board.edit(row.task) }
                        Slash { visible: row.done && !row.edits; x1: 42; x2: words.x + words.width + 22; y1: 46; y2: 40; thick: 3.4 }
                        Sign { visible: over.hovered && !row.edits; x: parent.width - 22; anchors.verticalCenter: parent.verticalCenter; size: 20; name: "x"; ink: row.ink; MouseArea { anchors { fill: parent; margins: -10 } onClicked: Todo.remove(row.task) } }
                        Loader { active: row.edits; x: 44; y: 16; sourceComponent: Entry { width: row.wide - 44; what: "edit" } }
                    }
                }
            }
            Say { visible: !board.tasks.length; t: root.t; x: todo.from(100); y: 92; text: "nothing to do. t writes one"; color: root.c.muted }
            Say { id: hint; visible: (board.typing === "new" || board.typing === "edit") && !!board.meaning; t: root.t; size: 24; x: todo.from(todo.height - 120); y: todo.height - 132; width: todo.width - 70; text: "for " + board.meaning; color: root.c.hot }
            Field {
                visible: board.typing !== "new"
                c: root.c
                x: todo.from(todo.height - 60); y: todo.height - 94; width: todo.width - 70; height: 48
                Say { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "write a new one"; color: root.c.muted }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
            }
            Entry { visible: board.typing === "new"; x: todo.from(todo.height - 60); y: todo.height - 94; width: todo.width - 70; what: "new" }
        }

        // ---- the note. Its lines lean as the shard does.
        Shard {
            id: paper
            place: root.at.note; key: "n"
            title: "Note"; sign: "sheet"
            onChosen: board.note()
            Item {
                x: paper.from(paper.height - 24); y: 80; width: paper.width - 56; height: paper.height - 104
                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, (paper.height - 104) * root.lean, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                Flickable {
                    id: leaf
                    anchors.fill: parent
                    clip: true
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: leaf.width; height: leaf.contentHeight
                        color: root.c.fg; selectionColor: root.c.lit; selectedTextColor: root.c.litFg
                        font { family: root.t.fonts.text; pixelSize: 28; weight: Font.Medium }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Item { Rectangle { visible: note.writes; x: 1; y: 3; width: 3; height: 30; color: root.c.acc } }
                    }
                }
                Say { visible: Memo.trouble || !Memo.text && board.typing !== "note"; t: root.t; width: parent.width; text: Memo.trouble || "nothing written yet"; color: Memo.trouble ? root.c.acc : root.c.muted }
            }
        }

        // ==== the month
        Shard {
            id: days
            place: root.at.days; key: "d"
            title: Qt.locale("en").toString(board.day, "MMMM"); sign: "moon"
            readonly property bool now_: board.day.getMonth() === board.now.getMonth() && board.day.getFullYear() === board.now.getFullYear()
            readonly property int rows: { let last = 41; while (last > 27 && !board.month[last].inside) last--; return Math.floor(last / 7) + 1 }
            readonly property real cell: (width - 58) / 7
            readonly property int pitch: rows > 5 ? 60 : 72
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(by && root.same(new Date(to.getFullYear(), to.getMonth(), board.now.getDate()), board.now) ? new Date() : to) }
            Row {
                x: days.width + days.off - 26 - width; y: 12
                Say { t: root.t; size: 24; rightPadding: 8; height: 40; verticalAlignment: Text.AlignVCenter; text: (days.now_ ? "week " + board.week + ", " : "") + board.day.getFullYear(); color: root.c.muted }
                Repeater { model: [-1, 1]; Tap { required property int modelData; width: 36; height: 40; size: 18; ink: root.c.muted; sign: modelData < 0 ? "left" : "right"; onClicked: days.turn(modelData) } }
            }
            Repeater { model: Settings.weekdays; Say { required property string modelData; required property int index; readonly property bool rest: (index + (Settings.column(new Date(2026, 0, 5)))) % 7 > 4; t: root.t; size: 24; x: days.from(100) - 8 + index * days.cell; width: days.cell; y: 78; horizontalAlignment: Text.AlignHCenter; text: modelData[0].toUpperCase(); color: rest ? root.c.acc : root.c.muted } }
            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    readonly property bool past: board.iso(one.date) < board.iso(board.now)
                    readonly property bool red: one.today
                    visible: one.inside
                    x: days.from(y + height / 2) - 8 + index % 7 * days.cell; y: 122 + Math.floor(index / 7) * days.pitch; width: days.cell; height: 60
                    Slab { visible: cell.red || cell.one.marked || cell.one.picked || near.containsMouse; anchors.centerIn: parent; width: 56; height: 44; lean: 9; lit: cell.red; fill: cell.red ? root.c.lit : root.c.ghost; ink: cell.one.marked ? root.c.hot : root.c.rim; thick: cell.one.picked || cell.one.marked ? 3 : 0 }
                    Say { t: root.t; size: 27; anchors.centerIn: parent; text: cell.one.date.getDate(); color: cell.red ? root.c.litFg : cell.past ? root.c.muted : root.c.fg }
                    Slash { visible: cell.one.tasks > 0; x1: parent.width / 2 - 13; y1: 52; x2: x1 + 26; y2: 50; thick: 3; glow: false; ink: cell.red ? root.c.litFg : root.c.halo }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                }
            }
            Say { visible: board.typing !== "day"; t: root.t; size: 23; x: days.from(y); y: days.height - 50; width: days.width - 60; color: root.c.muted
                text: board.part !== "d" ? "click a day twice to write" : Settings.date(board.day, "ddd d MMM").toLowerCase() + ": " + (board.on(board.day).filter(task => !task.done).map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || "free") }
            Entry { visible: board.typing === "day"; x: days.from(y); y: days.height - 60; width: days.width - 60; what: "day" }
        }

        // ---- the sky, by the hour and by the day
        Shard {
            id: sky
            place: root.at.sky
            z: town.open ? 1 : 0
            title: "Outside"; sign: Weather.now ? Sky.sign(Weather.now.current.weather_code) : "sun"
            Big { id: degrees; t: root.t; size: 130; x: sky.from(130); y: 48; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" : "?"; color: root.c.fg }
            Column {
                z: 1        // the list of towns lies over the hours
                x: Math.max(sky.from(130) + 200, degrees.x + degrees.width + 16); y: 68
                width: sky.from(130) + sky.width - 50 - x
                Say { t: root.t; width: parent.width; text: Weather.now ? Weather.name(Weather.now.current.weather_code) + (Weather.feels ? ", feels " + Weather.feels : "") : Weather.place ? "no answer yet" : "no place yet"; color: root.c.fg }
                Say { visible: !!Weather.now; t: root.t; size: 24; width: parent.width; text: Weather.rainWords || "it stays dry"; color: Weather.rainWords ? root.c.acc : root.c.muted }
                Town { id: town; width: parent.width; size: 24; t: root.t; family: root.t.fonts.text; ink: root.c.muted; accent: root.c.acc }
            }
            component Ahead: Item {        // the next hours or days
                id: ahead
                property var list: []
                x: sky.from(y + 40); width: sky.width - 50; height: 84
                Repeater {
                    model: ahead.list.length
                    Item {
                        id: hour
                        required property int index
                        readonly property var one: ahead.list[index] ?? ahead.list[0]
                        readonly property real each: ahead.width / Math.max(5, ahead.list.length)
                        x: Math.round(index * each); width: Math.round(each); height: 84
                        Say { t: root.t; size: 22; width: parent.width; elide: Text.ElideNone; text: hour.one.at; color: root.c.muted }
                        Sign { y: 34; size: 24; name: Sky.sign(hour.one.code); ink: root.c.fg; hole: root.c.bg }
                        Say { t: root.t; size: 26; x: 31; y: 28; elide: Text.ElideNone; text: hour.one.warm; color: root.c.fg }
                    }
                }
                Say { visible: !ahead.list.length; t: root.t; y: 16; text: "not known"; color: root.c.muted }
            }
            Ahead { y: 194; list: Weather.hours }
            Ahead { y: 280; list: Weather.days }
        }

        // ---- time for one of them
        Shard {
            id: timer
            place: root.at.focus; key: "f"
            title: "Focus"; sign: "again"
            onChosen: { board.goTo("f"); Pomodoro.toggle() }
            Big { t: root.t; size: 130; x: timer.from(130); y: 50; text: Pomodoro.time; color: root.c.fg }
            Say { t: root.t; size: 25; x: timer.from(222); y: 208; width: timer.width - 80; text: Pomodoro.task?.what ?? (Pomodoro.begun ? Pomodoro.about : Todo.next?.what ?? Pomodoro.today + " today"); color: root.c.muted }
            Level { c: root.c; high: false; star: true; x: timer.from(270); y: 262; width: timer.width - 90; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }
            Repeater {      // the rounds of today
                model: 4
                Slab { required property int index; x: timer.from(340) + index * 62; y: 318; width: 54; height: 40; lean: 14; fill: index < Pomodoro.today ? root.c.lit : "transparent"; ink: index < Pomodoro.today ? root.c.lit : root.c.rimOff; thick: 2 }
            }
            Say { visible: Pomodoro.today > 4; t: root.t; size: 24; x: timer.from(340) + 254; y: 322; text: "+" + (Pomodoro.today - 4); color: root.c.muted }
            Row {
                x: timer.from(340) + timer.width - 66 - width; y: 306
                spacing: 14
                Tap { visible: Pomodoro.begun; size: 34; y: 5; sign: Pomodoro.task ? "tick" : "x"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                Tap { main: true; size: 36; width: 70; height: 62; sign: Pomodoro.running ? "pause" : "play"; onClicked: !Pomodoro.begun && Todo.next ? Pomodoro.on(Todo.next) : Pomodoro.toggle() }
            }
        }

        // ==== her own piece, with the hour, the switches and the song
        Shard {
            id: her
            place: root.at.her
            lit: true
            ground: "#0a0507"
            readonly property bool long: (Media.player?.lengthSupported ?? false) && Media.player.length > 0
            function clock(s) { return `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}` }
            // The picture, cut as the shard is.
            Item {
                id: hers
                width: her.width + her.off; height: her.height
                layer { enabled: true; effect: MultiEffect { maskEnabled: true; maskSource: stencil; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
                Image { anchors.fill: parent; source: root.pieces + "her.jpg"; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop; asynchronous: true }
                Rectangle { visible: root.tall; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 340; gradient: Gradient { GradientStop { position: 0; color: "#000a0507" } GradientStop { position: 0.4; color: "#f00a0507" } } }
            }
            // Not a Cut: that draws nothing while it is not to be seen.
            Shape { id: stencil; width: hers.width; height: hers.height; visible: false; layer.enabled: true; ShapePath { strokeWidth: -1; fillColor: "#ffffff"; PathSvg { path: her.outer } } }
            Cut { path: her.outer; ink: root.c.rim; thick: 3 }

            Sliced { id: hour; t: root.t; x: her.from(110) + 24; y: 22; size: 172; ink: root.c.over; text: { const h = String(Settings.hour(board.now)); return (Settings.half(board.now) || h.length > 1 ? h : "0" + h) + ":" + Qt.formatTime(board.now, "mm") } }
            Big { visible: text; t: root.t; x: hour.x + hour.width + 14; y: 24; size: 30; text: Settings.half(board.now); color: root.c.over }
            Big { t: root.t; x: her.from(230) + 24; y: 216; width: her.width - 90; size: 44; text: Settings.date(board.now, "dddd d MMMM"); color: "#ffffff"; style: Text.Outline; styleColor: "#a0000000" }

            // The eight switches, each with its number.
            Say { t: root.t; size: 23; x: her.from(y); y: her.height - 344; width: her.width - 60; text: her.told; color: "#d8c8c0" }
            property string told: ""
            Repeater {
                model: 8
                MouseArea {
                    id: key
                    required property int index
                    readonly property var one: board.switches[index]
                    readonly property string word: `${index + 1}  ${one.label}: ${one.detail || (one.on ? "on" : "off")}`
                    x: her.from(her.height - 280) - 8 + index * (her.width - 50) / 8; y: her.height - 306; width: (her.width - 50) / 8; height: 76
                    opacity: one.here ? 1 : 0.45
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onContainsMouseChanged: if (containsMouse) her.told = Qt.binding(() => key.word); else her.told = ""
                    onClicked: event => event.button === Qt.RightButton ? one.more() : one.press()
                    Slab { visible: key.one.on || key.containsMouse; width: parent.width - 4; height: 48; lean: 12; lit: key.one.on; fill: key.one.on ? root.c.lit : "#2a0e13" }
                    Sign { x: (parent.width - 4 - size) / 2; y: 10; size: 28; name: ({ wifi: "net", bluetooth: "bt", vpn: "shield", quiet: "quiet", night: "moon", light: "sun", awake: "eye", power: "bolt" })[key.one.name]; ink: "#fff8ee"; hole: key.one.on ? root.c.lit : "#0a0507"; spot: key.one.on ? "#1c0608" : "#ff2a34" }
                    Say { t: root.t; size: 18; y: 50; width: parent.width - 4; horizontalAlignment: Text.AlignHCenter; text: key.index + 1; color: "#b3a39a" }
                }
            }

            // The song. Players do not tell where they are.
            Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: Media.playing && !Busy.on; onTriggered: Media.player?.positionChanged() }
            Item {
                id: song
                x: her.from(her.height - 130); y: her.height - 214; width: her.width - 66; height: 200
                Sign { x: 10; y: 20; size: 34; name: "tape"; ink: "#ffffff"; hole: "#0a0507" }
                Big { t: root.t; x: 60; y: 4; width: parent.width - x - (more.visible ? 44 : 0); size: 50; text: Media.player ? Media.title : "nothing plays"; color: root.c.over }
                Tap { id: more; visible: Mpris.players.values.length > 1; x: parent.width - width; y: 12; size: 22; ink: "#d8c8c0"; sign: "again"; onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(Media.player) + 1) % all.length].dbusName } }
                Say { t: root.t; x: 56; y: 64; width: parent.width - x; text: !Media.player ? "start a player" : Lyrics.here && Lyrics.line || Media.artist || Media.time; color: "#fbf4ea" }
                Say { visible: Lyrics.here; t: root.t; size: 22; x: 56; y: 96; width: parent.width - x; text: Lyrics.next; color: "#8a7a74" }
                Seek { visible: her.long; c: root.t.dark; star: true; x: 2; y: 124; width: parent.width - 4 }
                Say { visible: her.long; t: root.t; size: 23; y: 150; text: her.clock(Media.player?.position ?? 0); color: "#d8c8c0" }
                Say { visible: her.long; t: root.t; size: 23; y: 150; anchors.right: parent.right; text: her.clock(Media.player?.length ?? 0); color: "#d8c8c0" }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 143
                    spacing: 10
                    Tap { sign: "prev"; ink: "#fbf4ea"; enabled: Media.canPrevious; onClicked: Media.previous() }
                    Tap { sign: Media.playing ? "pause" : "play"; ink: "#fbf4ea"; enabled: !!Media.player; onClicked: Media.toggle() }
                    Tap { sign: "next"; ink: "#fbf4ea"; enabled: Media.canNext; onClicked: Media.next() }
                }
            }
        }

        // ==== how loud each is, and the microphone
        Shard {
            id: loud
            place: root.at.loud; key: "v"
            title: "Loudness"; sign: "vol"
            component Voice: Item {
                id: voice
                property string name
                property real value
                property bool off: false
                property bool mine: false
                signal moved(real value)
                signal muted
                width: loud.width - 60; height: 80
                Say { t: root.t; size: 25; width: parent.width - 80; text: voice.name; color: voice.mine ? root.c.acc : root.c.fg }
                Say { id: number; t: root.t; size: 25; anchors.right: parent.right; text: voice.off ? "off" : Math.round(100 * voice.value); color: root.c.muted; MouseArea { anchors { fill: parent; margins: -8 } onClicked: voice.muted() } }
                Track { x: -20; y: 20; width: parent.width + 40; t: root.t; c: root.c; dim: voice.off; value: voice.value; onMoved: value => voice.moved(value) }
            }
            Tap { visible: Audio.speakers.length > 1; x: loud.width + loud.off - 30 - width; y: 12; size: 24; sign: "phones"; onClicked: board.output() }
            Repeater {
                model: Math.min(4, board.voices.length)
                Voice {
                    id: voice
                    required property int index
                    readonly property int place: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                    readonly property var one: board.voices[place] ?? null
                    visible: !!one
                    x: loud.from(y + 40); y: 82 + index * 80
                    mine: board.part === "v" ? board.at === place : index === 0
                    name: one?.name ?? ""; value: one?.volume ?? 0; off: one?.muted ?? false
                    onMoved: value => { board.goTo("v"); board.at = place; board.loud(one, value) }
                    onMuted: board.mute(one)
                }
            }
            PwMic {}
            component PwMic: Voice {
                visible: !!Audio.microphone?.audio
                x: loud.from(y + 40); y: 82 + 80 * Math.min(4, board.voices.length)
                name: "microphone"; value: Audio.microphone?.audio?.volume ?? 0; off: Audio.deaf
                onMoved: value => Audio.microphone.audio.volume = Math.min(1, value)
                onMuted: Audio.microphone.audio.muted = !Audio.deaf
            }
        }

        // ---- the programs that work hardest
        Shard {
            id: work
            place: root.at.work; key: "p"
            title: "Programs"; sign: "folder"
            readonly property var chosen: board.program ?? board.programs[0] ?? null
            Say { t: root.t; size: 23; x: work.width + work.off - 40 - width; y: 16; text: !work.chosen ? "counting" : work.chosen.memory.toFixed(1) + " gb"; color: root.c.muted }
            Repeater {
                model: board.programs.length
                MouseArea {
                    id: one
                    required property int index
                    readonly property var program: board.programs[index] ?? null
                    readonly property bool mine: board.part === "p" && board.at === index
                    x: work.from(150) - 8 + index * width; y: 74; width: (work.width - 44) / 5; height: 166
                    hoverEnabled: true
                    onClicked: { board.goTo("p"); board.at = index }
                    onDoubleClicked: board.run()
                    Slab { visible: one.mine || one.containsMouse || cut.containsMouse; anchors.horizontalCenter: parent.horizontalCenter; width: 78; height: 64; lean: 16; lit: one.mine; fill: one.mine ? root.c.lit : root.c.ghost }
                    AppSign { t: root.t; app: one.program ?? ({}); size: 42; anchors.horizontalCenter: parent.horizontalCenter; y: 11; ink: one.mine ? root.c.litFg : root.c.fg }
                    Say { t: root.t; size: 21; y: 72; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; text: one.program?.name ?? ""; color: root.c.fg }
                    Big { t: root.t; size: 32; y: 102; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; text: Math.round(one.program?.cpu ?? 0) + "%"; color: root.c.hot }
                    MouseArea { id: cut; visible: one.mine || one.containsMouse || containsMouse; anchors { right: parent.right; rightMargin: -8 } y: -8; width: 32; height: 32; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = one.index; Busiest.ask(one.program) }
                        Sign { anchors.centerIn: parent; size: 17; name: "x"; ink: cut.containsMouse ? root.c.acc : root.c.fg } }
                }
            }
        }

        // ---- the machine: swords that lie in the shard, red as far as each is in use
        Shard {
            id: machine
            place: root.at.machine
            title: "Machine"; sign: "chip"
            function load(name, sign, load, heat) { return { name, sign, value: load / 100 || 0, says: isNaN(load) ? "?" : Math.round(load), more: isNaN(heat) ? "" : Math.round(heat) + "°" } }
            readonly property var rows: [load("cpu", "chip", Stats.cpu, Stats.cpuHeat), load("gpu", "card", Stats.gpu, Stats.gpuHeat), { name: "memory", sign: "memory", value: Stats.memory / Math.max(1, Stats.memoryAll), says: Math.round(100 * Stats.memory / Math.max(1, Stats.memoryAll)), more: `${Math.round(Stats.memory)} of ${Math.round(Stats.memoryAll)} GB` },
                ...Stats.disks.slice(0, 2).map(disk => ({ name: disk.path === "/" ? "disk" : disk.name, sign: "disk", value: disk.used / disk.all, says: Math.round(100 * disk.used / disk.all), more: Math.round(disk.all - disk.used) + " GB free", path: disk.path }))]
            Repeater {
                model: machine.rows.length
                Item {
                    id: meter
                    required property int index
                    readonly property var one: machine.rows[index] ?? machine.rows[0]
                    readonly property real pitch: Math.min(122, (machine.height - 98) / machine.rows.length)
                    readonly property real long: width
                    readonly property real line: pitch > 110 ? 68 : 60
                    x: machine.from(y + 60); y: 84 + index * pitch; width: machine.width - 74; height: pitch
                    Slab { visible: open.containsMouse; anchors { fill: parent; leftMargin: -14; rightMargin: -14; topMargin: -2; bottomMargin: 8 } lean: 8; fill: root.c.ghost }
                    Sign { y: 11; size: 28; name: meter.one.sign; ink: root.c.fg; hole: root.c.bg }
                    Say { t: root.t; x: 44; y: 8; width: 150; text: meter.one.name; color: root.c.fg }
                    Say { t: root.t; size: 23; anchors { right: parent.right; rightMargin: 84 } y: 10; text: meter.one.more; color: root.c.muted }
                    Big { t: root.t; size: 46; anchors.right: parent.right; y: -5; text: meter.one.says; color: root.c.hot }
                    component Steel: Item {
                        property color dark
                        property color pale
                        Cut { path: `M66 -11H${meter.long - 34}L${meter.long} 9C${meter.long - 40} 13 ${meter.long - 80} 11 ${meter.long - 120} 11H66Z`; fill: parent.dark }
                        Cut { path: `M66 -11H${meter.long - 34}L${meter.long - 18} -2H66Z`; fill: parent.pale }
                    }
                    Item {
                        y: meter.line
                        Steel { dark: "#8f8a92"; pale: "#f4eef0" }
                        Item { x: 66; y: -14; height: 30; width: (meter.long - 66) * Math.max(0, Math.min(1, meter.one.value)); clip: true; Steel { x: -66; y: 14; dark: "#e0202c"; pale: "#ff8a80" } }
                        Cut { path: "M0 -8H56V9H0Z"; fill: "#a80f1c" }
                        Cut { path: "M4 -8l13 17m0 -17l-13 17m17 -17l13 17m0 -17l-13 17m17 -17l13 17m0 -17l-13 17"; ink: "#14080a"; thick: 3.5 }
                        Cut { path: "M55 -20h9v41h-9Z"; fill: "#e8a53c" }
                    }
                    MouseArea { id: open; anchors.fill: parent; enabled: !!meter.one.path; hoverEnabled: enabled; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", meter.one.path]) } }
                }
            }
        }

        // ==== the last pictures
        Shard {
            id: shots
            place: root.at.shots; key: "s"
            title: "Pictures"; sign: "cam"
            readonly property bool flat: width > 400
            Tap { x: shots.width + shots.off - 34 - width; y: 12; size: 22; sign: "folder"; onClicked: Shots.show() }
            Say { visible: !board.shots.length; t: root.t; x: shots.from(100); y: 86; text: "no pictures yet"; color: root.c.muted }
            Repeater {
                model: Math.min(3, board.shots.length)
                Item {
                    id: photo
                    required property int index
                    readonly property int place: (board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0) + index
                    readonly property var one: board.shots[place] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: shots.from(y + 80) - 6 + (shots.flat ? index * 196 : 0); y: shots.flat ? 74 : 80 + index * 194
                    width: shots.flat ? 184 : shots.width - 46; height: shots.flat ? 108 : 168
                    Image { anchors.fill: parent; source: photo.one?.url ?? ""; sourceSize.width: 600; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    // The two corners that are off.
                    Cut { path: `M${photo.width - 18} -1H${photo.width + 1}V18Z`; fill: root.c.bg }
                    Cut { path: `M-1 ${photo.height - 18}V${photo.height + 1}H18Z`; fill: root.c.bg }
                    Cut { visible: photo.mine; path: Shapes.sheet(photo.width, photo.height, 18); ink: root.c.rim; thick: 4 }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.place } onDoubleClicked: board.run() }
                }
            }
            Say { t: root.t; size: 21; x: shots.from(y); y: shots.height - 42; width: shots.width - 44; text: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "newest " + board.shots[0].when : ""); color: root.c.muted }
        }

        // ---- what is new: the updates and the messages
        Shard {
            id: news
            place: root.at.news; key: "u"
            title: "New"; sign: "bell"
            readonly property int many: Updates.list.length
            readonly property var rows: [[Updates.busy ? "looking" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "updates: not known" : !many ? "no updates" : many + (many === 1 ? " update" : " updates"), many > 0 ? () => Busy.toggle("config", "updates") : null],
                ...Updates.list.slice(0, 2).map(one => [one.name + " " + one.to, null]), ...(Updates.restart ? [["then a restart", null]] : []),
                [Notifs.unread ? Notifs.unread + (Notifs.unread === 1 ? " message" : " messages") : "no messages", () => { root.leave(); Hyprland.dispatch('hl.dsp.event("aryshell notices")') }]]
            Tap { visible: news.many > 0; x: news.width + news.off - 34 - width; y: 12; size: 22; sign: "down"; onClicked: { board.goTo("u"); Updates.install() } }
            Repeater {
                model: news.rows.length
                MouseArea {
                    id: line
                    required property int index
                    readonly property var one: news.rows[index] ?? ["", null]
                    readonly property bool main: !!one[1] || index === 0
                    x: news.from(y + 20); y: 78 + index * Math.min(56, (news.height - 90) / news.rows.length); width: news.width - 50; height: 44
                    enabled: !!one[1]
                    hoverEnabled: true
                    onClicked: one[1]()
                    Slash { x1: 0; y1: 34; x2: 12; y2: 16; thick: line.main ? 6 : 3; glow: line.main }
                    Say { t: root.t; x: 30; width: parent.width - 30; anchors.verticalCenter: parent.verticalCenter; text: line.one[0]; color: line.containsMouse ? root.c.acc : line.main ? root.c.fg : root.c.muted }
                }
            }
        }

        // ---- the way out
        Shard {
            id: out
            place: root.at.leave
            title: "Leave"; sign: "off"
            Tap { x: out.width + out.off - 34 - width; y: 12; size: 20; sign: "x"; onClicked: root.leave() }
            property string told: ""
            Repeater {
                model: [["lock", "lock", () => Switches.lock()], ["moon", "sleep", () => Switches.question("suspend")], ["out", "log out", () => Switches.question("logout")],
                    ["again", "restart", () => Switches.question("reboot")], ["off", "shut down", () => Switches.question("poweroff")], ["key", "all keys", () => board.help = true]]
                Tap {
                    id: way
                    required property var modelData
                    required property int index
                    size: 42; width: 78; height: 70
                    x: out.from(y + 35) - 16 + index % 3 * (out.width - 48) / 3; y: 74 + Math.floor(index / 3) * 84
                    sign: modelData[0]
                    onClicked: modelData[2]()
                    onContainsMouseChanged: out.told = containsMouse ? modelData[1] : ""
                }
            }
            Say { t: root.t; size: 23; x: out.from(y); y: out.height - 46; width: out.width - 50; text: out.told; color: root.c.muted }
        }

        // ==== the question, on her piece: away from what was clicked. "no" comes first.
        MouseArea { visible: really.visible; x: -2000; y: -root.rise; width: 6560; height: root.page[1] + 2 * root.rise; hoverEnabled: true }
        Win {
            id: really
            readonly property var power: ({
                suspend: ["Go to sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on, so this will not work." : "The screen locks first.", "sleep"],
                logout: ["Log out now?", "Every program closes. What is not saved is lost.", "log out"],
                reboot: ["Restart now?", "What is not saved is lost, and downloads stop.", "restart"],
                poweroff: ["Shut down now?", "What is not saved is lost, and downloads stop.", "shut down"]
            })[Switches.ask]
            readonly property var q: board.question ?? (power ? { title: power[0], line: power[1], no: "no, stay", yes: power[2] } : null)
            visible: !!q
            onQChanged: board.sure = false
            t: root.t; c: root.c
            active: true
            title: "really?"
            x: root.tall ? 420 : 1068 + 580 / 2 - width / 2; y: root.tall ? 760 : 720; width: 660; height: 316
            buttons: [["close", () => board.answer(false)]]
            MouseArea { anchors.fill: parent }
            Fox { x: 30; y: 22; high: 108 }
            Big { t: root.t; size: 38; x: 152; y: 18; width: parent.width - 172; text: root.tidy(really.q?.title ?? ""); color: root.c.hot }
            Say { t: root.t; x: 152; y: 74; width: parent.width - 172; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 35; lineHeightMode: Text.FixedHeight; text: really.q?.line ?? ""; color: root.c.fg }
            Row {
                anchors { right: parent.right; rightMargin: 24 }
                y: parent.height - 72
                spacing: 14
                Press { t: root.t; c: root.c; main: !board.sure; text: really.q?.no ?? ""; onClicked: board.answer(false) }
                Press { t: root.t; c: root.c; main: board.sure; text: really.q?.yes ?? ""; onClicked: board.answer(true) }
            }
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
                Key { required property var modelData; required property int index; t: root.t; c: root.c; x: 28 + 500 * (index >> 3); y: 24 + 60 * (index & 7); cap: modelData[0]; label: modelData[1] }
            }
        }
    }
}
