import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: sheets that hang on the wire, the song, the tasks, the day and the machine, and a second wire below them with the
// eight switches. The sheet that has the keys is lit. Super+Shift+X or a click on the clock opens it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool upright: screen.width < screen.height      // two sheets beside each other and not four
    readonly property real strip: 48 * Math.min(screen.height / 1440, screen.width / 2000)      // the bar
    readonly property real unit: upright ? Math.min(screen.width / 1400, screen.height / 2700) : Math.min(screen.height / 1440, screen.width / 2200)
    readonly property real wide: screen.width / unit
    readonly property real high: (screen.height - strip) / unit
    readonly property bool low: t.bar.edge === "bottom"
    readonly property int gap: 32
    readonly property int tall: 1130            // of one column of sheets
    readonly property real column: upright ? (wide - 96 - gap) / 2 : (wide - 96 - 3 * gap) / 4
    readonly property var desk: board          // inside a component `board: board` would mean itself
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: low ? 0 : strip; bottom: low ? strip : 0 }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { up.reload() } }
    readonly property int minutes: Math.floor(parseFloat(up.text()) / 60) || 0

    component Quiet: Mono { t: root.t; color: root.c.muted; font.pixelSize: 14 }
    component Said: Mono { t: root.t; color: root.c.fg }
    component Cap: Key { t: root.t; c: root.c; button: true }
    // A sheet. One of the first row hangs on the bar, the ones below on the sheet above them.
    component Sheet: Frame {
        id: sheet
        property string part
        t: root.t; c: root.c
        flat: !part || board.part !== part
        hook: root.low ? -1 : width / 2
        drop: y > 0 ? root.gap : 40
        width: root.column
        MouseArea { width: parent.width; height: sheet.height - 40; onClicked: board.stop() }
    }
    // The head of a part with its key.
    component Part: Item {
        id: part
        property string name
        property alias text: head.text
        property alias more: head.more
        property alias calm: head.calm
        property alias opens: head.opens
        property alias turns: head.turns
        signal clicked
        signal turned(int by)
        width: parent?.width ?? 0
        height: 45
        Cap { y: 10; keys: [part.name]; lit: board.part === part.name; onClicked: part.name === "t" ? board.write() : part.name === "n" ? board.note() : board.goTo(part.name) }
        Dashes { y: 44; width: 34; height: 1; color: root.c.muted }
        Head { id: head; x: 34; width: parent.width - 34; t: root.t; c: root.c; onClicked: part.clicked(); onTurned: by => part.turned(by) }
    }
    component Field: BoardField {
        id: field
        board: root.desk
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.fg; selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
        font { family: root.t.fonts.mono; pixelSize: 16 }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 9; color: root.c.acc; opacity: 0.8 }
    }
    component Mine: Rectangle { x: -12; width: parent.width + 24; height: parent.height; color: root.c.ghost; border { width: 1; color: root.c.acc } }      // the line that has the keys

    FocusScope {
        id: ground
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        Ground { c: root.c; anchors.fill: parent }
        MouseArea { anchors.fill: parent; onClicked: board.stop() }

        Item {
            id: one
            x: 48; y: 40
            // ---- the song
            Sheet {
                id: song
                readonly property var player: Media.player
                height: 558
                Head { t: root.t; c: root.c; text: Media.playing || !song.player ? "now playing" : "paused"; more: Mpris.players.values.length > 1 ? Notifs.clean(song.player?.identity ?? "", 20).toLowerCase() : song.player ? "" : "nothing"; calm: !song.player; opens: Mpris.players.values.length > 1
                    onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(song.player) + 1) % all.length].dbusName } }      // the next one that can play
                Rectangle {
                    y: 62
                    width: 196; height: 196
                    color: root.c.card
                    border { width: 1; color: root.c.muted }
                    Figure { t: root.t; anchors.centerIn: parent; text: "♪"; color: root.c.muted; font.pixelSize: 96 }
                    Image { anchors { fill: parent; margins: 1 } source: Media.cover; sourceSize: Qt.size(392, 392); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
                Column {
                    x: 220; y: 58
                    width: parent.width - x
                    spacing: 6
                    Figure { t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; text: Media.title || "nothing is playing"; color: root.c.fg; font.pixelSize: 32 }
                    Said { width: parent.width; text: song.player ? Media.artist || "unknown artist" : "" }
                    Quiet { width: parent.width; text: song.player ? Media.album : "play a song and it shows here" }
                }
                Row {
                    visible: !!song.player
                    x: 220; y: 218
                    spacing: 10
                    Press { t: root.t; c: root.c; text: "|<"; opacity: Media.canPrevious ? 1 : 0.5; onClicked: Media.previous() }
                    Press { t: root.t; c: root.c; text: Media.playing ? "pause" : "play"; on: true; onClicked: Media.toggle() }
                    Press { t: root.t; c: root.c; text: ">|"; opacity: Media.canNext ? 1 : 0.5; onClicked: Media.next() }
                }
                Track {
                    visible: song.player?.lengthSupported ?? false
                    t: root.t; c: root.c
                    y: 292
                    width: parent.width - 150
                    value: song.player?.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0
                    fixed: !song.player?.canSeek
                    onMoved: v => song.player.position = v * song.player.length
                }
                Said { visible: !!song.player; anchors.right: parent.right; y: 287; text: Media.time }
                Dot { visible: Lyrics.here; t: root.t; y: 324; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; text: Lyrics.line || "♪"; color: root.c.fg; font.pixelSize: 32 }
                Quiet { visible: Lyrics.here; y: 420; width: parent.width; text: Lyrics.next }
                // what came out of the speaker in the last five seconds
                Repeater {
                    model: 64
                    Rectangle {
                        required property int index
                        readonly property real pitch: parent.width / 64
                        readonly property int high: 4 * Math.max(1, Math.round((Lyrics.here ? 16 : 44) * Math.sqrt(Media.wave[index])))
                        x: Math.round(pitch * index); y: 516 - high
                        width: Math.round(pitch) - 3; height: high
                        color: Media.playing ? root.c.tone : root.c.line
                    }
                }
            }
            // ---- how loud each one is
            Sheet {
                id: loud
                part: "v"
                y: song.height + root.gap; height: 276
                Part { name: "v"; text: "loudness"; more: Audio.speaker ? Audio.name(Audio.speaker).toLowerCase() : "no speaker"; opens: Audio.speakers.length > 1; onClicked: board.output() }
                Repeater {
                    model: Math.min(4, board.voices.length)
                    Item {
                        id: voice
                        required property int index
                        readonly property int nth: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                        readonly property var one: board.voices[nth] ?? null
                        function mine() { board.goTo("v"); board.at = nth }
                        visible: !!one?.node
                        y: 58 + 44 * index; width: parent.width; height: 42
                        Mine { visible: board.part === "v" && board.at === voice.nth }
                        Said { width: 128; anchors.verticalCenter: parent.verticalCenter; text: (voice.one?.name ?? "").toLowerCase(); color: mute.containsMouse ? root.c.acc : root.c.fg; MouseArea { id: mute; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: board.mute(voice.one) } }
                        Track { t: root.t; c: root.c; x: 140; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 70; value: voice.one?.volume ?? 0; dim: voice.one?.muted ?? false; onMoved: value => { voice.mine(); board.loud(voice.one, value) } }
                        Said { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: voice.one?.muted ? "muted" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; color: voice.one?.muted ? root.c.muted : root.c.fg }
                    }
                }
            }
            // ---- the last pictures
            Sheet {
                id: photos
                part: "s"
                y: loud.y + loud.height + root.gap; height: root.tall - y
                Part { name: "s"; text: "screenshots"; more: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "" : "none yet"); calm: !board.shot }
                Repeater {
                    model: Math.min(3, board.shots.length)
                    Item {
                        id: photo
                        required property int index
                        readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                        readonly property var one: board.shots[first + index] ?? null
                        readonly property bool mine: !!one && board.shot === one
                        x: index * (width + 14); y: 60; width: (parent.width - 28) / 3; height: 120
                        Rectangle { visible: photo.mine; x: 6; y: 6; width: parent.width; height: 90; color: root.c.dim }
                        Image { width: parent.width; height: 90; source: photo.one?.url ?? ""; sourceSize.width: 360; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        Rectangle { width: parent.width; height: 90; color: "transparent"; border { width: photo.mine ? 3 : 1; color: photo.mine ? root.c.acc : root.c.muted } }
                        Quiet { y: 100; width: parent.width; text: photo.one?.when ?? ""; color: photo.mine ? root.c.fg : root.c.muted }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                    }
                }
            }
        }

        Item {
            x: 48 + root.column + root.gap; y: 40
            // ---- to do
            Sheet {
                id: todo
                part: "t"
                height: 700
                Part { name: "t"; text: "to do"; more: (Todo.tasks.length ? Todo.tasks.length + " left" : "nothing left") + (list.below > 0 ? `, ${list.below} more below` : ""); calm: !Todo.tasks.length }
                Rectangle {
                    id: fresh
                    readonly property bool on: board.typing === "new"
                    y: 58; width: parent.width; height: 42
                    color: "transparent"
                    border { width: 1; color: on ? root.c.acc : root.c.line }
                    Said { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: root.c.acc; font { pixelSize: 18; bold: true } }
                    Said { visible: !fresh.on || !board.draft; x: 40; anchors.verticalCenter: parent.verticalCenter; text: fresh.on ? "fri 18:00 call home" : "tomorrow 9:30 dentist"; color: root.c.muted }
                    MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                    Field { x: 40; width: told.x - x - 10; height: parent.height; what: "new" }
                    Rectangle { id: told; visible: fresh.on && !!board.draft; anchors { right: parent.right; rightMargin: 7 } y: 7; width: visible ? read.implicitWidth + 18 : 0; height: 28; color: root.c.acc; Mono { id: read; t: root.t; anchors.centerIn: parent; text: board.meaning || "enter adds it"; color: root.c.onAcc; font.pixelSize: 14 } }
                }
                Said { visible: !board.tasks.length; y: 118; text: "nothing left to do" }
                ListView {
                    id: list
                    readonly property int below: board.tasks.length - Math.round((contentY + height) / 42)
                    readonly property int at: board.part === "t" ? board.at : -1
                    x: -12; y: 110; width: parent.width + 24; height: 546
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: board.tasks.length          // a number: the list stays where it is when one changes
                    onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                    delegate: Item {
                        id: line
                        required property int index
                        width: list.width; height: 42
                        Item {
                            id: job
                            readonly property var task: board.tasks[line.index] ?? null
                            readonly property bool done: task?.done ?? false
                            readonly property bool edits: board.typing === "edit" && board.edited === task
                            x: 12; width: list.width - 24; height: 42
                            HoverHandler { id: over }
                            Mine { visible: !!job.task && board.task === job.task && !fresh.on }
                            Rectangle {
                                y: 11; width: 20; height: 20
                                color: job.done ? root.c.muted : box.containsMouse ? root.c.acc : "transparent"
                                border { width: 2; color: job.done ? root.c.muted : job.task === Todo.next ? root.c.acc : root.c.fg }
                                Mono { visible: job.done; t: root.t; anchors.centerIn: parent; text: "×"; color: root.c.bg; font { pixelSize: 18; bold: true } }
                                MouseArea { id: box; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                            }
                            Said {
                                visible: !job.edits
                                x: 36; anchors.verticalCenter: parent.verticalCenter; width: when.x - x - 12
                                text: job.task?.what ?? ""
                                color: job.done ? root.c.muted : words.containsMouse ? root.c.acc : root.c.fg
                                font.strikeout: job.done
                                MouseArea { id: words; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                            }
                            Loader { active: job.edits; x: 36; width: when.x - x - 18; height: 42; sourceComponent: Field { what: "edit" } }
                            Quiet { id: when; x: parent.width - 34 - implicitWidth; anchors.verticalCenter: parent.verticalCenter; text: job.edits ? board.meaning || "enter keeps it" : job.done ? "done" : (Todo.late(job.task) ? "late, " : "") + board.when(job.task); color: job.edits || !job.done && (job.task === Todo.next || Todo.late(job.task)) ? root.c.acc : root.c.muted }
                            Cross { visible: over.hovered && !job.edits; t: root.t; c: root.c; anchors { right: parent.right; rightMargin: -4; verticalCenter: parent.verticalCenter } onClicked: Todo.remove(job.task) }
                        }
                    }
                }
            }
            // ---- the note
            Sheet {
                id: paper
                part: "n"
                y: todo.height + root.gap; height: root.tall - y
                Part { name: "n"; text: "note"; more: Memo.trouble || (board.typing === "note" ? "kept" : ""); calm: true }
                Said { visible: !Memo.text && board.typing !== "note"; y: 62; text: "nothing written yet"; color: root.c.muted }
                MouseArea { y: 46; width: parent.width; height: leaf.height + 14; enabled: board.typing !== "note"; cursorShape: Qt.IBeamCursor; onClicked: board.note() }
                Flickable {
                    id: leaf
                    y: 60; width: parent.width; height: paper.height - 100
                    clip: true
                    interactive: contentHeight > height
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: leaf.width; height: leaf.contentHeight
                        color: root.c.fg; selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
                        font { family: root.t.fonts.mono; pixelSize: 17 }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Rectangle { visible: note.writes; width: 9; color: root.c.acc; opacity: 0.8 }
                    }
                }
            }
        }

        Item {
            x: root.upright ? 48 : 48 + 2 * (root.column + root.gap); y: root.upright ? 40 + root.tall + root.gap : 40
            // ---- the sky
            Sheet {
                id: sky
                z: 1            // the towns lie over what is under them
                height: 370
                hook: root.low && !root.upright ? -1 : width / 2
                Head { t: root.t; c: root.c; text: "sky"; more: Weather.now ? "open-meteo" : ""; calm: true }
                Sky { t: root.t; c: root.c; y: 45; width: parent.width }
            }
            // ---- the days
            Sheet {
                id: days
                readonly property real cell: (width - 40) / 7
                function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
                part: "d"
                y: sky.height + root.gap; height: 482
                Part { name: "d"; text: "week " + board.week; more: Settings.date(board.day, "MMMM yyyy").toLowerCase(); turns: true; onTurned: by => days.turn(by) }
                Repeater { model: Settings.weekdays; Quiet { required property string modelData; required property int index; x: index * days.cell; y: 58; width: days.cell; horizontalAlignment: Text.AlignHCenter; text: modelData } }
                Repeater {
                    model: 42
                    Rectangle {
                        id: cell
                        required property int index
                        readonly property var one: board.month[index]
                        readonly property bool lit: one.today || one.marked
                        x: Math.round(index % 7 * days.cell); y: 84 + Math.floor(index / 7) * 50
                        width: Math.round(days.cell); height: 48
                        color: lit ? root.c.acc : near.containsMouse ? root.c.ghost : "transparent"
                        border { width: one.picked ? 2 : 0; color: lit ? root.c.fg : root.c.acc }
                        Said { anchors.centerIn: parent; text: cell.one.date.getDate(); color: cell.lit ? root.c.onAcc : cell.one.inside ? root.c.fg : root.c.muted; font { pixelSize: 17; bold: cell.lit } }
                        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 38; spacing: 3; Repeater { model: Math.min(4, cell.one.tasks); Rectangle { width: 6; height: 4; color: cell.lit ? root.c.onAcc : root.c.tone } } }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                    }
                }
                // what stands on the day that is chosen, and the line to write on it
                Rectangle {
                    id: plan
                    readonly property bool on: board.typing === "day"
                    readonly property var there: board.on(board.day).filter(task => !task.done)
                    y: 396; width: parent.width; height: 42
                    color: "transparent"
                    border { width: 1; color: on ? root.c.acc : root.c.line }
                    MouseArea { anchors.fill: parent; enabled: !plan.on; cursorShape: Qt.IBeamCursor; onClicked: board.open(board.day) }
                    Quiet { id: dated; x: 14; anchors.verticalCenter: parent.verticalCenter; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase(); color: root.c.acc }
                    Field { x: dated.x + dated.width + 14; width: parent.width - x - 10; height: parent.height; what: "day" }
                    Said { visible: !plan.on; x: dated.x + dated.width + 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 10; text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free, enter writes on it" : "nothing planned") }
                }
            }
            // ---- the focus
            Sheet {
                id: focus
                part: "f"
                y: days.y + days.height + root.gap; height: root.tall - y
                Part { name: "f"; text: "focus"; more: Pomodoro.running ? "until " + Settings.time(new Date(Date.now() + Pomodoro.left * 1000)) : Pomodoro.begun ? "waits" : Pomodoro.today + " today"; calm: !Pomodoro.running }
                Figure { id: left; t: root.t; y: 50; text: Pomodoro.time; color: root.c.fg }
                Said { x: left.width + 22; y: 60; width: parent.width - x; text: root.main ? root.main.what : Pomodoro.begun ? "the clock is running" : "nothing on the list" }
                Row {
                    x: left.width + 22; y: 90
                    spacing: 10
                    Press { t: root.t; c: root.c; height: 36; on: true; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                    Press { t: root.t; c: root.c; height: 36; visible: Pomodoro.begun; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                }
                Track { t: root.t; c: root.c; y: 144; width: parent.width; fixed: true; value: Pomodoro.begun ? 1 - Pomodoro.left / Pomodoro.total : 0 }
            }
        }

        Item {
            x: root.upright ? 48 + root.column + root.gap : 48 + 3 * (root.column + root.gap); y: root.upright ? 40 + root.tall + root.gap : 40
            // ---- the machine: a number, and the last two minutes of it
            Sheet {
                id: machine
                readonly property var rows: [
                    { name: "processor", text: isNaN(Stats.cpu) ? "…" : Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°c", past: Stats.past.cpu },
                    { name: "graphics", text: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°c", past: Stats.past.gpu },
                    { name: "memory", text: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory }]
                height: 456
                Head { t: root.t; c: root.c; text: "machine"; more: "up " + (root.minutes >= 1440 ? Math.floor(root.minutes / 1440) + " d " : "") + (root.minutes >= 60 ? Math.floor(root.minutes / 60) % 24 + " h " : "") + root.minutes % 60 + " min"; calm: true }
                Repeater {
                    model: 3          // a number: a meter stays while its words change
                    Item {
                        id: gauge
                        required property int index
                        readonly property var one: machine.rows[index]
                        y: 54 + 122 * index; width: parent.width; height: 116
                        Quiet { y: 4; text: gauge.one.name }
                        Quiet { y: 24; text: gauge.one.note }
                        Figure { t: root.t; y: 44; text: gauge.one.text; color: root.c.fg; font.pixelSize: 48 }
                        Repeater {
                            model: 40
                            Rectangle {
                                required property int index
                                readonly property real pitch: (gauge.width - 140) / 40
                                readonly property int high: 4 + 4 * Math.round((gauge.one.past?.[index + 20] ?? 0) / 100 * 25)
                                x: 140 + Math.round(pitch * index); y: 112 - high
                                width: Math.round(pitch) - 3; height: high
                                color: index === 39 ? root.c.tone : root.c.dim
                            }
                        }
                    }
                }
            }
            // ---- who works in it
            Sheet {
                id: works
                part: "p"
                y: machine.height + root.gap; height: 340
                Part { name: "p"; text: "programs"; more: board.programs.length ? "x asks first" : "counting"; calm: true }
                Repeater {
                    model: board.programs.length
                    Item {
                        id: work
                        required property int index
                        readonly property var one: board.programs[index] ?? null
                        readonly property real load: one?.cpu ?? 0
                        visible: !!one
                        y: 52 + 50 * index; width: parent.width; height: 48
                        HoverHandler { id: on }
                        Mine { visible: board.part === "p" && board.at === work.index }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                        Emblem { y: 8; width: 32; height: 32; t: root.t; c: root.c; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                        Said { x: 46; anchors.verticalCenter: parent.verticalCenter; width: 122; text: (work.one?.name ?? "").toLowerCase(); color: on.hovered ? root.c.acc : root.c.fg }
                        Seg { c: root.c; x: 174; anchors.verticalCenter: parent.verticalCenter; count: Math.floor((parent.width - x - 170) / 14); width: implicitWidth; lit: Math.min(count, Math.ceil(work.load / 100 * count - 0.01)); ink: work.load > 80 ? root.c.rec : root.c.tone }
                        Said { x: parent.width - 162; width: 48; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: Math.round(work.load) + "%"; color: work.load > 80 ? root.c.rec : root.c.fg }
                        Quiet { x: parent.width - 108; width: 74; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                        Cross { t: root.t; c: root.c; anchors { right: parent.right; rightMargin: -4; verticalCenter: parent.verticalCenter } onClicked: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                    }
                }
            }
            // ---- the disks, where a click opens one, the net and what waits
            Sheet {
                part: "u"
                y: works.y + works.height + root.gap; height: root.tall - y
                Head { t: root.t; c: root.c; text: "disks"; more: Net.online ? "net ↓ " + Net.rate + " mb/s" : "no net"; calm: !Net.online }
                Repeater {
                    model: Math.min(3, Stats.disks.length)
                    Item {
                        id: disk
                        required property int index
                        readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                        y: 54 + 42 * index; width: parent.width; height: 42
                        Said { anchors.verticalCenter: parent.verticalCenter; width: 150; text: disk.one.path === "/" ? "system" : disk.one.name.toLowerCase(); color: opens.containsMouse ? root.c.acc : root.c.fg }
                        Seg { c: root.c; x: 166; anchors.verticalCenter: parent.verticalCenter; count: Math.floor((parent.width - x - 130) / 14); width: implicitWidth; lit: Math.round(count * disk.one.used / disk.one.all) }
                        Quiet { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                        MouseArea { id: opens; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                    }
                }
                Item {
                    y: 190; width: parent.width; height: 40
                    Cap { id: ucap; anchors.verticalCenter: parent.verticalCenter; keys: ["u"]; lit: board.part === "u"; onClicked: board.goTo("u") }
                    Said { x: ucap.width + 12; anchors.verticalCenter: parent.verticalCenter; width: (install.visible ? install.x - 10 : parent.width) - x; text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : "") }
                    Press { id: install; t: root.t; c: root.c; visible: Updates.list.length > 0; anchors.right: parent.right; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
                }
            }
        }

        // ---- the second wire: the switches hang on it, dashed ones are off
        Item {
            id: wire
            readonly property int across: root.upright ? 4 : 8      // upright: the second four hang below the first
            readonly property real each: (width - (across - 1) * 20) / across
            x: 48; y: 40 + (root.upright ? 2 * root.tall + root.gap : root.tall) + 34
            width: root.wide - 96
            Rectangle { x: -48; width: root.wide; height: 2; color: root.c.wire }
            Repeater {
                model: 8
                Item {
                    id: sw
                    required property int index
                    readonly property var one: board.switches[index]
                    readonly property color ink: one.on ? root.c.onAcc : root.c.fg
                    readonly property bool under: index >= wire.across
                    x: Math.round(index % wire.across * (wire.each + 20)); y: under ? 136 : 24
                    width: Math.round(wire.each); height: 72
                    opacity: one.here ? 1 : 0.5
                    Rectangle { x: parent.width / 2 - 1; y: -height; width: 2; height: sw.under ? 40 : 22; color: sw.one.on ? root.c.wire : root.c.muted }
                    Rectangle { visible: !sw.under; x: parent.width / 2 - 5; y: -26; width: 10; height: 8; color: sw.one.on ? root.c.wire : root.c.muted }
                    Rectangle { visible: sw.one.on; x: 8; y: 8; width: parent.width; height: parent.height; color: root.c.dim }
                    Rectangle { anchors.fill: parent; color: sw.one.on ? root.c.acc : hit.containsMouse ? root.c.ghost : root.c.bg }
                    Dashed { visible: !sw.one.on; anchors.fill: parent; color: root.c.muted }
                    Dot { t: root.t; x: 16; anchors.verticalCenter: parent.verticalCenter; text: sw.index + 1; color: sw.ink; font.pixelSize: 48 }
                    Said { x: 60; y: 14; width: parent.width - x - 8; text: sw.one.label; color: sw.ink; font.bold: true }
                    Quiet { x: 60; y: 38; width: parent.width - x - 8; text: sw.one.detail.replace("mullvad · ", ""); color: sw.one.on ? root.c.onAcc : root.c.muted }
                    MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
                }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 48 }
            y: root.high - 40
            spacing: 24
            Cap { keys: ["?"]; label: "all keys"; onClicked: board.help = true }
            Cap { keys: ["esc"]; label: "close"; onClicked: root.leave() }
        }

        // ---- over it all: the question, or the keys
        Rectangle { visible: board.help || !!board.question; anchors.fill: parent; color: Qt.alpha(root.c.bg, 0.75); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Frame {
            id: slip
            readonly property var q: board.question
            t: root.t; c: root.c
            visible: board.help || !!q
            hook: width / 2; drop: y
            x: Math.round((parent.width - width) / 2); y: q ? 520 : 400
            width: q ? 760 : 900; height: q ? 238 : 500
            Dot { t: root.t; x: 20; y: 14; width: parent.width - 40; text: slip.q ? slip.q.title : "every key"; color: root.c.fg; font.pixelSize: 32 }
            Said { visible: !!slip.q; x: 20; y: 78; width: parent.width - 40; text: slip.q?.line ?? ""; color: root.c.muted }
            Row {
                x: 20; y: 130
                spacing: 12
                Repeater {
                    model: slip.q ? [slip.q.no, slip.q.yes] : []
                    Press {
                        id: answer
                        required property string modelData
                        required property int index
                        t: root.t; c: root.c
                        on: board.sure === (index === 1); text: modelData
                        HoverHandler { onHoveredChanged: if (hovered) board.sure = answer.index === 1 }
                        onClicked: board.answer(index === 1)
                    }
                }
            }
            Repeater {
                model: slip.q ? [] : board.keys
                Row {
                    id: tip
                    required property var modelData
                    required property int index
                    x: 20 + 420 * (index >> 3); y: 86 + 46 * (index & 7)
                    spacing: 14
                    Key { t: root.t; c: root.c; keys: [tip.modelData[0]] }
                    Said { height: 24; verticalAlignment: Text.AlignVCenter; text: tip.modelData[1] }
                }
            }
        }
    }
}
