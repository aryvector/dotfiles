import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The jacket, 表紙, taken off the book and laid flat: the front cover with the hour, the sky and what comes next, the spine with
// the date, the back cover as a table of contents for the days, the flap with the machine. The obi is still around it and
// carries the song, the switches and the loudness. Super+Shift+X; Esc or a click beside the jacket closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property color ink: t.dark.onObi
    readonly property var printed: ({ fg: ink, muted: ink, acc: ink, bg: t.dark.obi })     // the colours on the band
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2304)       // no narrower than a screen of 16:10
    readonly property real hair: Math.max(1, 1 / unit)       // a thin line is never less than one pixel, or it goes missing
    readonly property real wide: screen.width / unit
    property real openedAt: Date.now()

    // The folds, from the left edge of the jacket.
    readonly property real spine: jacket.width - 1366
    readonly property real back: spine + 124
    readonly property real flap: jacket.width - 488

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: 42 * bar.unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { uptime.reload() } }
    readonly property var desk: board          // inside a component `board: board` would mean itself
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)

    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 17 }
    component Fold: Dashes { upright: true; width: 1; weight: root.hair; color: root.c.muted }
    component Button: Key { t: root.t; hair: root.hair; ink: root.c.fg; faint: root.c.muted; back: root.c.bg; button: true }
    // The head of a part with its key, which is filled while the part has the keys.
    component Part: Item {
        id: part
        property string name
        property var colors: root.c
        property alias text: head.text
        property alias note: head.note
        property alias opens: head.opens
        property alias turns: head.turns
        signal clicked
        signal turned(int by)
        width: parent?.width ?? 0
        height: 46
        Button { y: 11; key: part.name; strong: board.part === part.name; ink: part.colors.fg; faint: part.colors.muted; back: part.colors.bg; onClicked: part.name === "t" ? board.write() : part.name === "n" ? board.note() : board.goTo(part.name) }
        Head { id: head; x: 44; width: parent.width - 44; t: root.t; c: part.colors; onClicked: part.clicked(); onTurned: by => part.turned(by) }
    }
    component Field: BoardField {
        id: field
        board: root.desk
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.fg; selectionColor: root.c.fg; selectedTextColor: root.c.bg
        font { family: root.t.fonts.display; pixelSize: 23 }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 3; color: root.c.acc }
    }
    component Cross: Mono {              // takes a line away
        id: cross
        signal pressed
        t: root.t
        text: "×"; font.pixelSize: 21
        color: at.containsMouse ? root.c.fg : root.c.muted
        MouseArea { id: at; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Mark: Rectangle { x: -26; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 20; color: root.c.obi; border { width: Look.light ? 1 : 0; color: root.c.fg } }      // beside the line that has the keys

    Rectangle { anchors.fill: parent; color: root.c.veil }
    MouseArea { anchors.fill: parent; onClicked: board.typing ? board.stop() : root.leave() }

    FocusScope {
        id: sheet
        y: root.height - 1388 * root.unit       // at the bottom, round which the band goes, also on a screen that stands upright
        width: root.wide; height: 1388
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }

        // Printers' marks beside the sheet: where it is folded.
        Repeater {
            model: [0, root.spine, root.back, root.flap, jacket.width - 1]
            Rectangle { required property real modelData; x: jacket.x + modelData; y: 14; width: root.hair; height: 16; color: root.c.muted }
        }

        Rectangle {
            id: jacket
            x: 56; y: 38
            width: root.wide - 112; height: 1022
            color: root.c.bg
            NumberAnimation on y { running: Look.motion !== "none"; from: 78; to: 38; duration: 160; easing.type: Easing.OutQuad }
            MouseArea { anchors.fill: parent; onClicked: board.stop() }

            // ---- the front cover: the hour, the sky, what comes next
            Item {
                id: cover
                width: root.spine; height: parent.height
                clip: true
                readonly property real part: Math.min(1, (width - 500) / 582)      // smaller on a narrow cover, beside the words
                Art { id: art; y: parent.height - height; width: 1817 * cover.part; height: 1022 * cover.part; scan: 1817; ground: root.c.bg; shift: Math.min(0, place); x: Math.max(0, place)
                    readonly property real place: cover.width - (Look.light ? 1140 : 1625) * cover.part
                    // On a wide cover the left edge of the paper would show.
                    Rectangle { visible: Look.light && art.x > 0 && art.status === Image.Ready; width: 185; height: parent.height; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: root.c.bg } GradientStop { position: 1; color: Qt.alpha(root.c.bg, 0) } } }
                }
                // Without a picture: the name of the theme.
                Text {
                    visible: art.status !== Image.Ready && art.status !== Image.Loading
                    anchors { right: parent.right; rightMargin: 44; bottom: parent.bottom; bottomMargin: 30 }
                    text: "帯"
                    color: root.c.fg
                    renderTypeQuality: Text.VeryHighRenderTypeQuality
                    font { family: "Noto Serif CJK JP"; weight: Font.Medium; pixelSize: 470 * cover.part }
                }
                Small { x: 72; y: 52; text: Settings.date(board.now, "dddd d MMMM yyyy").toLowerCase() + " · week " + board.week }
                Clock { t: root.t; x: 60; y: 96; scale: 0.67 }
                Rectangle { x: 72; y: 446; width: 440; height: root.hair; color: root.c.rule }
                Item {
                    id: sky
                    readonly property var now: Weather.now?.current ?? null
                    x: 72; y: 474
                    width: 460
                    Serif { id: degrees; t: root.t; visible: sky.now; text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : ""; color: root.c.fg; font { pixelSize: 112; features: { "lnum": 1 } } }
                    Serif { t: root.t; visible: sky.now; anchors { left: degrees.right; leftMargin: 14; baseline: degrees.baseline } text: sky.now ? Weather.name(sky.now.weather_code) : ""; color: root.c.fg; font { pixelSize: 38; italic: true } }
                    // The first of "4° clear · wind 12 km/h · sunset 16:12" is above in large type.
                    Small { y: 128; text: Weather.text.split(" · ").slice(1).join(" · ") }
                    Serif { t: root.t; visible: !sky.now; y: 6; width: 460; text: Weather.place ? "No weather yet" : "And outside?"; color: root.c.fg; font { pixelSize: 44; italic: true } }
                    Small { visible: !sky.now; y: 70; text: Weather.place ? "trying again soon" : "name a town, and it stands here" }
                    TapHandler { onTapped: town.open = true }
                    height: 150
                }
                // The next hours and days, as a small table.
                Row {
                    visible: !!sky.now
                    x: 72; y: 678
                    Repeater {
                        model: [...Weather.hours.filter((hour, i) => i % 2 === 0).slice(0, 3), ...Weather.days.slice(0, 2)]
                        Item {
                            id: later
                            required property var modelData
                            required property int index
                            width: 92; height: 96
                            Rectangle { visible: later.index === 3; x: -10; width: root.hair; height: parent.height; color: root.c.muted }
                            Small { text: later.modelData.at; font.pixelSize: 16 }
                            Serif { t: root.t; y: 30; text: later.modelData.warm; color: root.c.fg; font { pixelSize: 32; features: { "lnum": 1 } } }
                            Small { y: 70; text: Words.short(later.modelData.code); font.pixelSize: 15 }
                        }
                    }
                }
                Town { id: town; t: root.t; x: 72; y: 622; width: 400; size: 17; family: root.t.fonts.mono; ink: root.c.fg; ground: root.c.bg; accent: root.c.acc }
                Small { visible: Weather.rain.length > 0; x: 72; y: 790; text: Weather.rainWords || "no rain in sight"; color: Weather.rainWords ? root.c.acc : root.c.muted }
                Serif {
                    t: root.t
                    x: 72; y: 828
                    width: 430; height: 88
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    topPadding: 0; bottomPadding: 0
                    lineHeight: 0.92
                    text: root.main ? (Pomodoro.begun ? "Now: " : "Next: ") + root.main.what + (!Pomodoro.begun && root.main.when ? ", " + Words.when(root.main, board.now, Settings.time(root.main.when)) : "") + "." : Pomodoro.begun ? "The clock is running." : "Nothing planned. The page is yours."
                    color: root.c.fg
                    font { pixelSize: 32; italic: true }
                }
                Row {
                    x: 72; y: 936
                    height: 44
                    spacing: 12
                    Button { anchors.verticalCenter: parent.verticalCenter; key: "f"; strong: board.part === "f"; onClicked: board.goTo("f") }
                    Serif { t: root.t; anchors.verticalCenter: parent.verticalCenter; rightPadding: 6; text: Pomodoro.time; color: Pomodoro.running ? root.c.acc : root.c.fg; font { pixelSize: 54; features: { "lnum": 1, "tnum": 1 } } }
                    Button { anchors.verticalCenter: parent.verticalCenter; key: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                    Button { visible: Pomodoro.begun; anchors.verticalCenter: parent.verticalCenter; key: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                }
            }

            // ---- the spine: the date, as on the desktop
            Rectangle {
                x: root.spine
                width: 124; height: parent.height
                color: root.c.card
                Tate { anchors.horizontalCenter: parent.horizontalCenter; y: 56; size: 62; text: Words.day(board.now); color: root.c.fg }
                Tate { anchors.horizontalCenter: parent.horizontalCenter; y: 620; size: 32; gap: 0.25; weight: Font.Normal; text: Words.weekday(board.now) + (sky.now ? "　" + Words.sky(sky.now.weather_code) : ""); color: root.c.muted }
            }

            // ---- the back cover: a table of contents, 目次. What is to do with its day, then the days, a note, the last pictures
            Item {
                id: contents
                x: root.back + 48; y: 24
                width: root.flap - root.back - 96
                Part { name: "t"; text: "to do"; note: (Todo.tasks.length ? Todo.tasks.length + " open" : "all done") + (list.below > 0 ? ` · ${list.below} more below` : "") }
                Item {
                    id: fresh
                    readonly property bool on: board.typing === "new"
                    y: 50
                    width: parent.width; height: 42
                    Serif { t: root.t; visible: !fresh.on || !board.draft; anchors.verticalCenter: parent.verticalCenter; text: fresh.on ? "fri 18:00 call home" : "write something down"; color: root.c.muted; font { pixelSize: 24; italic: true } }
                    MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                    Field { width: told.x - 12; height: parent.height; what: "new" }
                    Small { id: told; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fresh.on && board.draft ? board.meaning || "enter adds it" : ""; color: root.c.acc }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(1, root.hair); color: fresh.on ? root.c.fg : root.c.muted }
                }
                ListView {
                    id: list
                    readonly property int below: board.tasks.length - Math.round((contentY + height) / 42)
                    readonly property int at: board.part === "t" ? board.at : -1
                    x: -40; y: 98
                    width: parent.width + 40; height: 252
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
                            readonly property int index: line.index
                            readonly property var task: board.tasks[index] ?? null
                            readonly property bool done: task?.done ?? false
                            readonly property bool edits: board.typing === "edit" && board.edited === task
                            x: 40
                            width: list.width - 40; height: 42
                            opacity: done ? 0.6 : 1
                            HoverHandler { id: over }
                            Mark { visible: !!job.task && board.task === job.task && !fresh.on }
                            Rectangle {
                                y: 12; width: 17; height: 17
                                color: job.done ? root.c.fg : "transparent"
                                border { width: 2; color: root.c.fg }
                                Rectangle { visible: box.containsMouse; anchors { fill: parent; margins: 4 } color: job.done ? root.c.bg : root.c.fg }
                                MouseArea { id: box; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                            }
                            Serif {
                                id: what
                                t: root.t
                                visible: !job.edits
                                x: 32
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, due.x - x - 40)
                                text: job.task?.what ?? ""
                                color: root.c.fg
                                font { pixelSize: 23; strikeout: job.done; italic: words.containsMouse }
                                MouseArea { id: words; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                            }
                            Dashes { visible: !job.edits; x: what.x + what.width + 12; y: 28; width: Math.max(0, due.x - x - 12); pattern: [1, 2]; weight: 2; color: root.c.dots }
                            Loader { active: job.edits; x: 32; width: due.x - x - 12; height: 42; sourceComponent: Field { what: "edit" } }
                            Small {
                                id: due
                                x: parent.width - width - (over.hovered && !job.edits ? 28 : 0)
                                anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 2 }
                                color: job.edits || job.task === Todo.next || Todo.late(job.task) ? root.c.acc : root.c.muted
                                text: job.edits ? board.meaning || "enter keeps it" : job.done ? "done" : (Todo.late(job.task) ? "late, " : "") + (board.when(job.task) || "any day")
                            }
                            Cross { visible: over.hovered && !job.edits; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onPressed: Todo.remove(job.task) }
                        }
                    }
                }
                Serif { t: root.t; visible: !board.tasks.length; y: 112; text: "Nothing left to do"; color: root.c.fg; font { pixelSize: 27; italic: true } }

                // the days
                Item {
                    id: days
                    y: 362
                    width: 336
                    function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
                    Part { name: "d"; text: Settings.date(board.day, "MMMM yyyy").toLowerCase(); turns: true; onTurned: by => days.turn(by) }
                    Repeater { model: Settings.weekdays; Small { required property string modelData; required property int index; x: index * 48; y: 54; width: 48; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 15 } }
                    Repeater {
                        model: 42
                        Item {
                            id: cell
                            required property int index
                            readonly property var one: board.month[index]
                            x: index % 7 * 48; y: 80 + Math.floor(index / 7) * 41
                            width: 48; height: 41
                            Rectangle {
                                anchors { fill: parent; margins: 2 }
                                color: cell.one.marked ? root.c.obi : near.containsMouse ? root.c.ghost : "transparent"
                                border { width: cell.one.picked ? 2 : cell.one.today ? 1 : 0; color: cell.one.picked ? root.c.fg : root.c.acc }
                            }
                            Mono { t: root.t; anchors.centerIn: parent; text: cell.one.date.getDate(); opacity: cell.one.inside || cell.one.marked ? 1 : 0.45; color: cell.one.marked ? root.ink : cell.one.today ? root.c.acc : root.c.fg; font { pixelSize: 18; bold: cell.one.today } }
                            Rectangle { visible: cell.one.tasks > 0; anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter } width: Math.min(4, cell.one.tasks) * 8; height: 2; color: cell.one.marked ? root.ink : root.c.acc }
                            MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                        }
                    }
                }
                // what stands on the day that is chosen, and the line to write on it
                Item {
                    id: plan
                    readonly property bool on: board.typing === "day"
                    readonly property var there: board.on(board.day).filter(task => !task.done)
                    y: 692
                    width: parent.width; height: 40
                    Small { id: dated; anchors.verticalCenter: parent.verticalCenter; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase(); color: plan.on || board.part === "d" ? root.c.acc : root.c.muted }
                    Field { x: dated.width + 14; width: parent.width - x; height: parent.height; what: "day" }
                    Serif {
                        t: root.t
                        visible: !plan.on
                        x: dated.width + 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x
                        text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free. Enter writes on it." : "nothing planned")
                        color: root.c.fg
                        font { pixelSize: 22; italic: true }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(1, root.hair); color: plan.on ? root.c.fg : root.c.muted }
                }

                // the note: a slip between the pages, in the opposite colour of the page
                Rectangle {
                    x: 372; y: 374
                    width: parent.width - x; height: 302
                    color: root.c.slip
                    readonly property var paper: ({ fg: root.c.onSlip, muted: root.c.onSlip, acc: root.c.onSlip, bg: root.c.slip })
                    Rectangle { width: 8; height: parent.height; color: root.c.obi }
                    Part { x: 24; y: -2; width: parent.width - 40; name: "n"; text: "note"; colors: parent.paper; note: Memo.trouble || (board.typing === "note" ? "kept" : "") }
                    Serif { t: root.t; visible: !Memo.text && board.typing !== "note"; x: 24; y: 62; text: "nothing written yet"; color: root.c.onSlip; opacity: 0.6; font { pixelSize: 22; italic: true } }
                    Flickable {
                        id: leaf
                        x: 24; y: 54; width: parent.width - 40; height: 236
                        clip: true
                        contentHeight: Math.max(height, note.implicitHeight)
                        boundsBehavior: Flickable.StopAtBounds
                        BoardText {
                            id: note
                            board: root.desk
                            width: leaf.width; height: leaf.contentHeight
                            color: root.c.onSlip; selectionColor: root.c.onSlip; selectedTextColor: root.c.slip
                            font { family: root.t.fonts.display; pixelSize: 21 }
                            onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                            cursorDelegate: Rectangle { visible: note.writes; width: 3; color: root.c.onSlip }
                        }
                    }
                }

                // the last pictures, as plates of the book
                Item {
                    y: 744
                    width: parent.width
                    Part { name: "s"; text: "screenshots"; note: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "" : "none yet") }
                    Repeater {
                        model: Math.min(3, board.shots.length)
                        Item {
                            id: photo
                            required property int index
                            readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                            readonly property var one: board.shots[first + index] ?? null
                            readonly property bool mine: !!one && board.shot === one
                            readonly property real side: (contents.width - 40) / 3
                            x: index * (side + 20); y: 54
                            width: side; height: 152
                            Rectangle { width: parent.side; height: 124; color: root.c.card }
                            Image { width: photo.side; height: 124; source: photo.one?.url ?? ""; sourceSize.width: 420; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                            Rectangle { width: photo.side; height: 124; color: "transparent"; border { width: photo.mine ? 4 : Math.ceil(root.hair); color: photo.mine ? root.c.acc : root.c.muted } }
                            Serif { t: root.t; y: 134; width: parent.width; text: photo.one?.when ?? ""; color: photo.mine ? root.c.fg : root.c.muted; font { pixelSize: 18; italic: true } }
                            MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                        }
                    }
                }
            }

            // ---- the flap: the machine, and who works in it
            Rectangle {
                id: leaf2
                x: root.flap
                width: 488; height: parent.height
                color: root.c.card
                Item {
                    x: 44; y: 24
                    width: 400
                    readonly property int minutes: Math.floor(parseFloat(uptime.text()) / 60) || 0
                    Head { t: root.t; c: root.c; text: "machine"; note: "up " + (parent.minutes >= 1440 ? Math.floor(parent.minutes / 1440) + " d " : "") + (parent.minutes >= 60 ? Math.floor(parent.minutes / 60) % 24 + " h " : "") + parent.minutes % 60 + " min" }
                    Repeater {
                        id: machine
                        readonly property var rows: [
                            { name: "Processor", text: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                            { name: "Graphics", text: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                            { name: "Memory", text: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory }]
                        model: 3          // a number: a meter stays while its words change
                        Item {
                            id: meter
                            required property int index
                            readonly property var one: machine.rows[index]
                            y: 42 + 118 * index
                            width: 400; height: 118
                            Serif { t: root.t; y: 24; text: meter.one.name; color: root.c.fg; font.pixelSize: 24 }
                            Row {
                                anchors.right: parent.right
                                spacing: 12
                                Serif { t: root.t; y: 10; text: meter.one.text; color: root.c.fg; font { pixelSize: 42; features: { "lnum": 1 } } }
                                Small { visible: text; y: 26; text: meter.one.note }
                            }
                            // Engraved: a line for the load, hatched down to its base.
                            Row {
                                y: 60
                                height: 50
                                spacing: 4
                                Repeater {
                                    model: 60
                                    Rectangle {
                                        required property int index
                                        anchors.bottom: parent.bottom
                                        width: 2.7; height: 2 + 0.48 * Math.min(100, meter.one.past?.[index] ?? 0)
                                        color: index === 59 ? root.c.acc : root.c.fg
                                    }
                                }
                            }
                        }
                    }
                    Part { y: 396; name: "p"; text: "programs"; note: board.programs.length ? "× asks first" : "counting" }
                    Repeater {
                        model: board.programs.length
                        Item {
                            id: work
                            required property int index
                            readonly property var one: board.programs[index] ?? null
                            visible: !!one
                            y: 448 + 46 * index
                            width: 400; height: 46
                            HoverHandler { id: on }
                            Mark { visible: board.part === "p" && board.at === work.index }
                            MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                            Seal { y: 7; width: 30; height: 30; t: root.t; ink: root.c.fg; ground: root.c.card; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                            Serif { t: root.t; x: 42; y: 9; width: 150; text: work.one?.name ?? ""; color: root.c.fg; font { pixelSize: 21; italic: on.hovered } }
                            // How much of the processor, as a rule under its name.
                            Rectangle { x: 42; y: 38; width: 326; height: root.hair; color: root.c.muted }
                            Rectangle { x: 42; y: 36; width: 326 * Math.min(1, (work.one?.cpu ?? 0) / 100); height: 4; color: work.one?.cpu > 80 ? root.c.acc : root.c.fg }
                            Small { x: 196; y: 10; width: 74; horizontalAlignment: Text.AlignRight; text: Math.round(work.one?.cpu ?? 0) + "%"; color: work.one?.cpu > 80 ? root.c.acc : root.c.fg }
                            Small { x: 280; y: 10; width: 88; horizontalAlignment: Text.AlignRight; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                            Cross { anchors.right: parent.right; y: 9; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                        }
                    }
                    // the disks: a click opens one
                    Column {
                        y: 694
                        width: 400
                        Head { t: root.t; c: root.c; text: "disks"; note: Net.online ? "net ↓ " + Net.rate + " mb/s" : "no net" }
                        Repeater {
                            model: Math.min(3, Stats.disks.length)
                            Item {
                                id: disk
                                required property int index
                                readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                                width: 400; height: 48
                                Serif { t: root.t; y: 12; width: 200; text: disk.one.path === "/" ? "System" : disk.one.name; color: root.c.fg; font { pixelSize: 21; underline: opens.containsMouse } }
                                Small { anchors.right: parent.right; y: 12; text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                                Rectangle { y: 41; width: 400; height: root.hair; color: root.c.muted }
                                Rectangle { y: 39; width: 400 * disk.one.used / disk.one.all; height: 4; color: disk.one.used / disk.one.all > 0.9 ? root.c.acc : root.c.fg }
                                MouseArea { id: opens; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                            }
                        }
                    }
                    Row {
                        y: 916
                        width: 400
                        spacing: 12
                        Button { key: "u"; strong: board.part === "u"; onClicked: board.goTo("u") }
                        Serif {
                            t: root.t
                            y: 4
                            width: 400 - 42 - (install.visible ? install.width + 12 : 0)
                            text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : "")
                            color: root.c.fg
                            font { pixelSize: 22; italic: true }
                            MouseArea { anchors { fill: parent; margins: -6 } enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") }
                        }
                        Button { id: install; visible: Updates.list.length > 0; key: "install"; onClicked: { board.goTo("u"); Updates.install() } }
                    }
                }
            }

            Repeater {
                model: [root.spine, root.back, root.flap]
                Fold { required property real modelData; x: modelData; height: jacket.height }
            }
            Rectangle { anchors.fill: parent; color: "transparent"; border { width: Math.ceil(root.hair); color: root.c.rule } }
        }

        // ---- the obi, wrapped around everything: the song
        Rectangle {
            id: band
            readonly property var player: Media.player
            y: 1060
            width: parent.width; height: 328
            color: root.t.dark.obi
            MouseArea { anchors.fill: parent }

            component Label: Mono { t: root.t; color: root.ink; font.pixelSize: 17 }
            component Knob: Rectangle {
                id: knob
                property string path
                signal clicked
                width: 52; height: 44
                color: touch.containsMouse && enabled ? root.ink : "transparent"
                border { width: Math.ceil(root.hair); color: root.ink }
                opacity: enabled ? 1 : 0.4
                Picto { anchors.centerIn: parent; field: 20; solid: true; color: touch.containsMouse && knob.enabled ? root.t.dark.obi : root.ink; path: knob.path }
                MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; onClicked: knob.clicked() }
            }

            // on the front
            Rectangle {
                x: 128; y: 42
                width: 244; height: 244
                color: root.ink
                Text { anchors.centerIn: parent; text: "帯"; color: root.t.dark.obi; font { family: "Noto Serif CJK JP"; weight: Font.Medium; pixelSize: 168 } }
                Image { anchors { fill: parent; margins: 1 } source: Media.cover; sourceSize: Qt.size(488, 488); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            Item {
                x: 412
                width: jacket.x + root.spine - x - 48; height: parent.height
                Label { y: 38; text: "// " + (!band.player || Media.playing ? "now playing" : "paused"); font { pixelSize: 16; letterSpacing: 1.3 } }
                Row {
                    visible: Mpris.players.values.length > 1
                    anchors.right: parent.right
                    y: 30
                    spacing: 8
                    Repeater {
                        model: Mpris.players.values.slice(0, 3)
                        Button { required property var modelData; ink: root.ink; faint: root.ink; back: root.t.dark.obi; strong: modelData === band.player; key: Notifs.clean(modelData.identity, 12).toLowerCase(); onClicked: Media.chosen = modelData.dbusName }
                    }
                }
                Serif {
                    t: root.t
                    y: 70
                    width: parent.width; height: 76
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 40
                    verticalAlignment: Text.AlignVCenter
                    text: band.player ? Media.title : "Nothing playing"
                    color: root.ink
                    font { pixelSize: 64; italic: true }
                }
                Label { y: 150; width: parent.width; font.pixelSize: 19; text: band.player ? [Media.artist, Media.album].filter(s => s).join(" · ") || "unknown artist" : "play a song and it shows up here" }
                Row {
                    visible: !!band.player
                    y: 194
                    spacing: 8
                    Knob { enabled: Media.canPrevious; path: "M3 3h2.500v14H3zM17 3v14L6.500 10z"; onClicked: Media.previous() }
                    Knob { enabled: !!band.player?.canTogglePlaying; path: Media.playing ? "M4 3h4v14H4zM12 3h4v14h-4z" : "M4 3v14l13-7z"; onClicked: Media.toggle() }
                    Knob { enabled: Media.canNext; path: "M14.500 3H17v14h-2.500zM3 3v14l10.500-7z"; onClicked: Media.next() }
                }
                Item {
                    visible: !!band.player
                    x: 204; y: 194
                    width: parent.width - x; height: 44
                    readonly property bool known: !!band.player?.lengthSupported && band.player.length > 0
                    readonly property real part: known ? Math.min(1, band.player.position / band.player.length) : 0
                    Rectangle { y: 21; width: parent.width; height: root.hair; color: root.ink }
                    Rectangle { y: 20; width: parent.width * parent.part; height: 3; color: root.ink }
                    Rectangle { visible: parent.known; x: parent.part * (parent.width - width); y: 9; width: 11; height: 26; color: root.ink }
                    MouseArea { anchors.fill: parent; enabled: parent.known && band.player.canSeek; onClicked: event => band.player.position = band.player.length * event.x / width }
                }
                Verse { visible: Lyrics.here; t: root.t; y: 282; width: parent.width; text: Lyrics.line || "⁂"; color: root.ink; font.pixelSize: 27 }
                Label { visible: !!band.player; x: 204; y: 246; text: Media.time.split(" / ")[0] }
                Label { visible: !!band.player; anchors.right: parent.right; y: 246; text: Media.time.split(" / ")[1] ?? "" }
            }

            // on the spine
            Tate { x: jacket.x + root.spine + 62 - width / 2; y: 34; size: 44; gap: 0.18; text: "第" + Words.numeral(board.week) + "週"; color: root.ink }

            // on the back: the date as a real bar code (Code 39), and the eight switches as coupons, printed full when they are on.
            // While a song plays the bars are as high as the last five seconds were loud.
            Item {
                id: code
                readonly property real k: width / 417
                x: jacket.x + root.back + 48; y: 28
                width: root.flap - root.back - 96
                Repeater {
                    model: Words.bars(Qt.formatDate(board.now, "yyyyMMdd"))
                    Rectangle {
                        required property var modelData
                        required property int index
                        x: modelData[0] * code.k
                        width: modelData[1] * code.k
                        height: Media.playing ? Math.round(8 + 46 * Math.sqrt(Media.wave[Math.floor(index * 64 / 50)])) : 54
                        y: 54 - height
                        color: root.ink
                    }
                }
                Repeater {
                    model: 8
                    Rectangle {
                        id: sw
                        required property int index
                        readonly property var one: board.switches[index]
                        readonly property color tint: one.on ? root.t.dark.obi : root.ink
                        x: index % 4 * (width + 10); y: 74 + 102 * (index >> 2)
                        width: (code.width - 30) / 4; height: 92
                        opacity: one.here ? 1 : 0.45
                        color: one.on ? root.ink : hit.containsMouse ? Qt.alpha(root.ink, 0.12) : "transparent"
                        border { width: Math.ceil(root.hair); color: root.ink }
                        Label { anchors { right: parent.right; rightMargin: 12 } y: 10; text: sw.index + 1; color: sw.tint; font.bold: true }
                        Serif { t: root.t; x: 13; y: 36; width: parent.width - 22; text: sw.one.label; color: sw.tint; font { pixelSize: 23; italic: true } }
                        Label { x: 13; y: 64; width: parent.width - 22; text: sw.one.detail.replace("mullvad · ", ""); color: sw.tint; font.pixelSize: 15 }
                        MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
                    }
                }
            }

            // on the flap: how loud each one is, and the way out
            Item {
                x: jacket.x + root.flap + 44; y: 18
                width: 400
                Part { name: "v"; text: "loudness"; colors: root.printed; opens: Audio.speakers.length > 1; note: Audio.name(Audio.speaker).toLowerCase(); onClicked: board.output() }
                Label { visible: !Audio.speaker; y: 56; text: "no speaker" }
                Repeater {
                    model: Math.min(5, board.voices.length)
                    Level {
                        id: voice
                        required property int index
                        readonly property int nth: (board.part === "v" ? 5 * Math.floor(board.at / 5) : 0) + index
                        readonly property var one: board.voices[nth] ?? null
                        function mine() { board.goTo("v"); board.at = nth }
                        visible: !!one?.node
                        y: 50 + 40 * index
                        t: root.t; c: root.printed
                        label: one?.name ?? ""
                        value: one?.volume ?? 0
                        muted: one?.muted ?? false
                        mutes: true
                        onMoved: value => { mine(); board.loud(one, value) }
                        onMute: board.mute(one)
                        Rectangle { visible: board.part === "v" && board.at === voice.nth; x: -26; y: 11; width: 14; height: 19; color: root.ink }
                    }
                }
                Row {
                    y: 262
                    spacing: 16
                    Repeater {
                        model: [["?", "all keys"], ["esc", "close"]]
                        Button { required property var modelData; ink: root.ink; faint: root.ink; back: root.t.dark.obi; key: modelData[0]; label: modelData[1]; onClicked: modelData[0] === "?" ? board.help = true : root.leave() }
                    }
                }
            }
            Repeater {
                model: [root.spine, root.back, root.flap]
                Rectangle { required property real modelData; x: jacket.x + modelData; width: root.hair; height: band.height; color: root.ink }
            }
            Dashes { y: 327; width: parent.width; color: root.ink }
        }

        // ---- a slip over it all: the question, or the keys
        Rectangle { visible: board.help || !!board.question; y: -200; width: parent.width; height: 1588; color: Qt.alpha(root.c.bg, 0.8); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Rectangle {
            id: slip
            readonly property var q: board.question
            visible: board.help || !!q
            x: (parent.width - width) / 2; y: q ? 480 : 400
            width: q ? 820 : 980; height: q ? 274 : 560
            color: root.c.slip
            MouseArea { anchors.fill: parent; onClicked: if (!slip.q) board.help = false }
            Rectangle { width: 12; height: parent.height; color: root.c.obi }
            Dashes { upright: true; x: 12; width: 1; height: parent.height; color: root.c.onSlip }
            Serif { t: root.t; x: 56; y: 50; width: parent.width - 96; text: slip.q ? slip.q.title.charAt(0).toUpperCase() + slip.q.title.slice(1) : "Every key"; color: root.c.onSlip; font { pixelSize: 48; italic: true } }
            Serif { t: root.t; visible: !!slip.q; x: 56; y: 118; width: parent.width - 96; text: slip.q?.line ?? ""; color: root.c.onSlip; font.pixelSize: 23 }
            Row {
                x: 56; y: 180
                spacing: 14
                Repeater {
                    model: slip.q ? [slip.q.no, slip.q.yes] : []
                    Rectangle {
                        id: answer
                        required property string modelData
                        required property int index
                        readonly property bool on: board.sure === (index === 1)
                        width: said.implicitWidth + 44; height: 46
                        color: on ? root.c.onSlip : "transparent"
                        border { width: 1; color: root.c.onSlip }
                        Mono { id: said; t: root.t; anchors.centerIn: parent; text: answer.modelData; color: answer.on ? root.c.slip : root.c.onSlip }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: board.sure = answer.index === 1; onClicked: board.answer(answer.index === 1) }
                    }
                }
            }
            Repeater {
                model: slip.q ? [] : board.keys
                Button { required property var modelData; required property int index; button: false; x: 56 + 460 * (index >> 3); y: 128 + 50 * (index & 7); ink: root.c.onSlip; faint: root.c.onSlip; back: root.c.slip; key: modelData[0]; label: modelData[1] }
            }
        }
    }
}
