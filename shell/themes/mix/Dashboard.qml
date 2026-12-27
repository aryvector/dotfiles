import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: the whole evening in one scene. She stands between the windows of the old computer, says what matters now, and
// when something is to be closed she asks and the answers are choices. Every window has its key in the corner.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2560)
    readonly property real wide: screen.width / unit
    readonly property real rise: (screen.height / unit - 1440) / 2      // the room above and below on a screen that is less wide
    readonly property var desk: board          // inside a component `board: board` would mean itself
    readonly property int look: Look.light ? 1 : 0
    readonly property string folder: Themes.pictures + "mix/"
    readonly property var scene: t.pictures[decodeURIComponent(Look.picture("mix")).split("/").pop()] ?? t.pictures[t.picture]
    property real openedAt: Date.now()

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 34 * Math.min(screen.height / 1440, screen.width / 2000)      // the bar
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    function same(a, b) { return board.iso(a) === board.iso(b) }
    // What she says while there is no question, the most pressing first: [who, hearts, line].
    readonly property var remarks: {
        const all = [], first = board.programs[0], late = Todo.tasks.filter(task => Todo.late(task)), next = Todo.next;
        if (first?.cpu >= 40) all.push([first.name, first.cpu / 100, `${first.name} takes ${Math.round(first.cpu)} percent. shall we stop it?`]);
        if (late.length) all.push(["to do", 0, late.length === 1 ? `${late[0].what}? it was due.` : `${late.length} things were due.`]);
        if (Pomodoro.running) all.push([Pomodoro.name, 1 - Pomodoro.left / Pomodoro.total, `${Pomodoro.task?.what ?? Pomodoro.about}. i wait here.`]);
        if (next?.time && next.when - board.now < 3 * 3600000 && !Todo.late(next)) all.push(["to do", 0.5, `${next.what} is at ${Settings.time(next.when)}.`]);
        if (her.weather) all.push([her.weather.who, her.weather.hearts, her.weather.line]);
        const full = Stats.disks.find(disk => disk.used / disk.all > 0.9);
        if (full) all.push(["diary", full.used / full.all, `${full.name} is nearly full.`]);
        if (Updates.list.length) all.push(["updates", -1, `${Updates.list.length} ${Updates.list.length === 1 ? "update waits" : "updates wait"}${Updates.restart ? ", then a restart" : ""}.`]);
        return all.length ? all : [[her.hello.who, -1, Todo.tasks.length ? "nothing is urgent. sit with me?" : "nothing to do. sit with me?"]];
    }
    property int turn: 0
    readonly property var said: remarks[turn % remarks.length]
    Her { id: her }

    component Card: Win {
        t: root.t; c: root.c
        active: !!key && board.part === key
        onChosen: board.goTo(key)
    }
    component Entry: Rectangle {       // a field
        id: entry
        property string what
        height: 40
        color: root.c.ink
        border { width: 2; color: root.c.lit }
        BoardField {
            anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
            board: root.desk; what: entry.what
            verticalAlignment: TextInput.AlignVCenter
            color: root.c.fg; selectionColor: root.c.shade; selectedTextColor: root.c.fg
            renderType: Text.NativeRendering
            font { family: root.t.fonts.mono; pixelSize: 22; hintingPreference: Font.PreferNoHinting }
            cursorDelegate: Rectangle { width: 13; color: root.c.fg }
        }
    }

    FocusScope {
        id: face
        x: (root.wide - 2560) / 2 * root.unit
        y: root.rise * root.unit - root.margins.top
        width: 2560; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        Rectangle { x: -2000; y: -root.rise; width: 6560; height: 1440 + 2 * root.rise; color: root.c.ink; MouseArea { anchors.fill: parent; onClicked: board.stop() } }
        Image { x: -(root.wide - 2560) / 2; y: -root.rise; width: root.wide; height: 1440 + 2 * root.rise; source: root.folder + "place/wall.png"; fillMode: Image.PreserveAspectCrop; smooth: false }

        Win {
            t: root.t; c: root.c
            active: true; paper: true
            x: 48; y: 60; width: 2464; height: 1352
            title: "our-day.scn"
            sub: Settings.date(board.now, "dddd d MMMM").toLowerCase() + ", week " + board.week
            icon: "heart"
            buttons: [["list", () => board.help = true], ["close", () => root.leave()]]
            body: root.look ? root.c.paperPale : root.c.deep
            Image {
                source: `${root.folder}place/${root.scene.place[root.look]}.png`
                x: -2 * Math.min(root.scene.at[root.look][0], implicitWidth - 1230); y: -2 * Math.max(0, root.scene.at[root.look][1])
                width: 2 * implicitWidth; height: 2 * implicitHeight
                smooth: false
            }
            Image {
                source: `${root.folder}her/${root.scene.her[root.look]}.png`
                x: 2 * root.scene.wide[root.look] + 16; y: 2 * root.scene.y[root.look]
                width: 2 * implicitWidth; height: 2 * implicitHeight
                smooth: false
                MouseArea { anchors.fill: parent; onClicked: root.turn++ }
            }
        }

        // ==== left. What is to do: each task a star, lit when it is done
        Card {
            id: tasks
            key: "t"
            x: 72; y: 124; width: 570; height: 716
            title: "star.map"
            sub: Todo.tasks.length ? Todo.tasks.length + " left" : "all are lit"
            buttons: [["plus", () => board.write()]]
            onChosen: board.write()
            Rectangle { x: 12; y: 12; width: 542; height: 44; color: root.c.ink; border { width: 2; color: root.c.shade } Mono { t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "+ fri 18:00 call home"; color: root.c.muted } MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.write() } }
            Entry { visible: board.typing === "new"; x: 12; y: 12; width: 542; height: 44; what: "new" }
            Mono { visible: board.typing === "new" && board.meaning; t: root.t; x: 14; y: 62; width: 530; text: "for " + board.meaning; color: root.c.fg }
            ListView {
                id: list
                readonly property int above: board.typing === "new" && board.meaning ? 94 : 64
                y: above; width: parent.width; height: parent.height - above - 6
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
                    readonly property color ink: mine ? root.c.onAcc : done ? root.c.muted : root.c.fg
                    width: ListView.view.width; height: 46
                    Rectangle { anchors { fill: parent; leftMargin: 6; rightMargin: 6; bottomMargin: 2 } color: row.mine ? root.c.acc : over.hovered || row.picked ? root.c.ghost : "transparent" }
                    HoverHandler { id: over }
                    Sign { x: 20; y: 13; name: row.done || tick.containsMouse ? "star" : "open"; ink: row.mine ? root.c.onAcc : row.done ? root.c.fg : root.c.acc }
                    MouseArea { id: tick; width: 50; height: 46; hoverEnabled: true; onClicked: row.done ? Todo.untick(row.task) : Todo.tick(row.task) }
                    Mono { id: due; visible: !row.edits; t: root.t; anchors { right: parent.right; rightMargin: over.hovered ? 48 : 18; verticalCenter: parent.verticalCenter } text: row.done ? "done" : (Todo.late(row.task) ? "late " : "") + board.when(row.task); color: row.mine ? root.c.onAcc : row.soon ? root.c.fg : root.c.muted }
                    Mono { visible: !row.edits; t: root.t; x: 54; anchors.verticalCenter: parent.verticalCenter; width: due.x - x - 14; text: row.task?.what ?? ""; color: row.ink; font.strikeout: row.done; MouseArea { anchors { fill: parent; topMargin: -8; bottomMargin: -8 } cursorShape: Qt.IBeamCursor; onClicked: board.edit(row.task) } }
                    Sign { visible: over.hovered && !row.edits; x: parent.width - 34; y: 16; name: "cross"; ink: row.ink; MouseArea { anchors { fill: parent; margins: -10 } onClicked: Todo.remove(row.task) } }
                    Loader { active: row.edits; x: 48; y: 2; sourceComponent: Entry { width: 504; what: "edit" } }
                }
            }
            Mono { visible: !board.tasks.length; t: root.t; x: 20; y: 80; text: "no star yet. t writes one."; color: root.c.muted }
        }

        // ---- time for one of them
        Card {
            key: "f"
            x: 72; y: 864; width: 570; height: 190
            title: "focus"; sub: Pomodoro.today + " today"
            onChosen: { board.goTo("f"); Pomodoro.toggle() }
            Hand { x: 16; y: 2; size: 46; text: Pomodoro.time; color: root.c.fg }
            Hearts { x: 332; y: 18; count: 6; size: 11; gap: 4; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }
            Mono { t: root.t; x: 336; y: 54; width: 218; text: Pomodoro.begun ? Pomodoro.name : Todo.next ? "next" : "for anything"; color: root.c.muted }
            Mono { t: root.t; x: 20; y: 104; width: 280; text: Pomodoro.task?.what ?? (Pomodoro.begun ? Pomodoro.about : Todo.next?.what ?? ""); color: root.c.fg }
            Row {
                anchors { right: parent.right; rightMargin: 14 }
                y: 98
                spacing: 8
                Press { t: root.t; c: root.c; on: true; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && Todo.next ? Pomodoro.on(Todo.next) : Pomodoro.toggle() }
                Press { visible: Pomodoro.begun; t: root.t; c: root.c; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
            }
        }

        // ---- the note, on her paper
        Item {
            x: 76; y: 1116; width: 562; height: 266
            Paper { anchors.fill: parent }
            MouseArea { anchors.fill: parent; onClicked: board.note() }
            Tag { x: 24; y: -36; c: root.c; text: "n  note"; hearts: board.typing === "note" ? 1 : -1 }
            Mono { t: root.t; anchors { right: parent.right; rightMargin: 24 } y: -30; visible: text; text: Memo.trouble; color: root.c.fg; Rectangle { z: -1; anchors { fill: parent; margins: -6 } color: root.c.bg } }
            Flickable {
                id: leaf
                x: 42; y: 26; width: 496; height: 226
                clip: true
                contentHeight: Math.max(height, note.implicitHeight)
                boundsBehavior: Flickable.StopAtBounds
                BoardText {
                    id: note
                    board: root.desk
                    width: leaf.width; height: leaf.contentHeight
                    color: root.c.paperFg; selectionColor: root.c.paperPale; selectedTextColor: root.c.paperFg
                    renderType: Text.NativeRendering
                    font { family: root.t.fonts.mono; pixelSize: 22; hintingPreference: Font.PreferNoHinting }
                    onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                    cursorDelegate: Rectangle { visible: note.writes; width: 13; color: root.c.paperFg }
                }
            }
            Mono { visible: !Memo.text && board.typing !== "note"; t: root.t; x: 42; y: 26; text: "nothing written yet"; color: root.c.paperSoft }
        }

        // ==== beside it. The month
        Card {
            key: "d"
            x: 666; y: 124; width: 600; height: 442
            title: "days"
            sub: board.typing === "day" ? "" : board.part !== "d" ? "click twice to write" : Settings.date(board.day, "ddd d MMM").toLowerCase() + ": " + (board.on(board.day).filter(task => !task.done).map(task => task.what).join(", ") || "free")
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(by && root.same(new Date(to.getFullYear(), to.getMonth(), board.now.getDate()), board.now) ? new Date() : to) }
            buttons: [["left", () => turn(-1)], ["arr", () => turn(1)]]
            Hand { x: 18; y: 4; size: 24; text: Qt.locale("en").toString(board.day, "MMMM"); color: root.c.fg }
            Mono { visible: board.typing !== "day"; t: root.t; anchors { right: parent.right; rightMargin: 20 } y: 20; text: board.day.getFullYear(); color: root.c.muted }
            Entry { visible: board.typing === "day"; x: 300; y: 8; width: 284; what: "day" }
            Repeater { model: Settings.weekdays; Mono { required property string modelData; required property int index; t: root.t; x: 18 + index * 80; y: 58; width: 80; horizontalAlignment: Text.AlignHCenter; text: modelData; color: root.c.muted } }
            Repeater {
                model: 42
                Rectangle {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    x: 18 + index % 7 * 80; y: 90 + Math.floor(index / 7) * 51; width: 76; height: 47
                    color: one.marked ? root.c.fg : one.today ? root.c.acc : near.containsMouse ? root.c.shade : one.inside ? root.c.ghost : "transparent"
                    border { width: one.picked ? 4 : 0; color: root.c.fg }
                    Mono { t: root.t; anchors.centerIn: parent; text: cell.one.date.getDate(); color: cell.one.marked || cell.one.today ? root.c.ink : cell.one.inside ? root.c.fg : root.c.muted }
                    Hearts { visible: cell.one.tasks > 0; x: 48; y: 2; count: 1; size: 9; value: 1; on: cell.one.marked || cell.one.today ? "on" : "" }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                }
            }
        }

        // ---- the sky, and the rain by the hour
        Win {
            id: sky
            t: root.t; c: root.c
            x: 666; y: 590; width: 600; height: 226
            title: "sky.log"
            icon: "cloud"
            Hand { id: degrees; x: 16; y: 0; size: 32; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" : "?"; color: root.c.fg }
            Mono { t: root.t; x: degrees.x + degrees.width + 6; y: 10; width: 326 - x; text: Weather.now ? Weather.name(Weather.now.current.weather_code) : Weather.place ? "no answer yet" : "no place yet"; color: root.c.fg }
            Mono { t: root.t; x: degrees.x + degrees.width + 6; y: 38; width: 326 - x; text: Weather.feels ? "feels " + Weather.feels : ""; color: root.c.muted }
            Repeater {
                model: Math.min(4, Weather.days.length)
                Item {
                    required property int index
                    readonly property var one: Weather.days[index] ?? Weather.days[0]
                    x: 326 + 66 * index; y: 10
                    Mono { t: root.t; width: 62; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone; text: parent.one.at; color: root.c.muted }
                    Mono { t: root.t; y: 28; width: 62; horizontalAlignment: Text.AlignHCenter; text: parent.one.warm; color: root.c.fg }
                }
            }
            Mono { t: root.t; x: 18; y: 72; width: 560; text: !Weather.now ? "the rain is not known" : Weather.rainWords || "it stays dry"; color: root.c.fg }
            Repeater {
                model: Weather.rain.length
                Item {
                    required property int index
                    readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                    readonly property bool wet: one.rain >= 0.1
                    x: 14 + 48 * index
                    Rectangle { y: 150 - height; x: 4; width: 38; height: parent.wet ? 2 * Math.round(Math.max(6, Math.min(48, parent.one.rain * 20)) / 2) : 4; color: parent.wet ? root.c.lit : root.c.shade }
                    Mono { visible: !Settings.twelve || index % 2 === 0; t: root.t; x: Settings.twelve ? -8 : 0; y: 154; width: Settings.twelve ? 62 : 46; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone; text: parent.one.at; color: parent.wet ? root.c.fg : root.c.muted }
                }
            }
        }
        Town { x: 850; y: 583; width: open ? 380 : 330; t: root.t; size: 22; ink: root.c.muted }

        // ---- the song
        Win {
            t: root.t; c: root.c
            x: 666; y: 840; width: 600; height: 206
            title: "radio"
            sub: Mpris.players.values.length > 1 ? Notifs.clean(Media.player?.identity ?? "", 14).toLowerCase() : "space stops it"
            icon: "note"
            buttons: Mpris.players.values.length > 1 ? [["again", () => { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(Media.player) + 1) % all.length].dbusName }]] : []
            id: radio
            readonly property int down: !Lyrics.here && !Lyrics.line && song.text.length > 22 ? 36 : 0      // a long title takes the room of the words that are not there
            Hand { id: song; x: 16; y: 4; width: 566; height: 38 + radio.down; wrapMode: radio.down ? Text.Wrap : Text.NoWrap; maximumLineCount: radio.down ? 2 : 1; verticalAlignment: Text.AlignVCenter; size: text.length > 18 ? 14 : 18; text: Media.player ? Media.title : "nothing on the air"; color: root.c.fg }
            Mono { t: root.t; x: 18; y: 44 + radio.down; width: 368; text: Media.player ? [Media.time, Media.artist].filter(word => word).join(", ") : "start any player"; color: root.c.muted }
            Seek { x: 16; y: 76 + radio.down; width: 370; t: root.t; c: root.c }
            Mono { t: root.t; x: 18; y: 110; width: 560; text: Lyrics.line || (Lyrics.here ? "…" : ""); color: root.c.fg }
            Mono { t: root.t; x: 18; y: 136; width: 560; text: Lyrics.next; color: root.c.muted }
            Row {
                x: 408; y: 48 + radio.down
                spacing: 8
                Round { c: root.c; paper: false; what: "prev"; opacity: Media.canPrevious ? 1 : 0.4; onClicked: Media.previous() }
                Round { c: root.c; paper: false; what: Media.playing ? "pause" : "play"; opacity: Media.player ? 1 : 0.4; onClicked: Media.toggle() }
                Round { c: root.c; paper: false; what: "ahead"; opacity: Media.canNext ? 1 : 0.4; onClicked: Media.next() }
            }
        }

        // ==== right. The machine
        Win {
            t: root.t; c: root.c
            x: 1864; y: 124; width: 624; height: 262
            title: "status"
            sub: Net.online ? `net ${Net.rate} mb/s, up ${Net.up}` : "no connection"
            icon: "gear"
            Repeater {
                id: machine
                function load(name, load, heat) { return { name, value: load / 100 || 0, says: isNaN(load) ? "not known" : Math.round(load) + "%" + (isNaN(heat) ? "" : " " + Math.round(heat) + "°") } }
                readonly property var rows: [load("focus", Stats.cpu, Stats.cpuHeat), load("dream", Stats.gpu, Stats.gpuHeat), { name: "memory", value: Stats.memory / Math.max(1, Stats.memoryAll), says: `${Stats.memory.toFixed(1)} of ${Math.round(Stats.memoryAll)} gb` },
                    ...Stats.disks.slice(0, 2).map(disk => ({ name: disk.path === "/" ? "diary" : disk.name, value: disk.used / disk.all, says: Math.round(disk.all - disk.used) + " gb free", path: disk.path }))]
                model: rows.length
                Item {
                    id: meter
                    required property int index
                    readonly property var one: machine.rows[index] ?? machine.rows[0]
                    y: 6 + index * 42; width: 620; height: 42
                    Rectangle { visible: open.containsMouse; anchors.fill: parent; color: root.c.ghost }
                    Hand { size: 14; x: 16; y: 5; width: 134; text: meter.one.name; color: root.c.fg }
                    Hearts { x: 156; anchors.verticalCenter: parent.verticalCenter; size: 13; count: 7; gap: 2; value: Math.round(28 * meter.one.value) / 28 }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: meter.one.says; color: root.c.muted }
                    MouseArea { id: open; anchors.fill: parent; enabled: !!meter.one.path; hoverEnabled: enabled; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", meter.one.path]) } }
                }
            }
        }

        // ---- who keeps it busy
        Card {
            key: "p"
            x: 1864; y: 410; width: 624; height: 314
            title: "company"; sub: "del sends one home"
            Mono { visible: !board.programs.length; t: root.t; x: 18; y: 14; text: "counting"; color: root.c.muted }
            Repeater {
                model: Math.min(5, board.programs.length)
                Item {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    readonly property bool mine: board.part === "p" && board.at === index
                    readonly property color ink: mine ? root.c.onAcc : root.c.fg
                    y: 6 + index * 53; width: 620; height: 53
                    Rectangle { anchors { fill: parent; leftMargin: 6; rightMargin: 6; bottomMargin: 2 } color: work.mine ? root.c.acc : over.containsMouse ? root.c.ghost : "transparent" }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    Emblem { x: 16; y: 8; width: 36; height: 36; t: root.t; on: work.mine; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                    Mono { t: root.t; x: 66; anchors.verticalCenter: parent.verticalCenter; width: 160; text: work.one?.name ?? ""; color: work.ink }
                    Hearts { x: 232; anchors.verticalCenter: parent.verticalCenter; size: 11; gap: 3; value: Math.min(1, (work.one?.cpu ?? 0) / 100); on: work.mine ? "on" : "" }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 154; verticalCenter: parent.verticalCenter } text: Math.round(work.one?.cpu ?? 0) + "%"; color: work.ink }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 52; verticalCenter: parent.verticalCenter } text: (work.one?.memory ?? 0).toFixed(1) + " gb"; color: work.mine ? root.c.onAcc : root.c.muted }
                    Sign { x: 584; y: 18; name: "cross"; ink: cut.containsMouse ? root.c.fg : work.mine ? root.c.onAcc : root.c.muted; MouseArea { id: cut; anchors { fill: parent; margins: -14 } hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } } }
                }
            }
        }

        // ---- how loud each is
        Card {
            key: "v"
            x: 1864; y: 748; width: 624; height: 222
            title: "voices"; sub: Audio.name(Audio.speaker).toLowerCase()
            buttons: Audio.speakers.length > 1 ? [["speaker", () => board.output()]] : []
            Repeater {
                model: Math.min(4, board.voices.length)
                Item {
                    id: voice
                    required property int index
                    readonly property int place: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                    readonly property var one: board.voices[place] ?? null
                    readonly property bool mine: board.part === "v" && board.at === place
                    visible: !!one
                    y: 6 + index * 43; width: 620; height: 43
                    Rectangle { anchors { fill: parent; leftMargin: 6; rightMargin: 6; bottomMargin: 2 } color: voice.mine ? root.c.shade : "transparent" }
                    Mono { t: root.t; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 154; text: voice.one?.name ?? ""; color: root.c.fg }
                    Track { x: 180; anchors.verticalCenter: parent.verticalCenter; width: 330; t: root.t; c: root.c; dim: voice.one?.muted ?? false; value: voice.one?.volume ?? 0; onMoved: value => { board.goTo("v"); board.at = voice.place; board.loud(voice.one, value) } }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: voice.one?.muted ? "muted" : Math.round(100 * (voice.one?.volume ?? 0)); color: voice.one?.muted ? root.c.muted : root.c.fg; MouseArea { anchors { fill: parent; margins: -10 } onClicked: board.mute(voice.one) } }
                }
            }
        }

        // ---- the last pictures
        Card {
            key: "s"
            x: 1864; y: 994; width: 624; height: 232
            title: "album"
            sub: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "newest " + board.shots[0].when : "no pictures yet")
            buttons: [["folder", () => Shots.show()]]
            Repeater {
                model: Math.min(3, board.shots.length)
                Rectangle {
                    id: photo
                    required property int index
                    readonly property int place: (board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0) + index
                    readonly property var one: board.shots[place] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: 14 + index * 200; y: 14; width: 192; height: 130
                    color: root.c.ink
                    border { width: 4; color: mine ? root.c.fg : root.c.shade }
                    Image { anchors { fill: parent; margins: 4 } source: photo.one?.url ?? ""; sourceSize.width: 400; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    Mono { t: root.t; y: 134; width: parent.width; text: photo.one?.when ?? ""; color: photo.mine ? root.c.fg : root.c.muted }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.place } onDoubleClicked: board.run() }
                }
            }
        }

        // ---- the updates
        Card {
            key: "u"
            x: 1864; y: 1250; width: 624; height: 126
            title: "updates"
            sub: Updates.busy ? "looking" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "not known" : Updates.list.length ? "" : "nothing new"
            Hand { x: 16; y: 14; size: 24; width: 400; text: Updates.list.length ? Updates.list.length + (Updates.list.length === 1 ? " waits" : " wait") : Updates.state === "known" ? "up to date" : "?"; color: root.c.fg; MouseArea { anchors.fill: parent; enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") } }
            Mono { visible: Updates.list.length > 0 && Updates.restart; t: root.t; anchors { right: parent.right; rightMargin: 162 } y: 30; text: "then a restart"; color: root.c.muted }
            Press { visible: Updates.list.length > 0; t: root.t; c: root.c; anchors { right: parent.right; rightMargin: 14 } y: 20; on: true; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
        }

        // ==== what she says, and what she asks
        Says {
            readonly property var q: board.question
            t: root.t; c: root.c
            x: 696; y: q ? 1010 : 1090; width: 1130; height: q ? 254 : 184
            rows: q ? 1 : 2
            who: q ? "really" : root.said[0]; hearts: q ? -1 : root.said[1]
            line: q?.title ?? root.said[2]
            small: q ? "" : root.remarks.length > 1 ? `${root.turn % root.remarks.length + 1} of ${root.remarks.length}` : ""
            rounds: q ? [] : [["menu", () => board.help = true], ["next", () => root.turn++], ["skip", () => root.leave()]]
            Mono { visible: !!parent.q; t: root.t; x: 54; y: 94; width: 1030; text: parent.q?.line ?? ""; color: root.c.paperSoft }
            Row {
                visible: !!parent.q
                x: 54; y: 146
                spacing: 20
                component Answer: Item {
                    property alias text: button.text
                    property bool on: false
                    signal clicked
                    width: button.width + 44; height: 60
                    Hearts { visible: parent.on; anchors.verticalCenter: parent.verticalCenter; count: 1; size: 13; value: 1; on: Look.light ? "lit" : ""; paper: true }
                    Press { id: button; x: 44; t: root.t; c: root.c; paper: true; height: 60; width: implicitWidth + 20; on: parent.on; onClicked: parent.clicked() }
                }
                Answer { on: !board.sure; text: board.question?.no ?? ""; onClicked: board.answer(false) }
                Answer { on: board.sure; text: board.question?.yes ?? ""; onClicked: board.answer(true) }
            }
            Mono { visible: !!parent.q; t: root.t; x: 54; y: 218; text: "← → choose, enter does it, esc is no"; color: root.c.paperSoft }
        }

        // ==== the eight switches, as keys
        Repeater {
            model: 8
            Item {
                id: key
                required property int index
                readonly property var one: board.switches[index]
                readonly property color ink: one.on ? root.c.paper : root.c.paperFg
                x: 672 + index * 148; y: 1292; width: 144; height: 96
                opacity: one.here ? 1 : 0.5
                Art { name: key.one.on ? "key1" : over.containsMouse ? "key2" : "key0"; paper: true; y: over.pressed ? 2 : 0 }
                Mono { t: root.t; x: 14; y: 10; text: key.index + 1; color: key.ink }
                Sign { x: 104; y: 24 - height / 2; name: ({ bluetooth: "bt", vpn: "shield", night: "moon", light: "sun", awake: "cup", power: "ahead" })[key.one.name] ?? key.one.name; ink: key.ink }
                Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 34; width: Math.min(implicitWidth, 132); text: ({ night: "night", light: "day look" })[key.one.name] ?? key.one.label; color: key.ink }
                Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 60; width: Math.min(implicitWidth, 128); text: !key.one.here ? "none" : key.one.name === "power" ? key.one.detail : key.one.on ? "on" : "off"; color: key.ink }
                MouseArea { id: over; anchors.fill: parent; enabled: key.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? key.one.more() : key.one.press() }
            }
        }

        // ---- the keys
        MouseArea { visible: board.help; x: -2000; y: -root.rise; width: 6560; height: 1440 + 2 * root.rise; hoverEnabled: true; onClicked: board.help = false; Rectangle { anchors.fill: parent; color: root.c.ink; opacity: 0.75 } }
        Win {
            visible: board.help
            t: root.t; c: root.c
            active: true
            x: 700; y: 380; width: 1160; height: 560
            title: "keys"; sub: "any key closes this"
            icon: "key"
            Repeater {
                model: board.keys
                Key {
                    required property var modelData
                    required property int index
                    t: root.t; c: root.c
                    x: 40 + 560 * (index >> 3); y: 36 + 60 * (index & 7)
                    keys: [modelData[0]]; label: modelData[1]
                }
            }
        }
    }
}
