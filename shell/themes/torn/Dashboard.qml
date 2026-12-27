import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: the tape over everything, torn in two rows with her eyes between them. Above, the day and the focus burnt into the
// wound, to do and the days on tape. Under her eyes the switches, plates that slide out when they are on. Below, the machine on
// tape, what plays and how loud in the wound, and a note on a plate of light. An upright screen has them one under the other.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var tape: Object.assign({}, t, { dark: Object.assign({}, c, { fg: c.onTape, muted: c.grey, card: c.tape, cast: 0 }) })
    readonly property var wound: Object.assign({}, t, { dark: Object.assign({}, c, { fg: c.ink, muted: c.dim, card: c.void, cast: light ? 0 : 3 }) })
    readonly property bool tall: screen.width < 1.2 * screen.height
    readonly property real unit: tall ? Math.min(screen.width / 1400, screen.height / 2560) : Math.min(screen.height / 1440, screen.width / 2300)
    readonly property real wide: screen.width / unit
    readonly property var desk: board          // inside a component `board: board` would mean itself
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    property real openedAt: Date.now()
    property bool full: false              // the many small bars come a frame after the rest, so that it opens at once
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: if (Look.motion !== "none") come.start()

    screen: bar.screen
    color: c.void
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: bar.exclusiveZone
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { up.reload() } }
    readonly property int minutes: Math.floor(parseFloat(up.text()) / 60) || 0

    function until(date) {
        const m = Math.round((date - board.now) / 60000), h = Math.floor(m / 60);
        return h < 1 ? `${m} min` : h < 48 ? `${h} h ${String(m % 60).padStart(2, "0")}` : `${Math.round(h / 24)} days`;
    }

    component Burnt: Dot { t: root.t; height: 44; color: root.c.ink; cast: root.light ? 0 : 3; font.pixelSize: 32 }
    component Dim: Burnt { height: 30; color: root.c.dim; font.pixelSize: 24 }
    component Word: Dot { t: root.t; height: 36; color: root.c.onTape }
    component Faint: Word { color: root.c.grey; font.pixelSize: 22 }
    component Cap: Key { t: root.t; ink: root.c.ink; back: root.c.void; size: 24; button: true }
    component TapeCap: Cap { ink: root.c.onTape; back: root.c.tape }
    // The head of a part with its key, which is lit while the part has the keys.
    component Part: Item {
        id: part
        property string name
        property string text
        property string note
        property bool opens: false
        property bool taped: true
        signal clicked
        width: parent?.width ?? 0
        height: 44
        Cap { id: cap; y: 6; ink: part.taped ? root.c.onTape : root.c.ink; back: part.taped ? root.c.tape : root.c.void; text: part.name; on: board.part === part.name; onClicked: part.name === "t" ? board.write() : part.name === "n" ? board.note() : board.goTo(part.name) }
        Heading { x: cap.width + 14; width: parent.width - x; y: 2; height: 38; t: part.taped ? root.tape : root.wound; text: part.text; note: part.note; opens: part.opens; onClicked: part.clicked() }
    }
    component Field: BoardField {
        id: field
        board: root.desk
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.onTape; selectionColor: root.c.hot; selectedTextColor: "#ffffff"
        font { family: root.t.fonts.display; pixelSize: 26 }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 13; color: root.c.hot }
    }
    component Cross: Word {              // takes a line away
        id: cross
        signal pressed
        text: "×"; font.pixelSize: 30
        color: gone.containsMouse ? root.c.onTape : root.c.grey
        MouseArea { id: gone; anchors { fill: parent; leftMargin: -8; rightMargin: -8 } hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Mine: Rectangle { x: -14; width: parent.width + 28; height: parent.height; color: root.c.rim; Rectangle { width: 8; height: parent.height; color: root.c.hot } }      // the line that has the keys

    FocusScope {
        id: page
        width: root.wide
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        MouseArea { anchors.fill: parent; onClicked: board.stop() }
        ParallelAnimation {
            id: come
            NumberAnimation { target: above; property: "x"; from: 160; to: 0; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { target: below; property: "x"; from: -160; to: 0; duration: 120; easing.type: Easing.OutQuad }
        }

        // ---- her eyes, as far as they are open here
        Item {
            y: above.height
            width: parent.width; height: plates.y - y + 30
            clip: true
            Rectangle { anchors.fill: parent; color: root.light ? root.c.rim : "#000000" }
            Picture {
                y: (parent.height - 30 - height) / 2
                width: Math.max(parent.width, (parent.height - 30) * 2560 / 242); height: width * 242 / 2560
                sourceSize: Qt.size(2560, 1440)
                sourceClipRect: Qt.rect(0, 580, 2560, 242)
                from: {
                    const own = Look.picture("torn"), all = [root.t.dir + (root.light ? "art/wall-light.jpg" : "art/wall.jpg")];
                    return own ? [root.light ? own.replace(/([^/]+)$/, "light/$1") : own, ...all] : all;
                }
            }
            Rip { t: root.t; dark: root.light; y: 1; width: parent.width; height: 12; row: 2; from: 300 }
        }

        // ---- the switches: a plate slides out and up when it is on
        Item {
            id: plates
            readonly property int row: root.tall ? 4 : 8
            y: below.y - height
            width: parent.width; height: root.tall ? 130 : 66
            Rectangle { y: 30; width: parent.width; height: parent.height - 30; color: root.c.tape }
            Repeater {
                model: 8
                Rectangle {
                    id: sw
                    required property int index
                    readonly property var one: board.switches[index]
                    readonly property color ink: one.on ? root.c.onPlate : root.c.onTape
                    x: index % plates.row * plates.width / plates.row; y: 65 * Math.floor(index / plates.row) + (one.on ? -14 : 0)
                    width: plates.width / plates.row - 6; height: 60
                    color: one.on ? root.c.plate : hit.containsMouse ? root.c.rim : root.c.tape
                    border { width: one.on ? 0 : 2; color: root.c.rim }
                    Rectangle { visible: sw.one.on; z: -1; x: 6; y: 6; width: parent.width; height: parent.height; color: root.c.hot }
                    Row {
                        opacity: sw.one.here ? 1 : 0.5
                        x: 16; height: parent.height
                        spacing: 14
                        Key { t: root.t; anchors.verticalCenter: parent.verticalCenter; ink: sw.ink; back: root.c.plate; text: sw.index + 1 }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Word { height: 30; text: sw.one.label; color: sw.ink; font.pixelSize: 26 }
                            Word { height: 22; width: Math.min(implicitWidth, sw.width - 74); text: sw.one.detail.replace("mullvad · ", ""); color: sw.one.on ? root.c.onPlateSub : root.c.grey; font.pixelSize: 18 }
                        }
                    }
                    MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
                }
            }
        }

        Item {
            id: above
            width: parent.width; height: root.tall ? 1146 : 580
            z: 1        // the towns lie over what is under them

            // ---- the day, and the focus
            Item {
                id: day
                readonly property var now: Weather.now
                readonly property var sun: now ? [["sun", now.daily.sunrise[0]], ["dusk", now.daily.sunset[0]], ["sun", now.daily.sunrise[1]]].find(s => new Date(s[1]) > board.now) : null
                x: 64
                z: 1
                width: root.tall ? root.wide / 2 - 88 : 664; height: 580
                Counter { id: counter; y: 6; t: root.t; size: 176; ink: root.c.ink; cut: root.c.cast; digits: [Settings.hour(board.now), Qt.formatTime(board.now, "mm")]; half: Settings.half(board.now) }
                Item {
                    x: counter.width + 26; y: 10
                    width: parent.width - x
                    z: 1
                    Burnt { height: 40; width: parent.width; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; text: Settings.date(board.now, "ddd d MMMM").toLowerCase() }
                    Dim { y: 40; width: parent.width; text: "日月火水木金土"[board.now.getDay()] + "曜日 · week " + board.week }
                    Town {
                        id: town
                        y: 72
                        height: 36
                        t: root.wound
                        size: 26
                        family: root.t.fonts.display
                        ink: root.c.ink; faint: root.c.dim; ground: root.c.void; accent: open ? root.c.ink : root.c.dim
                        width: parent.width
                    }
                    Burnt { visible: !town.open; y: 108; height: 40; width: parent.width; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; text: day.now ? Weather.name(day.now.current.weather_code) + " " + Math.round(day.now.current.temperature_2m) + "°" : Weather.place ? "no weather yet" : "for the weather" }
                }
                // Twelve hours: a cell stands up where it rains.
                Repeater {
                    model: Weather.rain.length
                    Item {
                        id: hour
                        required property int index
                        readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                        readonly property bool wet: one.rain >= 0.1
                        x: index * day.width / 12; y: 176; width: day.width / 12 - 5; height: 82
                        Rectangle { visible: hour.wet; x: 3; y: bar.y + 3; width: bar.width; height: bar.height; color: root.light ? root.c.hot : "#000000" }
                        Rectangle { id: bar; anchors.bottom: parent.bottom; anchors.bottomMargin: 28; width: parent.width; height: hour.wet ? Math.min(52, 14 + 12 * hour.one.rain) : 8; color: hour.wet ? root.c.ink : root.c.cut; opacity: hour.wet ? 1 : 0.45 }
                        Dim { anchors.bottom: parent.bottom; height: 24; text: hour.one.at; font.pixelSize: 20 }
                    }
                }
                Burnt { visible: Weather.rain.length > 0; y: 260; height: 34; width: parent.width; text: Weather.rainWords || "no rain in sight"; font.pixelSize: 26 }
                Dim { y: 294; width: parent.width; font.pixelSize: 22; text: [day.sun ? `${day.sun[0]} ${Settings.time(new Date(day.sun[1]))}` : "", ...Weather.days.slice(0, 3).map(then => then.at + " " + then.warm + " " + Weather.name(then.code))].filter(s => s).join(" · ") }

                Rectangle { y: 340; width: parent.width; height: 3; color: root.c.dim }
                Part { y: 350; taped: false; name: "f"; text: "focus"; note: Pomodoro.running ? "until " + Settings.time(new Date(Date.now() + Pomodoro.left * 1000)) : Pomodoro.begun ? "waits" : Pomodoro.today + " today" }
                Burnt { id: left; y: 398; height: 112; width: implicitWidth; elide: Text.ElideNone; text: Pomodoro.time; cast: root.light ? 0 : 5; font.pixelSize: 124 }
                Burnt { x: left.width + 26; y: 406; height: 40; width: parent.width - x; text: root.main ? root.main.what : Pomodoro.begun ? "the clock runs" : "nothing on the list"; font.pixelSize: 26 }
                Row {
                    x: left.width + 26; y: 456
                    spacing: 14
                    Cap { size: 28; on: true; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                    Cap { size: 28; visible: Pomodoro.begun; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                }
                Cells { y: 526; c: root.c; count: 30; wide: day.width / 30 - 3; tall: 26; value: Pomodoro.begun ? 1 - Pomodoro.left / Pomodoro.total : 0 }
            }

            // ---- to do
            Slab {
                t: root.t; c: root.c
                x: root.tall ? root.wide / 2 : 780
                width: root.tall ? root.wide / 2 : parent.width - x; height: 566
            }
            Item {
                id: todo
                x: root.tall ? root.wide / 2 + 40 : 824; y: 8
                width: root.tall ? root.wide / 2 - 88 : 690
                Part { name: "t"; text: "to do"; note: (Todo.tasks.length ? Todo.tasks.length + " open" : "all done") + (list.below > 0 ? `, ${list.below} more below` : "") }
                Item {
                    id: fresh
                    readonly property bool on: board.typing === "new"
                    y: 52; width: parent.width; height: 44
                    Word { height: 42; text: "+"; font.pixelSize: 32 }
                    Faint { visible: !fresh.on || !board.draft; x: 36; height: 42; text: fresh.on ? "fri 18:00 call home" : "a new one, like: tomorrow 9:30 dentist"; font.pixelSize: 26 }
                    MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                    Field { x: 36; width: told.x - x - 12; height: 42; what: "new" }
                    Rectangle { id: told; visible: fresh.on && !!board.draft; anchors.right: parent.right; y: 4; width: visible ? read.implicitWidth + 20 : 0; height: 32; color: root.c.hot; Dot { id: read; t: root.t; anchors.centerIn: parent; text: board.meaning || "enter adds it"; color: "#ffffff" } }
                    Rectangle { y: 41; width: parent.width; height: 3; color: fresh.on ? root.c.hot : root.c.rim }
                }
                Word { visible: !board.tasks.length; y: 108; text: "nothing left to do"; font.pixelSize: 28 }
                ListView {
                    id: list
                    readonly property int below: board.tasks.length - Math.round((contentY + height) / 44)
                    readonly property int at: board.part === "t" ? board.at : -1
                    x: -14; y: 104; width: parent.width + 28; height: 440
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: board.tasks.length          // a number: the list stays where it is when one changes
                    onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                    delegate: Item {
                        id: line
                        required property int index
                        width: list.width; height: 44
                        Item {
                            id: job
                            readonly property var task: board.tasks[line.index] ?? null
                            readonly property bool done: task?.done ?? false
                            readonly property bool edits: board.typing === "edit" && board.edited === task
                            x: 14; width: todo.width; height: 44
                            HoverHandler { id: over }
                            Mine { visible: !!job.task && board.task === job.task && !fresh.on }
                            Rectangle {
                                y: 11; width: 22; height: 22
                                color: job.done ? root.c.onTape : job.task === Todo.next ? root.c.hot : "transparent"
                                border { width: 3; color: root.c.onTape }
                                Rectangle { visible: box.containsMouse; anchors { fill: parent; margins: 6 } color: job.done ? root.c.tape : root.c.onTape }
                                MouseArea { id: box; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                            }
                            Word {
                                visible: !job.edits
                                x: 36; width: when.x - x - 14; height: 44
                                text: job.task?.what ?? ""
                                color: job.done ? root.c.grey : root.c.onTape
                                font { pixelSize: 28; strikeout: job.done; underline: words.containsMouse }
                                MouseArea { id: words; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                            }
                            Loader { active: job.edits; x: 36; width: when.x - x - 24; height: 44; sourceComponent: Field { what: "edit" } }
                            Faint { id: when; x: parent.width - 34 - implicitWidth; height: 44; text: job.edits ? board.meaning || "enter keeps it" : job.done ? "done" : (Todo.late(job.task) ? "late, " : "") + board.when(job.task); color: job.edits || !job.done && (job.task === Todo.next || Todo.late(job.task)) ? root.c.onTape : root.c.grey; font.pixelSize: 24 }
                            Cross { visible: over.hovered && !job.edits; anchors.right: parent.right; height: 44; onPressed: Todo.remove(job.task) }
                        }
                    }
                }
            }

            // ---- the days
            Slab { visible: root.tall; t: root.t; c: root.c; y: 580; width: parent.width; height: 566 }
            Item {
                id: days
                readonly property real cell: width / 7
                x: root.tall ? 64 : 1570; y: root.tall ? 588 : 8
                width: root.wide - x - 56
                function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
                Part { width: parent.width - 100; name: "d"; text: Settings.date(board.day, "MMMM yyyy").toLowerCase() }
                Row {
                    anchors.right: parent.right; y: 6
                    spacing: 10
                    TapeCap { text: "←"; onClicked: days.turn(-1) }
                    TapeCap { text: "→"; onClicked: days.turn(1) }
                }
                Repeater { model: Settings.weekdays; Faint { required property string modelData; required property int index; x: index * days.cell; y: 54; width: days.cell; height: 40; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 26 } }
                Repeater {
                    model: 42
                    Item {
                        id: cell
                        required property int index
                        readonly property var one: board.month[index]
                        readonly property bool lit: one.today || one.marked
                        readonly property color ink: lit ? root.c.onPlate : !one.inside ? root.c.rim : one.date < board.now ? root.c.grey : root.c.onTape
                        x: index % 7 * days.cell; y: 98 + Math.floor(index / 7) * 63
                        width: days.cell; height: 63
                        Rectangle { visible: cell.lit; x: 10; y: 9; width: parent.width - 8; height: 54; color: root.c.hot }
                        Rectangle { visible: cell.lit || cell.one.picked || near.containsMouse; x: 4; y: 3; width: parent.width - 8; height: 54; color: cell.lit ? root.c.plate : near.containsMouse ? root.c.rim : "transparent"; border { width: cell.one.picked ? 4 : 0; color: cell.lit ? root.c.hot : root.c.onTape } }
                        Word { y: 3; width: parent.width; height: 48; horizontalAlignment: Text.AlignHCenter; text: cell.one.date.getDate(); color: !cell.lit && near.containsMouse ? root.c.onTape : cell.ink; font.pixelSize: 32 }
                        Rectangle { visible: cell.one.tasks > 0; anchors.horizontalCenter: parent.horizontalCenter; y: 48; width: 16 * Math.min(4, cell.one.tasks); height: 4; color: cell.lit ? root.c.onPlate : root.c.hot }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                    }
                }
                // what stands on the day that is chosen, and the line to write on it
                Item {
                    id: plan
                    readonly property bool on: board.typing === "day"
                    readonly property var there: board.on(board.day).filter(task => !task.done)
                    y: 488; width: parent.width; height: 52
                    MouseArea { anchors.fill: parent; enabled: !plan.on; cursorShape: Qt.IBeamCursor; onClicked: board.open(board.day) }
                    Rectangle { id: dated; width: said.implicitWidth + 24; height: 42; color: plan.on ? root.c.hot : root.c.rim; Dot { id: said; t: root.t; anchors.centerIn: parent; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase(); color: plan.on || !root.light ? "#ffffff" : root.c.onTape } }
                    Field { x: dated.width + 16; width: parent.width - x; height: 42; what: "day" }
                    Word { visible: !plan.on; x: dated.width + 16; width: parent.width - x; height: 42; text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free. enter writes on it" : "nothing planned"); font.pixelSize: 26 }
                    Rectangle { y: 42; width: parent.width; height: 3; color: plan.on ? root.c.hot : root.c.rim }
                }
            }
        }

        Item {
            id: below
            y: page.height - height
            width: parent.width; height: root.tall ? 1070 : 540

            // ---- the machine, with the last two minutes behind each number, and who works in it
            Slab {
                t: root.t; c: root.c
                width: root.tall ? parent.width : 1240; height: 540
                Item {
                    id: works
                    x: 64; y: 8; width: root.tall ? 640 : 560
                    Part { name: "p"; text: "programs"; note: board.programs.length ? "× asks first" : "counting" }
                    Repeater {
                        model: board.programs.length
                        Item {
                            id: work
                            required property int index
                            readonly property var one: board.programs[index] ?? null
                            readonly property real load: one?.cpu ?? 0
                            visible: !!one
                            y: 54 + 56 * index; width: works.width; height: 56
                            HoverHandler { id: on }
                            Mine { visible: board.part === "p" && board.at === work.index }
                            MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                            Emblem { y: 10; width: 36; height: 36; t: root.t; on: root.light; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                            Word { x: 50; width: 156; height: 56; text: (work.one?.name ?? "").toLowerCase(); font { pixelSize: 28; underline: on.hovered } }
                            Cells { x: 214; y: 20; c: root.c; tape: true; count: 10; wide: 11; tall: 18; value: Math.min(1, work.load / 100) }
                            Word { x: 352; width: 74; height: 56; horizontalAlignment: Text.AlignRight; text: Math.round(work.load) + "%"; color: work.load > 80 ? root.c.alarm : root.c.onTape; font.pixelSize: 28 }
                            Faint { x: 430; width: 88; height: 56; horizontalAlignment: Text.AlignRight; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                            Cross { anchors.right: parent.right; height: 56; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                        }
                    }
                    Rectangle { y: 346; width: parent.width; height: 3; color: root.c.rim }
                    // the disks: a click opens one
                    Repeater {
                        model: Math.min(3, Stats.disks.length)
                        Item {
                            id: disk
                            required property int index
                            readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                            y: 354 + 42 * index; width: works.width; height: 42
                            Word { width: 200; height: 42; text: disk.one.path === "/" ? "system" : disk.one.name.toLowerCase(); font { pixelSize: 26; underline: opens.containsMouse } }
                            Cells { x: 214; y: 13; c: root.c; tape: true; count: 10; wide: 11; tall: 18; value: disk.one.used / disk.one.all }
                            Faint { anchors.right: parent.right; height: 42; text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                            MouseArea { id: opens; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                        }
                    }
                    Faint { y: 484; width: parent.width; height: 40; text: "on for " + (root.minutes >= 1440 ? Math.floor(root.minutes / 1440) + " d " : "") + (root.minutes >= 60 ? Math.floor(root.minutes / 60) % 24 + " h " : "") + root.minutes % 60 + " min · " + (Net.online ? "net ↓ " + Net.rate + " mb/s" : "no net") }
                }
                Item {
                    id: loads
                    x: works.x + works.width + 52; y: 8; width: parent.width - x - 40
                    Repeater {
                        id: machine
                        readonly property var rows: [
                            { name: "cpu", text: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                            { name: "gpu", text: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                            { name: "memory", text: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory }]
                        model: 3          // a number: a meter stays while its words change
                        Item {
                            id: meter
                            required property int index
                            readonly property var one: machine.rows[index]
                            y: 154 * index; width: loads.width; height: 150
                            Faint { height: 58; text: meter.one.name; font.pixelSize: 30 }
                            Row {
                                anchors.right: parent.right
                                spacing: 14
                                Word { height: 58; text: meter.one.text; font.pixelSize: 54 }
                                Faint { height: 64; visible: !!text; text: meter.one.note; font.pixelSize: 24 }
                            }
                            Rectangle { y: 62; width: parent.width; height: 78; color: root.light ? "#c5beab" : "#151516" }
                            Row {
                                y: 62; height: 78
                                spacing: 2
                                Repeater {
                                    model: root.full ? 60 : 0
                                    Rectangle {
                                        required property int index
                                        anchors.bottom: parent.bottom
                                        width: loads.width / 60 - 2; height: 4 + 4 * Math.round(0.18 * Math.min(100, meter.one.past?.[index] ?? 0))
                                        color: index === 59 ? root.c.hot : root.c.onTape
                                    }
                                }
                            }
                        }
                    }
                    Item {
                        y: 476; width: parent.width; height: 48
                        TapeCap { id: ucap; y: 8; text: "u"; on: board.part === "u"; onClicked: board.goTo("u") }
                        Word { x: ucap.width + 14; height: 46; width: (install.visible ? install.x - 12 : parent.width) - x; text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : ""); font.pixelSize: 26 }
                        TapeCap { id: install; visible: Updates.list.length > 0; anchors.right: parent.right; y: 8; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
                    }
                }
            }

            // ---- what plays, and how loud each one is
            Item {
                id: song
                readonly property var player: Media.player
                x: root.tall ? 64 : 1288; y: root.tall ? 544 : 8
                width: (root.wide - x - 56 - 44) / 2
                Rectangle { visible: sleeve.visible; x: 6; y: 14; width: 146; height: 146; color: root.light ? root.c.hot : "#000000" }
                Image { id: sleeve; visible: status === Image.Ready; y: 8; width: 146; height: 146; source: Media.cover; sourceSize: Qt.size(292, 292); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Item {
                    x: sleeve.visible ? 172 : 0; width: parent.width - x
                    Burnt { width: parent.width; height: 62; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 28; text: song.player ? Media.title : "silence"; font.pixelSize: 48 }
                    Dim { y: 60; width: parent.width; height: 36; text: song.player ? [Media.artist || "unknown artist", Media.album].filter(s => s).join(" · ") : "play something and it shows here"; font.pixelSize: 26 }
                    Row {
                        visible: !!song.player
                        y: 110
                        spacing: 12
                        Cap { size: 28; text: "back"; opacity: Media.canPrevious ? 1 : 0.5; onClicked: Media.previous() }
                        Cap { size: 28; text: Media.playing ? "pause" : "play"; on: true; onClicked: Media.toggle() }
                        Cap { size: 28; text: "next"; opacity: Media.canNext ? 1 : 0.5; onClicked: Media.next() }
                    }
                }
                Fader {
                    visible: !!song.player
                    t: root.wound
                    y: 168; width: song.width - 176; height: 34; pitch: 20
                    fixed: !song.player?.canSeek || !song.player?.lengthSupported
                    value: song.player?.lengthSupported && song.player.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0
                    onMoved: v => song.player.position = v * song.player.length
                }
                Burnt { visible: !!song.player; anchors.right: parent.right; y: 164; height: 40; text: Media.time.replace(/\b0(\d:)/g, "$1"); font.pixelSize: 26 }
                // the line that is sung, and while only music plays the last five seconds out of the speaker
                Burnt { visible: !!Lyrics.line; y: 212; width: parent.width; height: 48; text: Lyrics.line; font.pixelSize: 28 }
                Row {
                    visible: !Lyrics.line
                    y: 212; height: 48
                    spacing: (parent.width - 64 * 6) / 63
                    Repeater {
                        model: root.full ? 64 : 0
                        Rectangle { required property int index; anchors.bottom: parent.bottom; width: 6; height: 4 + 4 * Math.round(11 * Math.sqrt(Media.playing ? Media.wave[index] : 0)); color: root.c.ink }
                    }
                }
                Part { y: 282; taped: false; name: "v"; text: "loudness"; note: Audio.speaker ? Audio.name(Audio.speaker).toLowerCase() : "no speaker"; opens: Audio.speakers.length > 1; onClicked: board.output() }
                Repeater {
                    model: Math.min(4, board.voices.length)
                    Item {
                        id: voice
                        required property int index
                        readonly property int nth: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                        readonly property var one: board.voices[nth] ?? null
                        function mine() { board.goTo("v"); board.at = nth }
                        visible: !!one?.node
                        y: 332 + 46 * index; width: song.width; height: 46
                        Rectangle { visible: board.part === "v" && board.at === voice.nth; x: -14; width: parent.width + 28; height: 46; color: Qt.alpha(root.c.ink, 0.16); Rectangle { width: 8; height: 46; color: root.c.ink } }
                        Burnt { width: 158; height: 46; text: (voice.one?.name ?? "").toLowerCase(); font { pixelSize: 26; underline: mute.containsMouse } MouseArea { id: mute; anchors.fill: parent; hoverEnabled: true; onClicked: board.mute(voice.one) } }
                        Fader { t: root.wound; x: 168; y: 8; width: parent.width - x - 100; height: 30; value: voice.one?.volume ?? 0; dim: voice.one?.muted ?? false; onMoved: value => { voice.mine(); board.loud(voice.one, value) } }
                        Burnt { anchors.right: parent.right; height: 46; text: voice.one?.muted ? "muted" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; font.pixelSize: 28 }
                    }
                }
            }

            // ---- the note, on a plate of light, and the last pictures
            Item {
                id: paper
                x: song.x + song.width + 44; y: song.y
                width: song.width
                Rectangle { x: 8; y: 14; width: parent.width; height: 268; color: root.light ? root.c.hot : "#000000" }
                Rectangle {
                    y: 6; width: parent.width; height: 268
                    color: root.c.plate
                    MouseArea { anchors.fill: parent; onClicked: board.note() }
                    Cap { x: 18; y: 12; ink: root.c.onPlate; back: root.c.plate; text: "n"; on: board.part === "n"; onClicked: board.note() }
                    Word { x: 66; y: 10; text: "note"; color: root.c.onPlateSub }
                    Word { anchors { right: parent.right; rightMargin: 18 } y: 10; text: Memo.trouble || (board.typing === "note" ? "kept" : ""); color: root.c.onPlateSub }
                    Word { visible: !Memo.text && board.typing !== "note"; x: 18; y: 58; text: "nothing written yet"; color: root.c.onPlateSub; font.pixelSize: 26 }
                    Flickable {
                        id: leaf
                        x: 18; y: 56; width: parent.width - 36; height: 200
                        clip: true
                        interactive: contentHeight > height
                        contentHeight: Math.max(height, note.implicitHeight)
                        boundsBehavior: Flickable.StopAtBounds
                        BoardText {
                            id: note
                            board: root.desk
                            width: leaf.width; height: leaf.contentHeight
                            color: root.c.onPlate; selectionColor: root.c.hot; selectedTextColor: "#ffffff"
                            font { family: root.t.fonts.display; pixelSize: 26 }
                            onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                            cursorDelegate: Rectangle { visible: note.writes; width: 13; color: root.c.hot }
                        }
                    }
                }
                Part { y: 292; taped: false; name: "s"; text: "shots"; note: Shots.said || (board.shot ? "enter copies, e draws" : board.shots.length ? "" : "none yet") }
                Repeater {
                    model: Math.min(3, board.shots.length)
                    Item {
                        id: photo
                        required property int index
                        readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                        readonly property var one: board.shots[first + index] ?? null
                        readonly property bool mine: !!one && board.shot === one
                        x: index * (width + 20); y: 346; width: (paper.width - 40) / 3; height: 140
                        Rectangle { x: 6; y: 6; width: parent.width; height: 104; color: photo.mine ? root.c.ink : root.light ? root.c.hot : "#000000" }
                        Image { width: photo.width; height: 104; source: photo.one?.url ?? ""; sourceSize.width: 400; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        Rectangle { visible: photo.mine; width: parent.width; height: 104; color: "transparent"; border { width: 5; color: root.c.ink } }
                        Dim { y: 112; width: parent.width; height: 28; text: photo.one?.when ?? ""; color: photo.mine ? root.c.ink : root.c.dim; font.pixelSize: 20 }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                    }
                }
                Row {
                    y: 492
                    anchors.right: parent.right
                    spacing: 12
                    Cap { size: 20; text: "?"; onClicked: board.help = true }
                    Dim { height: 28; text: "all keys"; font.pixelSize: 20 }
                    Cap { size: 20; text: "esc"; onClicked: root.leave() }
                    Dim { height: 28; text: "close"; font.pixelSize: 20 }
                }
                // more than one can play: a click takes the next
                Cap { visible: Mpris.players.values.length > 1; y: 492; size: 20; text: Notifs.clean(song.player?.identity ?? "", 16).toLowerCase() + " ▸"; onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(song.player) + 1) % all.length].dbusName } }
            }
        }

        // ---- over it all, on tape: the question, or the keys
        Rectangle { visible: board.help || !!board.question; z: 2; anchors.fill: parent; color: Qt.alpha(root.light ? root.c.void : "#000000", 0.66); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Rectangle { visible: slip.visible; z: 2; x: slip.x + 14; y: slip.y + 14; width: slip.width; height: slip.height; color: root.c.hot }
        Slab {
            id: slip
            readonly property var q: board.question
            t: root.t; c: root.c
            z: 2
            visible: board.help || !!q
            anchors.centerIn: parent
            width: q ? 840 : 1040; height: q ? 262 : 580
            MouseArea { anchors.fill: parent; onClicked: if (!slip.q) board.help = false }
            Rip { t: root.t; dark: root.light; y: -3; width: parent.width; from: 500; row: 3 }
            Word { x: 48; y: 30; width: parent.width - 96; height: 64; text: slip.q ? slip.q.title : "every key"; font.pixelSize: 52 }
            Faint { visible: !!slip.q; x: 48; y: 100; width: parent.width - 96; text: slip.q?.line ?? ""; font.pixelSize: 26 }
            Row {
                x: 48; y: 170
                spacing: 16
                Repeater {
                    model: slip.q ? [slip.q.no, slip.q.yes] : []
                    TapeCap {
                        id: answer
                        required property string modelData
                        required property int index
                        size: 32; pad: 14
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
                    x: 48 + 480 * (index >> 3); y: 124 + 53 * (index & 7)
                    spacing: 16
                    Key { t: root.t; ink: root.c.onTape; size: 26; text: tip.modelData[0] }
                    Word { height: 34; text: tip.modelData[1]; font.pixelSize: 26 }
                }
            }
        }
    }
}
