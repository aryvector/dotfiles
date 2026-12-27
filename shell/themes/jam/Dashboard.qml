import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "words.js" as Words

// The dashboard: the table is laid with the checked cloth and everything has its place. The time on toast, the list, the song as
// toast on a plate, the days, a napkin to write on, the switches as biscuits with jam in them, the sky as a menu, and the machine as
// jars. Super+Shift+X or a click on the clock; Esc or a click on the bare cloth closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // as the bar
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    readonly property bool upright: wide < 0.8 * high
    readonly property size table: upright ? Qt.size(1824, 2240) : Qt.size(2560, 1440)
    readonly property real fits: Math.min(1, wide / table.width, high / table.height)     // a screen that is less wide gets all of it smaller
    readonly property var desk: board          // inside a component `board: board` would mean itself
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: Math.round(60 * unit)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { uptime.reload() } }

    component Lay: Paper { id: lay; c: root.c; MouseArea { anchors.fill: parent; onClicked: board.stop() } }      // a click on it is not a click on the cloth
    component Quiet: Word { t: root.t; color: root.c.muted }
    component Thing: Art { t: root.t; night: !root.light }
    // A key on a small biscuit, full of jam while its part has the keys.
    component Cap: Rectangle {
        id: cap
        property string name
        property bool on: false
        signal clicked
        width: Math.max(36, letter.implicitWidth + 20); height: 36; radius: 13
        color: on ? root.c.acc : over.containsMouse ? root.c.raised : root.c.card
        border { width: 3; color: root.c.line }
        Word { id: letter; t: root.t; anchors.centerIn: parent; text: cap.name; color: cap.on ? root.c.onAcc : root.c.fg; font.pixelSize: 20 }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: cap.clicked() }
    }
    // The head of a part with its key.
    component Part: Item {
        id: part
        property string name
        property string text
        property string note
        property color ink: root.c.accText
        property color quiet: root.c.muted
        x: 32; y: 26
        width: parent.width - 2 * x; height: 40
        Cap { name: part.name; on: board.part === part.name; onClicked: part.name === "t" ? board.write() : part.name === "n" ? board.note() : board.goTo(part.name) }
        Big { id: title; t: root.t; x: 50; height: 36; verticalAlignment: Text.AlignVCenter; text: part.text; color: part.ink; font.pixelSize: 32 }
        Word { t: root.t; x: title.x + title.implicitWidth + 16; width: parent.width - x; height: 38; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: part.note; color: part.quiet; font.pixelSize: 19 }
    }
    component Field: BoardField {
        id: field
        board: root.desk
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.fg; selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
        font { family: root.t.fonts.text; pixelSize: 23; weight: Font.Medium }
        cursorDelegate: Rectangle { width: 3; radius: 1.5; color: root.c.accText; visible: field.activeFocus }
    }
    component Cross: Rectangle {         // takes a line away
        id: cross
        property bool seen: true
        signal pressed
        width: 34; height: 34; radius: 13
        color: at.containsMouse ? root.c.raised : "transparent"
        Sign { anchors.centerIn: parent; size: 21; name: "x"; thick: 3; color: cross.seen ? root.c.fg : root.c.faint }
        MouseArea { id: at; anchors.fill: parent; hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Mine: Rectangle { anchors { fill: parent; leftMargin: -10; rightMargin: -10; topMargin: 2; bottomMargin: 2 } radius: 16; color: root.c.raised; border { width: 3; color: root.c.acc } }      // the line that has the keys

    MouseArea { anchors.fill: parent; onClicked: board.typing ? board.stop() : root.leave() }
    FocusScope {
        y: -root.margins.top
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }

        // the cloth, in large checks
        Image { width: parent.width / 2.5; height: parent.height / 2.5; scale: 2.5; transformOrigin: Item.TopLeft; fillMode: Image.Tile; source: root.t.dir + "art/checks" + (root.light ? "" : "-night") + ".png"; smooth: false }
        Rectangle { anchors.fill: parent; color: root.light ? "#59fbe5c6" : "#59200a06" }
        Choc { y: -4; width: parent.width; c: root.c }

        Item {
            id: all
            width: root.table.width; height: root.table.height
            scale: root.fits
            transformOrigin: Item.TopLeft
            x: (root.wide - width * scale) / 2; y: Math.max(60 * (1 - scale), (root.high - height * scale) / 2)

            // ---- the hour on toast
            Toast {
                t: root.t; c: root.c; light: root.light
                x: 48; y: 108; width: 680; height: 380
                Clock { t: root.t; scale: Math.min(0.46, 520 / implicitWidth); x: (parent.width - implicitWidth * scale) / 2 - 12; y: 56 }
                Big { t: root.t; x: 60; y: 256; width: parent.width - 120; height: 46; horizontalAlignment: Text.AlignHCenter; text: Settings.date(board.now, "dddd d MMMM").toLowerCase(); color: root.c.onToast; font.pixelSize: 35 }
                Word { t: root.t; x: 60; y: 306; width: parent.width - 120; horizontalAlignment: Text.AlignHCenter; text: "week " + board.week; color: root.c.onToastSub; font.pixelSize: 23 }
            }
            Thing { name: "bun"; x: 26; y: own ? 392 : 366; width: own ? 116 : 160 }

            // ---- the list
            Lay {
                x: 48; y: 522; width: 680; height: 556
                seed: 61
                Part { name: "t"; text: "to do"; note: (Todo.tasks.length ? Todo.tasks.length + " open" : "all done") + (list.below > 0 ? `, ${list.below} more below` : "") }
                Rectangle {
                    id: fresh
                    readonly property bool on: board.typing === "new"
                    x: 32; y: 78; width: parent.width - 64; height: 56; radius: 20
                    color: root.c.field
                    border { width: 3; color: on ? root.c.acc : root.light ? root.c.line : root.c.faint }
                    Sign { x: 16; y: 15; size: 26; name: "plus"; thick: 3; color: root.c.accText }
                    Word { t: root.t; visible: !fresh.on || !board.draft; x: 56; anchors.verticalCenter: parent.verticalCenter; text: fresh.on ? "fri 18:00 call home" : "something new"; color: root.c.muted; font.pixelSize: 22 }
                    MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                    Field { x: 56; width: (told.visible ? told.x : parent.width) - x - 12; height: parent.height; what: "new" }
                    // What it understood of the day and the time.
                    Rectangle {
                        id: told
                        visible: fresh.on && !!board.draft
                        anchors { right: parent.right; rightMargin: 11; verticalCenter: parent.verticalCenter }
                        width: read.implicitWidth + 24; height: 34; radius: 13
                        color: root.c.acc
                        Word { id: read; t: root.t; anchors.centerIn: parent; text: board.meaning || "enter"; color: root.c.onAcc; font.pixelSize: 18 }
                    }
                }
                Word { t: root.t; visible: !board.tasks.length; x: 40; y: 164; text: "nothing left to do"; color: root.c.fg; font.pixelSize: 24 }
                ListView {
                    id: list
                    readonly property int below: board.tasks.length - Math.round((contentY + height) / 48)
                    readonly property int at: board.part === "t" ? board.at : -1
                    x: 24; y: 146
                    width: parent.width - 48; height: 384
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: board.tasks.length          // a number: the list stays where it is when one changes
                    onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                    delegate: Item {
                        id: line
                        required property int index
                        width: list.width; height: 48
                        Item {
                            id: job
                            readonly property var task: board.tasks[line.index] ?? null
                            readonly property bool done: task?.done ?? false
                            readonly property bool edits: board.typing === "edit" && board.edited === task
                            readonly property string due: done ? "" : board.when(task)
                            readonly property bool soon: !!task && (task === Todo.next || Todo.late(task))
                            x: 16; width: parent.width - 32; height: 48
                            HoverHandler { id: over }
                            Mine { visible: !!job.task && board.task === job.task && !fresh.on }
                            Rectangle {
                                y: 10; width: 28; height: 28; radius: 14
                                color: job.done ? root.c.acc : box.containsMouse ? root.c.raised : "transparent"
                                border { width: 3; color: job.done ? root.c.line : root.c.fg }
                                Sign { visible: job.done; anchors.centerIn: parent; name: "tick"; size: 21; thick: 3.6; color: root.c.onAcc }
                                MouseArea { id: box; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                            }
                            Word {
                                t: root.t
                                visible: !job.edits
                                x: 44; anchors.verticalCenter: parent.verticalCenter
                                width: chip.x - x - 12
                                text: job.task?.what ?? ""
                                color: job.done ? root.c.muted : root.c.fg
                                font { pixelSize: 23; strikeout: job.done; underline: words.containsMouse }
                                MouseArea { id: words; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                            }
                            Loader { active: job.edits; x: 44; width: chip.x - x - 10; height: 48; sourceComponent: Field { what: "edit" } }
                            Rectangle {
                                id: chip
                                readonly property string says: job.edits ? board.meaning || "enter" : job.due
                                opacity: says ? 1 : 0
                                x: parent.width - 42 - width; anchors.verticalCenter: parent.verticalCenter
                                width: says ? when.implicitWidth + 24 : 0; height: 34; radius: 13
                                color: job.soon || job.edits ? root.c.acc : root.c.raised
                                border { width: job.soon || job.edits || board.task !== job.task ? 0 : 2; color: root.c.faint }
                                Word { id: when; t: root.t; anchors.centerIn: parent; text: chip.says; color: job.soon || job.edits ? root.c.onAcc : root.c.fg; font.pixelSize: 19 }
                            }
                            Cross { visible: !job.edits; anchors { right: parent.right; verticalCenter: parent.verticalCenter } seen: over.hovered; onPressed: Todo.remove(job.task) }
                        }
                    }
                }
            }
            Thing { name: "daisy"; x: 676; y: 496; width: 84; rotation: 20 }

            // ---- the focus: the time that is left in jam, and a strip of bread that fills with it
            Toast {
                t: root.t; c: root.c; light: root.light; square: true; seed: 31
                x: 48; y: 1108; width: 680; height: 288
                MouseArea { anchors.fill: parent; onClicked: board.goTo("f") }
                Part { x: 48; y: 36; name: "f"; text: "focus"; ink: root.c.onToast; quiet: root.c.onToastSub; note: Pomodoro.running ? "until " + Settings.time(new Date(Date.now() + Pomodoro.left * 1000)) : Pomodoro.begun ? "waits" : "" }
                Digits { id: left; t: root.t; day: root.light; x: 44; y: 94; high: 88; text: Pomodoro.time }
                Word { t: root.t; x: left.x + left.width + 26; y: 92; width: parent.width - x - 44; text: root.main ? root.main.what : Pomodoro.begun ? "the clock is running" : "nothing on the list"; color: root.c.onToast; font.pixelSize: 22 }
                Row {
                    x: left.x + left.width + 26; y: 130
                    spacing: 12
                    Push { t: root.t; c: root.c; size: 21; height: 48; on: !Pomodoro.running; sign: Pomodoro.running ? "pause" : "play"; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                    Push { t: root.t; c: root.c; size: 21; height: 48; visible: Pomodoro.begun; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                }
                JamBar { t: root.t; c: root.c; x: 48; y: 206; width: parent.width - 96; height: 32; value: Pomodoro.begun ? 1 - Pomodoro.left / Pomodoro.total : 0 }
            }

            // ---- what plays: toast on a plate, and the card that lies under it
            Item {
                id: song
                x: 772; y: 104; width: 1004; height: 372
                readonly property var player: Media.player
                readonly property bool known: !!player?.lengthSupported && player.length > 0
                Lay {
                    x: 190; y: 30; width: parent.width - 190; height: 314
                    seed: 71
                    Item {
                        x: 214; width: parent.width - x - 36
                        Big { t: root.t; y: 26; width: parent.width - (pick.visible ? pick.width + 12 : 0); height: 50; text: song.player ? Media.title.toLowerCase() : "nothing plays"; color: root.c.fg; font.pixelSize: 37 }
                        Word { t: root.t; y: 78; width: parent.width; text: song.player ? [Media.artist, Media.album].filter(s => s).join(", ").toLowerCase() || "unknown artist" : "play a song and it lands on the plate"; color: root.c.muted; font.pixelSize: 21 }
                        Word { t: root.t; visible: Lyrics.here; y: 110; width: parent.width; text: Lyrics.line || Lyrics.next || "only the music"; color: root.c.accText; font.pixelSize: 22 }
                        JamBar {
                            t: root.t; c: root.c
                            y: 148; width: parent.width; height: 30
                            slides: song.known && song.player.canSeek
                            value: song.known ? song.player.position / song.player.length : 0
                            onMoved: v => song.player.position = v * song.player.length
                        }
                        Row {
                            y: 212
                            spacing: 12
                            component Knob: Push { t: root.t; c: root.c; size: 27; width: 70; height: 60 }
                            Knob { can: Media.canPrevious; sign: "prev"; onClicked: Media.previous() }
                            Knob { can: !!song.player?.canTogglePlaying; on: can; sign: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                            Knob { can: Media.canNext; sign: "next"; onClicked: Media.next() }
                        }
                        Quiet { visible: !!song.player; anchors.right: parent.right; y: 190; text: Media.time }
                        // more than one plays: a click takes the next
                        Push { id: pick; visible: Mpris.players.values.length > 1; anchors.right: parent.right; y: 228; t: root.t; c: root.c; size: 18; most: 130; sign: "note"; text: Notifs.clean(song.player?.identity ?? "", 14).toLowerCase(); onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(song.player) + 1) % all.length].dbusName } }
                    }
                }
                Rectangle { x: 8; y: 16; width: 364; height: 364; radius: 182; color: root.c.cast }
                Rectangle {
                    width: 368; height: 368; radius: 184
                    color: root.light ? "#fffaf0" : "#7a4632"
                    border { width: 5; color: root.c.line }
                    Rectangle { anchors { fill: parent; margins: 19 } radius: width / 2; color: "transparent"; border { width: 10; color: root.c.acc } }
                    Rectangle { anchors { fill: parent; margins: 54 } radius: width / 2; color: root.light ? "#fbeedb" : "#6a3a29" }
                    MouseArea { anchors.fill: parent; onClicked: Media.toggle() }
                }
                Toast {
                    t: root.t; c: root.c; light: root.light; seed: 12
                    x: 52; y: 42; width: 266; height: 284
                    rotation: -5
                    Image { id: cover; visible: status === Image.Ready; x: 34; y: 58; width: 198; height: 190; source: Media.cover; sourceSize: Qt.size(396, 380); fillMode: Image.PreserveAspectCrop; asynchronous: true; antialiasing: true; Rectangle { anchors.fill: parent; color: "transparent"; border { width: 4; color: root.c.line } antialiasing: true } }
                    Image { visible: !cover.visible; x: 48; y: 66; width: 170; height: 155; source: root.t.dir + "art/dot.png"; mipmap: true; Sign { anchors.centerIn: parent; name: "note"; size: 74; color: "#fff3df" } }
                }
                Thing { name: "berry"; x: 284; y: 262; width: 106; rotation: 14 }
            }

            // ---- the days, and what stands on the one that is chosen
            Lay {
                id: days
                x: 772; y: 510; width: 500; height: 476
                seed: 83
                function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
                Part { name: "d"; text: Settings.date(board.day, "MMMM yyyy").toLowerCase() }
                Row {
                    anchors { right: parent.right; rightMargin: 30 } y: 27
                    spacing: 8
                    Repeater { model: ["back", "on"]; Push { required property string modelData; required property int index; width: 40; t: root.t; c: root.c; size: 17; sign: modelData; onClicked: days.turn(2 * index - 1) } }
                }
                Repeater { model: Settings.weekdays; Quiet { required property string modelData; required property int index; x: 28 + index * 63.500; y: 76; width: 63.500; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 18 } }
                Repeater {
                    model: 42
                    Item {
                        id: cell
                        required property int index
                        readonly property var one: board.month[index]
                        x: 28 + index % 7 * 63.500; y: 104 + Math.floor(index / 7) * 47
                        width: 63.500; height: 47
                        Rectangle { visible: cell.one.today || cell.one.picked || cell.one.marked || near.containsMouse; anchors.centerIn: parent; width: 50; height: 42; radius: 16; color: cell.one.today || cell.one.marked ? root.c.acc : root.c.raised; border { width: 3; color: cell.one.picked && board.part === "d" ? root.c.honey : cell.one.today || cell.one.marked ? root.c.line : root.c.faint } }
                        Big { t: root.t; anchors.centerIn: parent; text: cell.one.date.getDate(); color: cell.one.today || cell.one.marked ? root.c.onAcc : cell.one.inside ? root.c.fg : root.c.faint; font.pixelSize: 22 }
                        Rectangle { visible: cell.one.tasks > 0; anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter } width: Math.min(4, cell.one.tasks) * 9; height: 5; radius: 2.5; color: cell.one.today || cell.one.marked ? root.c.onAcc : root.c.acc }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                    }
                }
                Rectangle {
                    id: plan
                    readonly property bool on: board.typing === "day"
                    readonly property var there: board.on(board.day).filter(task => !task.done)
                    x: 28; y: 396; width: parent.width - 56; height: 52; radius: 18
                    color: root.c.field
                    border { width: 3; color: on ? root.c.acc : root.light ? root.c.line : root.c.faint }
                    MouseArea { anchors.fill: parent; enabled: !plan.on; cursorShape: Qt.IBeamCursor; onClicked: board.open(board.day) }
                    Word { id: dated; t: root.t; x: 16; anchors.verticalCenter: parent.verticalCenter; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase(); color: root.c.accText }
                    Field { x: dated.x + dated.width + 14; width: parent.width - x - 14; height: parent.height; what: "day" }
                    Word { t: root.t; visible: !plan.on; x: dated.x + dated.width + 14; width: parent.width - x - 14; anchors.verticalCenter: parent.verticalCenter; text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free, enter writes" : "nothing planned"); color: root.c.fg; font.pixelSize: 21 }
                }
            }

            // ---- the note: a napkin with a stitched edge
            Item {
                x: 1304; y: 510; width: 472; height: 252
                Rectangle { x: 5; y: 9; width: parent.width; height: parent.height; radius: 8; color: root.c.cast }
                Rectangle {
                    anchors.fill: parent; radius: 8
                    color: root.light ? "#ffffff" : "#ead9c0"
                    border { width: 4; color: root.c.line }
                    Rectangle { anchors { fill: parent; margins: 11 } radius: 4; color: "transparent"; border { width: 3; color: root.t.dark.acc } }
                    MouseArea { anchors.fill: parent; onClicked: board.note() }
                    Part { name: "n"; text: "note"; ink: root.t.light.acc; quiet: root.t.light.muted; note: Memo.trouble || (board.typing === "note" ? "kept" : "") }
                    Word { t: root.t; visible: !Memo.text && board.typing !== "note"; x: 34; y: 80; text: "nothing written yet"; color: root.t.light.muted; font.pixelSize: 22 }
                    Flickable {
                        id: leaf
                        x: 34; y: 74; width: parent.width - 64; height: 156
                        clip: true
                        contentHeight: Math.max(height, note.implicitHeight)
                        boundsBehavior: Flickable.StopAtBounds
                        BoardText {
                            id: note
                            board: root.desk
                            width: leaf.width; height: leaf.contentHeight
                            color: root.t.light.fg; selectionColor: root.t.light.acc; selectedTextColor: root.t.light.onAcc
                            font { family: root.t.fonts.text; pixelSize: 21; weight: Font.Medium }
                            onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                            cursorDelegate: Rectangle { visible: note.writes; width: 3; radius: 1.5; color: root.t.light.acc }
                        }
                    }
                }
            }

            // ---- the last pictures
            Lay {
                id: photos
                x: 1304; y: 788; width: 472; height: 198
                seed: 47
                Part { y: 20; name: "s"; text: "shots"; note: Shots.said || (board.shot ? "enter copies, e draws" : board.shots.length ? "" : "none yet") }
                Repeater {
                    model: Math.min(3, board.shots.length)
                    Item {
                        id: photo
                        required property int index
                        readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                        readonly property var one: board.shots[first + index] ?? null
                        readonly property bool mine: !!one && board.shot === one
                        x: 34 + index * 142; y: 68; width: 122; height: 108
                        Rectangle { anchors { fill: shown; margins: -4 } radius: 6; color: photo.mine ? root.c.acc : root.c.line }
                        Image { id: shown; width: 122; height: 78; source: photo.one?.url ?? ""; sourceSize.width: 280; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        Word { t: root.t; y: 86; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: photo.one?.when ?? ""; color: photo.mine ? root.c.fg : root.c.muted; font.pixelSize: 17 }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                    }
                }
            }

            // ---- the switches: eight biscuits on a board, with jam in those that are on
            Item {
                id: biscuits
                x: 772; y: 1016; width: 590; height: 380
                Rectangle { x: 5; y: 9; width: parent.width; height: parent.height; radius: 44; color: root.c.cast }
                Rectangle {
                    anchors.fill: parent; radius: 44
                    color: root.light ? "#e9bd82" : "#5b3020"
                    border { width: 4; color: root.c.line }
                    Rectangle { anchors { fill: parent; margins: 10 } radius: 35; color: "transparent"; border { width: 3; color: root.light ? "#c98d4d" : "#7d4a2c" } }
                    MouseArea { anchors.fill: parent; onClicked: board.stop() }
                }
                Repeater {
                    model: 8
                    Item {
                        id: sw
                        required property int index
                        readonly property var one: board.switches[index]
                        x: 23 + index % 4 * 136; y: 22 + 170 * (index >> 2)
                        width: 136; height: 168
                        opacity: one.here ? 1 : 0.5
                        Rectangle {
                            id: biscuit
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 104; height: 104; radius: 52
                            color: hit.containsMouse ? "#f0bd78" : root.light ? "#dd9f56" : "#a8682f"
                            border { width: 4; color: root.c.line }
                            Rectangle { anchors { fill: parent; margins: 8 } radius: width / 2; color: "transparent"; border { width: 3; color: root.light ? "#f0c58a" : "#c98444" } }
                            Rectangle { anchors { fill: parent; margins: 19 } radius: width / 2; color: root.c.hole; border { width: 3; color: root.c.line } }
                            Image { visible: sw.one.on; anchors.centerIn: parent; width: 80; height: 73; source: root.t.dir + "art/dot.png"; mipmap: true }
                            Sign { anchors.centerIn: parent; name: Words.switches[sw.one.name]?.[0] ?? "gear"; size: 36; thick: 2.6; color: sw.one.on ? "#fff3df" : root.c.onHole }
                        }
                        Rectangle { x: 100; y: -2; width: 30; height: 30; radius: 12; color: root.c.card; border { width: 3; color: root.c.line } Word { t: root.t; anchors.centerIn: parent; text: sw.index + 1; color: root.c.fg; font.pixelSize: 18 } }
                        Word { t: root.t; y: 108; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: sw.one.label; color: root.c.fg; font.pixelSize: 21 }
                        Word { t: root.t; y: 134; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; text: sw.one.detail.replace("mullvad · ", ""); color: root.light ? root.c.onToastSub : root.c.muted; font.pixelSize: 17 }
                        MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
                    }
                }
            }

            // ---- how loud each one is
            Lay {
                id: loudness
                x: 1394; y: 1016; width: 382; height: 380
                seed: 23
                Part { name: "v"; text: "loud"; note: Audio.name(Audio.speaker).toLowerCase(); MouseArea { x: 130; width: parent.width - x; height: parent.height; enabled: Audio.speakers.length > 1; onClicked: board.output() } }
                Quiet { visible: !Audio.speaker; x: 32; y: 82; text: "no speaker" }
                Repeater {
                    model: Math.min(5, board.voices.length)
                    Item {
                        id: voice
                        required property int index
                        readonly property int nth: (board.part === "v" ? 5 * Math.floor(board.at / 5) : 0) + index
                        readonly property var one: board.voices[nth] ?? null
                        function mine() { board.goTo("v"); board.at = nth }
                        visible: !!one?.node
                        x: 32; y: 74 + 57 * index; width: parent.width - 64; height: 56
                        Mine { visible: board.part === "v" && board.at === voice.nth }
                        Level { y: 4; t: root.t; c: root.c; thick: 18; label: voice.one?.name ?? ""; value: voice.one?.volume ?? 0; muted: voice.one?.muted ?? false; mutes: true; onMoved: value => { voice.mine(); board.loud(voice.one, value) } onMute: board.mute(voice.one) }
                    }
                }
            }

            // ---- the sky, as the menu of the day
            Item {
                id: right
                x: root.upright ? 48 : 1820; y: root.upright ? 1430 : 0
                width: 692
                z: town.open ? 1 : 0
                Lay {
                    id: sky
                    readonly property var now: Weather.now?.current ?? null
                    readonly property var rise: Weather.now?.daily ?? null
                    y: root.upright ? 0 : 108; width: parent.width; height: 412
                    seed: 91
                    Sign { x: 36; y: 34; size: 92; thick: 1.9; name: sky.now ? Words.sky(sky.now.weather_code, Words.dark(sky.rise, board.now, -1)) : "cloud"; color: root.c.accText }
                    Big { t: root.t; x: 148; y: 24; width: 168; height: 108; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 50; verticalAlignment: Text.AlignVCenter; text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : "–°"; color: root.c.fg; font.pixelSize: 96 }
                    Big { t: root.t; x: 330; y: 32; width: 326; text: sky.now ? Weather.name(sky.now.weather_code) : Weather.place ? "no word yet" : "no town set"; color: root.c.fg; font.pixelSize: 29 }
                    Word { t: root.t; x: 330; y: 72; width: 326; text: sky.now ? [Weather.feels ? "feels " + Weather.feels : "", "wind " + Math.round(sky.now.wind_speed_10m) + " km/h"].filter(s => s).join(", ") : Weather.place ? "trying again soon" : "name one below"; color: root.c.muted }
                    Word { t: root.t; x: 330; y: 100; width: 326; visible: !!sky.rise; text: sky.rise ? `sun ${Settings.time(new Date(sky.rise.sunrise[0]))} to ${Settings.time(new Date(sky.rise.sunset[0]))}` : ""; color: root.c.muted }
                    Rectangle { x: 36; y: 144; width: parent.width - 72; height: 4; radius: 2; color: root.c.faint; opacity: .5 }
                    // Twelve hours of rain: jam drips where it is wet.
                    Repeater {
                        model: Weather.rain.length
                        Item {
                            id: hour
                            required property int index
                            readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                            readonly property bool wet: one.rain >= 0.1
                            x: 36 + index * 51.700; y: 148; width: 51.700; height: 100
                            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -4; width: 26; height: hour.wet ? Math.min(66, 26 + 16 * hour.one.rain) : 8; radius: 13; topLeftRadius: 0; topRightRadius: 0; color: hour.wet ? root.c.acc : root.c.faint; border { width: hour.wet ? 3 : 0; color: root.c.line } }
                            Quiet { y: 70; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: hour.one.at; font.pixelSize: 18 }
                        }
                    }
                    Word { t: root.t; visible: Weather.rain.length > 0; x: 36; y: 252; width: parent.width - 72; text: Weather.rainWords || "no rain in sight"; color: Weather.rainWords ? root.c.accText : root.c.muted; font.pixelSize: 21 }
                    Repeater {
                        model: Math.min(4, Weather.days.length)
                        Item {
                            id: then
                            required property int index
                            readonly property var one: Weather.days[index] ?? Weather.days[0]
                            x: 36 + index * 155; y: 290; width: 155; height: 50
                            Big { t: root.t; height: 44; verticalAlignment: Text.AlignVCenter; text: then.one.at; color: root.c.accText; font.pixelSize: 22 }
                            Sign { x: 50; y: 5; size: 34; name: Words.sky(then.one.code, false); color: root.c.fg }
                            Word { t: root.t; x: 92; width: 60; height: 44; verticalAlignment: Text.AlignVCenter; text: then.one.warm; color: root.c.fg; font.pixelSize: 21 }
                        }
                    }
                    Town { id: town; t: root.t; x: 36; y: 346; width: 420; size: 20; field: true; up: true }
                }
                Thing { name: "daisy"; x: sky.width - 56; y: sky.y - 34; width: 86; rotation: 40 }

                // the machine, in jars: a click on a disk opens it
                Row {
                    id: jars
                    readonly property var disks: Stats.disks.slice(0, 2)
                    readonly property real each: (parent.width - 16 * (2 + disks.length)) / (3 + disks.length)
                    y: sky.y + 436
                    spacing: 16
                    function heat(n) { return isNaN(n) ? "" : Math.round(n) + "°" }
                    readonly property var rows: [
                        ["cpu", Stats.cpu / 100, isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + " %", heat(Stats.cpuHeat)],
                        ["gpu", Stats.gpu / 100, isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + " %", heat(Stats.gpuHeat)],
                        ["memory", Stats.memory / Stats.memoryAll, Stats.memory.toFixed(1), "of " + Math.round(Stats.memoryAll) + " gb"],
                        ...disks.map(disk => [disk.path === "/" ? "system" : disk.name.toLowerCase(), disk.used / disk.all, String(Math.round(disk.all - disk.used)), "gb free"])]
                    Repeater {
                        model: 3 + jars.disks.length
                        Jar {
                            id: jar
                            required property int index
                            readonly property var facts: jars.rows[index] ?? ["", 0, "", ""]
                            t: root.t; c: root.c; light: root.light
                            width: jars.each; height: 304
                            name: facts[0]; value: facts[1]; number: facts[2]; note: facts[3]
                            MouseArea { anchors.fill: parent; enabled: jar.index > 2; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { const path = jars.disks[jar.index - 3].path; root.leave(); Quickshell.execDetached(["xdg-open", path]) } }
                        }
                    }
                }
            }

            // ---- who works in the machine, and what waits for it
            Item {
                id: machine
                x: root.upright ? 1084 : 1820; y: root.upright ? 1430 : 874
                width: 692
                readonly property int minutes: Math.floor(parseFloat(uptime.text()) / 60) || 0
                Lay {
                    width: parent.width; height: 366
                    seed: 97
                    Part { name: "p"; text: "programs"; note: "awake " + (machine.minutes >= 1440 ? Math.floor(machine.minutes / 1440) + " d " : "") + (machine.minutes >= 60 ? Math.floor(machine.minutes / 60) % 24 + " h " : "") + machine.minutes % 60 + " min" }
                    Quiet { visible: !board.programs.length; x: 40; y: 90; text: "counting who works" }
                    Repeater {
                        model: board.programs.length
                        Item {
                            id: work
                            required property int index
                            readonly property var one: board.programs[index] ?? null
                            readonly property real load: one?.cpu ?? 0
                            visible: !!one
                            x: 40; y: 78 + 53 * index; width: parent.width - 80; height: 53
                            HoverHandler { id: on }
                            Mine { visible: board.part === "p" && board.at === work.index }
                            MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                            Emblem { y: 5; width: 42; height: 42; t: root.t; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                            Word { t: root.t; x: 56; width: 170; height: 53; verticalAlignment: Text.AlignVCenter; text: (work.one?.name ?? "").toLowerCase(); color: root.c.fg; font { pixelSize: 22; underline: on.hovered } }
                            JamBar { t: root.t; c: root.c; x: 236; y: 16; width: 170; height: 22; value: Math.min(1, work.load / 100) }
                            Big { t: root.t; x: 410; width: 74; height: 53; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: Math.round(work.load) + "%"; color: work.load > 80 ? root.c.accText : root.c.fg; font.pixelSize: 22 }
                            Quiet { x: 490; width: 76; height: 53; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: (work.one?.memory ?? 0).toFixed(1) + " gb"; font.pixelSize: 19 }
                            Cross { anchors { right: parent.right; verticalCenter: parent.verticalCenter } seen: on.hovered; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                        }
                    }
                }
                Lay {
                    y: 392; width: parent.width; height: 130
                    seed: 19
                    Part { id: news; y: 22; name: "u"; text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") }
                    Push { visible: Updates.list.length > 0; anchors { right: parent.right; rightMargin: 30 } y: 20; t: root.t; c: root.c; size: 20; on: true; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
                    Quiet { x: 40; y: 78; width: parent.width - 80; text: [Updates.restart ? "a restart follows" : "", Net.online ? "net ↓ " + Net.rate + " mb/s" : "no net", Windows.all.length === 1 ? "1 window" : Windows.all.length + " windows"].filter(s => s).join(", ") }
                    Row {
                        anchors { right: parent.right; rightMargin: 30 } y: 76
                        spacing: 8
                        Cap { name: "?"; height: 34; onClicked: board.help = true }
                        Cap { name: "esc"; height: 34; onClicked: root.leave() }
                    }
                }
            }
        }

        // ---- over it all: the question, or the keys
        Rectangle { visible: board.help || !!board.question; anchors.fill: parent; color: root.c.veil; MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Lay {
            id: slip
            readonly property var q: board.question
            visible: board.help || !!q
            seed: 41
            anchors.centerIn: parent
            width: q ? 760 : 980; height: q ? 268 : 570
            Big { t: root.t; x: 48; y: 40; width: parent.width - 96; height: 54; text: slip.q ? slip.q.title : "every key"; color: root.c.accText; font.pixelSize: 40 }
            Word { t: root.t; visible: !!slip.q; x: 48; y: 104; width: parent.width - 96; text: slip.q?.line ?? ""; color: root.c.fg; font.pixelSize: 23 }
            Row {
                x: 48; y: 170
                spacing: 16
                Repeater {
                    model: slip.q ? [slip.q.no, slip.q.yes] : []
                    Push { required property string modelData; required property int index; t: root.t; c: root.c; size: 24; height: 56; on: board.sure === (index === 1); onHoveredChanged: if (hovered) board.sure = index === 1; text: modelData; onClicked: board.answer(index === 1) }
                }
            }
            Repeater {
                model: slip.q ? [] : board.keys
                Row {
                    required property var modelData
                    required property int index
                    x: 48 + 460 * (index >> 3); y: 120 + 52 * (index & 7)
                    spacing: 14
                    Cap { name: parent.modelData[0] }
                    Word { t: root.t; height: 36; verticalAlignment: Text.AlignVCenter; text: parent.modelData[1]; color: root.c.fg; font.pixelSize: 22 }
                }
            }
        }
        Thing { visible: slip.visible; name: "bun"; x: slip.x + slip.width - 150; y: slip.y - height * .72; width: 130 }
    }
}
