import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.services
import "hair.js" as Red
import "words.js" as Words

// The dashboard: one eye that sees the whole day. Its iris is the 24 hours, midnight at the top, and from the hour of every task
// of today a red hair grows to its words. The fringe above is the load of the last two minutes, a longer lock is more work.
// Rain falls as hair, and a switch that is on has its eye open.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var k: Object.assign({}, t, { c: light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property color ink: t.dark.bg             // in the eye: always ink on paper
    readonly property color paper: t.dark.fg
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2560)
    readonly property real wide: screen.width / unit
    readonly property real rise: (screen.height / unit - 1440) / 2      // the room above and below on a screen that is less wide
    readonly property var desk: board          // inside a component `board: board` would mean itself
    property real openedAt: Date.now()
    property bool full: false              // the hair comes a frame after the rest, so that it opens at once
    property bool woken: Look.motion !== "full"
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    Timer { running: !root.woken; interval: 110; onTriggered: root.woken = true }
    Component.onCompleted: past = Stats.past
    // The fringe grows every ten seconds: 720 strands are the dearest thing here to draw.
    property var past
    property int looks: 0
    Connections { target: Stats; function onPastChanged() { if (++root.looks % 5 === 0) root.past = Stats.past } }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 36 * screen.height / 1440                 // the bar stays in view
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    readonly property var sky: Weather.now
    readonly property string sun: {
        if (!sky) return Weather.place ? "The weather is not here yet. It tries again every minute." : "With a town it says here when the sun goes down.";
        const now = board.now, [rise, set, next] = [sky.daily.sunrise[0], sky.daily.sunset[0], sky.daily.sunrise[1]].map(s => new Date(s));
        const day = now >= rise && now < set, to = day ? set : now < rise ? rise : next;
        return (day ? "The sun goes down at " : "The sun comes up at ") + Settings.time(to) + ". " + Words.left(to - now, day ? "day" : "night");
    }
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)

    // ---- pieces
    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }
    component B: Brush { k: root.k; elide: Text.ElideRight; maximumLineCount: 1 }
    // A key, and what it opens. Lit while its part has the keys.
    component Cap: Rectangle {
        id: cap
        property string part
        property string key: part
        property color ink: root.c.fg
        property color ground: root.c.bg
        property var act: () => part === "t" ? board.write() : part === "n" ? board.note() : board.goTo(part)
        readonly property bool lit: !!part && board.part === part
        width: Math.max(24, letter.implicitWidth + 12); height: 24
        color: lit ? root.c.deep : over.containsMouse ? ink : "transparent"
        border { width: lit ? 0 : 2; color: ink }
        M { id: letter; anchors.centerIn: parent; text: cap.key; color: cap.lit ? "#ffffff" : over.containsMouse ? cap.ground : cap.ink; font { pixelSize: 14; bold: true } }
        MouseArea { id: over; anchors { fill: parent; margins: -7 } hoverEnabled: true; onClicked: cap.act() }
    }
    component Head: Item {
        property alias part: cap.part
        property alias key: cap.key
        property alias act: cap.act
        property alias title: title.text
        property alias note: note.text
        property alias room: note.anchors.rightMargin      // for what stands at the right of it
        property alias loud: note.color
        width: parent?.width ?? 0
        height: 28
        Cap { id: cap }
        Dim { id: title; x: cap.width + 12; y: 1; font.pixelSize: 16 }
        Dim { id: note; y: 1; anchors.right: parent.right; width: Math.min(implicitWidth, parent.width - title.x - title.width - 20 - anchors.rightMargin) }
    }
    component Entry: BoardField {
        id: entry
        board: root.desk
        height: 34
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.fg; selectionColor: root.c.fg; selectedTextColor: root.c.bg
        font { family: root.k.fonts.mono; pixelSize: 16; bold: true }
        cursorDelegate: Rectangle { visible: entry.activeFocus; width: 3; color: root.c.deep }
    }
    component Tick: Rectangle {
        id: tick
        required property var task
        property color ink: root.c.fg
        width: 16; height: 16
        color: task?.done ? root.c.muted : near.containsMouse ? ink : "transparent"
        border { width: task?.done ? 0 : 2; color: ink }
        MouseArea { id: near; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: tick.task.done ? Todo.untick(tick.task) : Todo.tick(tick.task) }
    }
    component Cross: M {           // takes a line away
        id: cross
        signal pressed
        text: "×"; font { pixelSize: 22; bold: true }
        opacity: at.containsMouse ? 1 : 0.6
        MouseArea { id: at; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Layer: Image { property string from; x: -470; y: -330; source: root.k.dir + "art/" + from }
    component Disc: Rectangle { property real r; x: -r; y: -r; width: 2 * r; height: width; radius: r; antialiasing: true; color: root.ink }
    component Edge: Image { source: root.k.dir + (root.light ? "art/face-day.png" : "art/face.png") }

    FocusScope {
        id: page
        x: (root.wide - 2560) / 2 * root.unit
        y: root.rise * root.unit - root.margins.top
        width: 2560; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        MouseArea { x: -2000; y: -root.rise; width: 6560; height: 1440 + 2 * root.rise; onClicked: board.stop() }      // a click elsewhere ends the typing

        Edge { sourceClipRect: Qt.rect(0, 0, 240, 1440) }
        Edge { x: 2320; sourceClipRect: Qt.rect(240, 0, 240, 1440) }

        // ---------- the fringe: the newest lock is at the right of each part
        Repeater {
            model: ["cpu", "gpu", "memory"]
            Item {
                id: lock
                required property string modelData
                required property int index
                readonly property real load: [Stats.cpu, Stats.gpu, Stats.memory][index]
                readonly property real heat: [Stats.cpuHeat, Stats.gpuHeat, NaN][index]
                x: 120 + 790 * index; y: 40
                width: 740
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillColor: root.c.fg
                        fillRule: ShapePath.WindingFill
                        PathMultiline { paths: root.full ? Red.fringe(lock.width, root.past[lock.modelData], lock.index) : [] }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 168
                    spacing: 12
                    Dim { id: called; anchors.baseline: number.baseline; text: lock.modelData; font.pixelSize: 18 }
                    B { id: number; text: isNaN(lock.load) ? "no sensor" : lock.index === 2 ? lock.load.toFixed(1) : Math.round(lock.load) + "%"; color: lock.index < 2 && lock.load > 80 ? (root.light ? root.c.deep : "#ff5a5f") : root.c.fg; font.pixelSize: 44 }
                    Dim { anchors.baseline: number.baseline; visible: text && !isNaN(lock.load); text: lock.index === 2 ? `of ${Math.floor(Stats.memoryAll)} gb` : isNaN(lock.heat) ? "" : Math.round(lock.heat) + "°"; font.pixelSize: 18 }
                }
            }
        }

        // ==================== left: to do, focus, note, screenshots
        Item {
            id: todo
            x: 216; y: 316
            width: 540
            Head { part: "t"; title: "to do"; note: Todo.tasks.length ? Todo.tasks.length + " left" : "all done" }
            // The line for a new one, and what its words become.
            Item {
                y: 34
                width: parent.width; height: 36
                readonly property bool on: board.typing === "new"
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: parent.on ? root.c.deep : root.c.line }
                M { anchors.verticalCenter: parent.verticalCenter; text: "+"; font { pixelSize: 20; bold: true } }
                Dim { visible: !parent.on; x: 28; anchors.verticalCenter: parent.verticalCenter; text: "a new one, like: tomorrow 9:30 dentist" }
                MouseArea { anchors.fill: parent; enabled: !parent.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                M { id: read; visible: parent.on; anchors { right: parent.right; verticalCenter: parent.verticalCenter } color: root.c.accText; text: board.meaning; font { pixelSize: 14; bold: true } }
                Entry { x: 28; width: parent.width - 28 - (read.text ? read.width + 12 : 0); what: "new" }
            }
            ListView {
                id: list
                y: 76
                width: parent.width; height: 304
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: board.tasks.length          // a number: the list stays where it is when one changes
                readonly property int at: board.part === "t" ? board.at : -1
                onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                delegate: Item {
                    id: row
                    required property int index
                    readonly property var task: board.tasks[index] ?? null
                    readonly property bool mine: !!task && board.task === task && board.typing !== "new"
                    readonly property bool edits: board.typing === "edit" && board.edited === task
                    readonly property bool soon: !!task?.when && !task.done && (board.iso(task.when) === board.iso(board.now) || Todo.late(task))
                    readonly property color tint: mine && !edits ? root.c.bg : task?.done ? root.c.muted : root.c.fg
                    width: list.width; height: 38
                    Rectangle { anchors.fill: parent; color: row.mine && !row.edits ? root.c.fg : over.hovered ? root.c.ghost : "transparent"; border { width: row.edits ? 2 : 0; color: root.c.deep } }
                    HoverHandler { id: over }
                    Tick { x: 10; y: 11; task: row.task; ink: row.tint }
                    M { visible: !row.edits; x: 40; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, due.x - 56); text: row.task?.what ?? ""; color: row.tint; font { pixelSize: 16; strikeout: row.task?.done ?? false } }
                    MouseArea { x: 34; width: parent.width - 80; height: parent.height; enabled: !row.edits; cursorShape: Qt.IBeamCursor; onClicked: board.edit(row.task) }
                    M { id: due; visible: !row.edits; x: parent.width - width - (over.hovered ? 36 : 10); anchors.verticalCenter: parent.verticalCenter; text: row.task?.done ? "done" : (Todo.late(row.task) ? "late " : "") + board.when(row.task); color: row.mine ? root.c.bg : row.soon ? root.c.accText : row.task?.done ? root.c.muted : root.c.fg; font { pixelSize: 15; bold: row.soon } }
                    Cross { visible: over.hovered && !row.edits; x: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; color: row.tint; onPressed: Todo.remove(row.task) }
                    Loader { active: row.edits; x: 40; y: 2; sourceComponent: Entry { width: 480; what: "edit" } }
                }
            }
            Dim { readonly property int below: board.tasks.length - Math.round((list.contentY + list.height) / 38); visible: below > 0; anchors.right: parent.right; y: 382; font.pixelSize: 13; text: below + " more below" }
        }

        Item {
            x: 216; y: 728
            width: 540; height: 130
            Head { part: "f"; title: Pomodoro.task ? "focus" : Pomodoro.begun ? Pomodoro.name : "focus"; note: !Pomodoro.begun && root.main ? "for what comes next" : Pomodoro.task ? "" : Pomodoro.about }
            B { y: 32; text: Pomodoro.time; font.pixelSize: 64; color: Pomodoro.running ? root.c.accText : root.c.fg }
            B { x: 216; y: 38; width: 324; text: root.main?.what ?? "nothing to do"; font.pixelSize: 23 }
            Row {
                x: 216; y: 76
                spacing: 10
                Btn { k: root.k; on: true; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                Btn { visible: Pomodoro.begun; k: root.k; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
            }
        }

        // The note lies there as paper by night and as ink by day.
        Item {
            x: 216; y: 882
            width: 540; height: 200
            Rectangle { anchors.fill: parent; color: root.c.slab; border { width: board.typing === "note" ? 4 : 0; color: root.c.deep } }
            Cap { x: 16; y: 14; part: "n"; ink: root.c.onSlab; ground: root.c.slab }
            M { x: 52; y: 15; text: "note"; color: root.c.onSlab; font { pixelSize: 16; bold: true } }
            M { anchors { right: parent.right; rightMargin: 16 } y: 16; color: root.c.onSlab; opacity: 0.75; font.pixelSize: 14; text: Memo.trouble || (board.typing === "note" ? "kept while you write" : Memo.text ? "" : "nothing written yet") }
            Flickable {
                id: leaf
                x: 18; y: 50; width: 504; height: 138
                clip: true
                contentHeight: Math.max(height, note.implicitHeight)
                boundsBehavior: Flickable.StopAtBounds
                BoardText {
                    id: note
                    board: root.desk
                    width: leaf.width; height: leaf.contentHeight
                    color: root.c.onSlab; selectionColor: root.c.onSlab; selectedTextColor: root.c.slab
                    font { family: root.k.fonts.mono; pixelSize: 16 }
                    onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                    cursorDelegate: Rectangle { visible: note.writes; width: 3; color: root.c.deep }
                }
            }
        }

        Item {
            x: 216; y: 1106
            width: 540
            Head { part: "s"; title: "screenshots"; loud: Shots.said ? root.c.accText : root.c.muted; note: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "the newest " + board.shots[0].when : "none yet") }
            Repeater {
                model: Math.min(3, board.shots.length)
                Item {
                    id: photo
                    required property int index
                    readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                    readonly property var one: board.shots[first + index] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: index * 185; y: 38; width: 170; height: 100
                    Rectangle { anchors.fill: parent; color: root.c.card }
                    Image { anchors.fill: parent; source: photo.one?.url ?? ""; sourceSize.width: 400; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    Rectangle { anchors { fill: parent; margins: photo.mine ? -4 : 0 } color: "transparent"; border { width: photo.mine ? 4 : 2; color: photo.mine ? root.c.deep : root.c.fg } }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                }
            }
        }

        // ==================== the middle: the eye, the day, the rain, the song
        Item {
            id: eye
            x: 1280; y: 618
            readonly property var asks: board.question
            readonly property string lid: root.woken ? "open" : "half"
            Layer { from: "face-ball.png" }
            Item {
                y: -50
                Disc { r: 166 }
                Disc { r: 150; color: root.paper }
                // One line for each quarter of an hour, from midnight at the top. What is over is heavy, the day is long.
                Repeater {
                    model: root.full ? 96 : 0
                    Rectangle {
                        id: fibre
                        required property int index
                        readonly property bool over: index < board.now.getHours() * 4 + board.now.getMinutes() / 15
                        readonly property bool day: !!root.sky && index / 4 >= hours(root.sky.daily.sunrise[0]) && index / 4 < hours(root.sky.daily.sunset[0])
                        function hours(text) { const at = new Date(text); return at.getHours() + at.getMinutes() / 60 }
                        x: -width / 2; y: -96 - height
                        width: over ? 5 : 1.5; height: day ? 46 : 28
                        antialiasing: true
                        color: root.ink
                        transform: Rotation { origin { x: fibre.width / 2; y: 96 + fibre.height } angle: 3.75 * fibre.index + 1.9 }
                    }
                }
                Disc { r: 92; color: eye.asks ? root.c.deep : root.ink }
                Disc { r: 13; x: -72; y: -76; color: root.paper }
                Mono { k: root.k; anchors.centerIn: parent; text: Settings.time(board.now); color: root.paper; font { pixelSize: Settings.twelve ? 32 : 46; bold: true; letterSpacing: -1 } }
            }
            Layer { visible: eye.lid === "open"; from: "face-lid-open.png" }
            Layer { visible: eye.lid === "half"; from: "face-lid-half.png" }
        }
        // The hairs from the hours to the tasks of the next 24 hours that are in view.
        Repeater {
            model: root.full ? board.tasks.length : 0
            Hair {
                id: hair
                required property int index
                readonly property var task: board.tasks[index] ?? null
                readonly property real level: todo.y + list.y + 38 * index + 19 - list.contentY
                readonly property real far: task?.when ? (task.when - board.now) / 3600000 : NaN
                visible: !!task?.time && !task.done && far >= -1 && far < 24 && level > todo.y + list.y && level < todo.y + list.y + list.height
                thick: board.task === task ? 5 : 2.5
                path: {
                    if (!visible) return [];
                    const a = (task.when.getHours() + task.when.getMinutes() / 60) * Math.PI / 12;
                    return Red.thread(eye.x + 146 * Math.sin(a), eye.y - 50 - 146 * Math.cos(a), todo.x + todo.width + 8, level, index);
                }
            }
        }

        Item {
            id: say
            x: 800; y: 880
            width: 960
            visible: !board.question
            B { anchors.horizontalCenter: parent.horizontalCenter; text: Settings.date(board.now, "dddd d MMMM"); font.pixelSize: 42 }
            Row {
                y: 58
                height: 26
                anchors.horizontalCenter: parent.horizontalCenter
                z: 1
                Dim { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; text: "week " + board.week + " · " }
                Town {
                    id: town
                    anchors.verticalCenter: parent.verticalCenter
                    t: root.t
                    size: 17
                    width: open ? 440 : named.advanceWidth + 4
                    TextMetrics { id: named; font { family: root.t.fonts.mono; pixelSize: 17 } text: Weather.town || "set a town" }
                }
                Dim { anchors.verticalCenter: parent.verticalCenter; visible: !!root.sky && !town.open; font.pixelSize: 17; text: root.sky ? ` · ${Weather.name(root.sky.current.weather_code)} ${Math.round(root.sky.current.temperature_2m)}°${Weather.feels ? ", feels " + Weather.feels : ""} · wind ${Math.round(root.sky.current.wind_speed_10m)} km/h` : "" }
            }
            B { y: 88; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.sun; font.pixelSize: 21 }
            // Rain is hair that hangs from the hour it falls in.
            Item {
                y: 124
                width: parent.width; height: 90
                visible: Weather.rain.length > 0
                Repeater {
                    model: Weather.rain.length
                    Item {
                        id: hour
                        required property int index
                        readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                        readonly property bool wet: one.rain >= 0.1
                        x: 40 + index * 52; width: 52; height: 90
                        Rectangle { width: 46; height: 2; color: hour.wet ? root.c.fg : root.c.line }
                        Repeater {
                            model: hour.wet ? 9 : 0
                            Rectangle { required property int index; x: 2 + index * 5; width: 2; height: Math.min(54, 14 + hour.one.rain * 16) * (0.62 + 0.38 * Math.abs(Math.sin(index * 2.4 + hour.index))); color: root.c.fg }
                        }
                        Dim { x: 23 - width / 2; y: 60; text: hour.one.at; font.pixelSize: 15; color: hour.wet ? root.c.fg : root.c.muted }
                    }
                }
                Repeater {
                    model: Math.min(3, Weather.days.length)
                    Item {
                        id: then
                        required property int index
                        readonly property var one: Weather.days[index] ?? Weather.days[0]
                        x: 690 + index * 88; width: 80
                        Dim { anchors.horizontalCenter: parent.horizontalCenter; text: then.one.at; font.pixelSize: 15 }
                        Row {
                            y: 24
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 6
                            B { anchors.verticalCenter: parent.verticalCenter; text: Words.sky(then.one.code); font.pixelSize: 22 }
                            M { anchors.verticalCenter: parent.verticalCenter; text: then.one.warm; font { pixelSize: 17; bold: true } }
                        }
                    }
                }
                Dim { x: 690; y: 60; width: 270; text: Weather.rainWords || "no rain in sight"; font.pixelSize: 15 }
            }
        }

        // ---------- the song
        Item {
            id: song
            readonly property var player: Media.player
            readonly property bool measured: !!player?.lengthSupported && player.length > 0
            readonly property var times: Media.time.split(" / ")
            x: 800; y: 1100
            width: 960
            visible: !board.question
            Head { key: "space"; act: () => Media.toggle(); title: song.player ? "playing" : "nothing is playing"; note: Mpris.players.values.length > 1 ? Notifs.clean(song.player?.identity ?? "", 16).toLowerCase() + " ›" : ""
                MouseArea { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 170; enabled: Mpris.players.values.length > 1; onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(song.player) + 1) % all.length].dbusName } }
            }
            ClippingRectangle {
                visible: art.status === Image.Ready
                y: 40; width: 104; height: 104; radius: 52
                color: root.ink
                Image { id: art; anchors.fill: parent; source: Media.cover; sourceSize: Qt.size(208, 208); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            Item {
                visible: !!song.player
                x: art.status === Image.Ready ? 128 : 0; y: 34
                width: parent.width - x
                B { width: parent.width - 250; text: Notifs.clean(Media.title, 90); font.pixelSize: 32 }
                Row {
                    anchors.right: parent.right
                    y: 4
                    spacing: 8
                    Btn { k: root.k; text: "before"; enabled: Media.canPrevious; onClicked: Media.previous() }
                    Btn { k: root.k; on: true; text: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                    Btn { k: root.k; text: "after"; enabled: Media.canNext; onClicked: Media.next() }
                }
                Item {
                    y: 48
                    width: parent.width; height: 26
                    M { anchors.verticalCenter: parent.verticalCenter; text: song.times[0] || "--:--"; font.bold: true }
                    Dim { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: song.times[1] || "--:--" }
                    Item {
                        id: line
                        x: 66; width: parent.width - 132; height: parent.height
                        Rectangle { y: 13; width: parent.width; height: 1; color: root.c.fg }
                        Rectangle { y: 9; height: 9; color: root.c.fg; width: parent.width * (song.measured ? Math.min(1, song.player.position / song.player.length) : 0) }
                        MouseArea {
                            anchors.fill: parent
                            enabled: song.measured && song.player.canSeek
                            preventStealing: true
                            function go(x) { song.player.position = song.player.length * Math.max(0, Math.min(1, x / width)) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                        }
                    }
                }
                Dim { visible: !Lyrics.here; y: 82; width: parent.width; text: Media.artist.toLowerCase(); font.pixelSize: 16 }
                B { visible: Lyrics.here; y: 80; width: parent.width; text: Lyrics.line; font.pixelSize: 23 }
            }
        }

        // ---------- the question: she looks at you, and waits
        Rectangle {
            readonly property var q: board.question
            visible: !!q
            x: 880; y: 890; width: 800; height: 246
            color: root.c.slab
            Rectangle { width: parent.width; height: 5; color: root.c.deep }
            B { y: 40; width: parent.width - 60; x: 30; horizontalAlignment: Text.AlignHCenter; color: root.c.onSlab; text: parent.q?.title ?? ""; font.pixelSize: 44 }
            M { y: 106; width: parent.width - 60; x: 30; horizontalAlignment: Text.AlignHCenter; color: root.c.onSlab; text: parent.q?.line ?? ""; font.pixelSize: 17 }
            Row {
                y: 146
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 16
                Repeater {
                    model: parent.parent.q ? [parent.parent.q.no, parent.parent.q.yes] : []
                    Rectangle {
                        id: answer
                        required property string modelData
                        required property int index
                        readonly property bool on: board.sure === (index === 1)
                        width: said.implicitWidth + 44; height: 46
                        color: on ? index ? root.c.deep : root.c.onSlab : "transparent"
                        border { width: 2; color: on && index ? root.c.deep : root.c.onSlab }
                        M { id: said; anchors.centerIn: parent; text: answer.modelData; color: !answer.on ? root.c.onSlab : answer.index ? "#ffffff" : root.c.slab; font { pixelSize: 18; bold: true } }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: board.sure = answer.index === 1; onClicked: board.answer(answer.index === 1) }
                    }
                }
            }
            M { y: 208; anchors.horizontalCenter: parent.horizontalCenter; color: root.c.onSlab; opacity: 0.75; text: "← → choose, enter does it, esc is no"; font.pixelSize: 14 }
        }

        // ==================== right: days, loudness, programs, machine, updates
        Item {
            id: days
            x: 1804; y: 316
            width: 540
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
            Head { part: "d"; title: Settings.date(board.day, "MMMM yyyy").toLowerCase() }
            Row {
                anchors.right: parent.right
                spacing: 4
                Repeater {
                    model: ["‹", "›"]
                    Rectangle {
                        id: way
                        required property string modelData
                        required property int index
                        width: 30; height: 28
                        color: turns.containsMouse ? root.c.fg : "transparent"
                        M { anchors { centerIn: parent; verticalCenterOffset: -2 } text: way.modelData; color: turns.containsMouse ? root.c.bg : root.c.fg; font { pixelSize: 24; bold: true } }
                        MouseArea { id: turns; anchors.fill: parent; hoverEnabled: true; onClicked: days.turn(way.index ? 1 : -1) }
                    }
                }
            }
            Repeater { model: Settings.weekdays; Dim { required property string modelData; required property int index; x: index * 77; y: 38; width: 77; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 15 } }
            Repeater {
                model: 42
                Rectangle {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    readonly property bool dark: one.marked || one.today
                    x: index % 7 * 77; y: 64 + Math.floor(index / 7) * 40; width: 77; height: 38
                    color: one.marked ? root.c.deep : one.today ? root.c.fg : near.containsMouse ? root.c.ghost : "transparent"
                    border { width: one.picked ? 3 : 0; color: one.today || one.marked ? root.c.acc : root.c.fg }
                    M { anchors { centerIn: parent; verticalCenterOffset: -1 } text: cell.one.date.getDate(); color: cell.one.marked ? "#ffffff" : cell.one.today ? root.c.bg : cell.one.inside ? root.c.fg : root.c.muted; font { pixelSize: 17; bold: cell.dark || cell.one.tasks > 0 } }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
                        spacing: 3
                        Repeater { model: Math.min(4, cell.one.tasks); Rectangle { width: 9; height: 3; color: cell.one.marked ? "#ffffff" : root.c.deep } }
                    }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                }
            }
            Item {
                y: 312
                width: parent.width; height: 36
                readonly property bool on: board.typing === "day"
                readonly property var there: board.on(board.day).filter(task => !task.done)
                Rectangle { visible: parent.on; anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.c.deep }
                M { id: dated; visible: parent.on; anchors.verticalCenter: parent.verticalCenter; color: root.c.accText; font { pixelSize: 14; bold: true } text: board.meaning }
                Entry { x: dated.width + 12; width: parent.width - x; what: "day" }
                M { visible: !parent.on; anchors.verticalCenter: parent.verticalCenter; width: parent.width; color: board.part === "d" ? root.c.fg : root.c.muted; font.pixelSize: 15
                    text: board.part !== "d" ? "a click opens a day, a second one writes on it" : Settings.date(board.day, "ddd d MMM").toLowerCase() + ": " + (parent.there.map(task => task.what).join(", ") || "free, enter writes on it") }
            }
        }

        Item {
            x: 1804; y: 686
            width: 540
            Head { part: "v"; title: "loudness"; note: Audio.name(Audio.speaker).toLowerCase() + (Audio.speakers.length > 1 ? " ›" : ""); MouseArea { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 260; onClicked: board.output() } }
            Repeater {
                model: Math.min(4, board.voices.length)
                Rectangle {
                    id: voice
                    required property int index
                    readonly property int first: board.part === "v" ? 4 * Math.floor(board.at / 4) : 0
                    readonly property int nth: first + index
                    readonly property var one: board.voices[nth] ?? null
                    readonly property bool mine: board.part === "v" && board.at === nth
                    visible: !!one
                    y: 34 + index * 36; width: 540; height: 34
                    color: mine ? root.c.ghost : "transparent"
                    Rectangle { visible: voice.mine; width: 4; height: parent.height; color: root.c.deep }
                    M { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 124; text: voice.one?.name ?? ""; font.bold: voice.nth === 0 }
                    Item {
                        x: 144; width: 310; height: parent.height
                        Rectangle { y: 17; width: parent.width; height: 1; color: root.c.fg }
                        Rectangle { y: 12; width: parent.width * Math.min(1, voice.one?.volume ?? 0); height: 11; color: voice.one?.muted ? root.c.line : root.c.fg }
                        MouseArea {
                            anchors.fill: parent
                            preventStealing: true
                            function go(x) { board.goTo("v"); board.at = voice.nth; board.loud(voice.one, x / width) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                            onWheel: event => board.loud(voice.one, voice.one.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                    }
                    M { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: voice.one?.muted ? "muted" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; color: voice.one?.muted ? root.c.muted : root.c.fg; font.bold: true; MouseArea { anchors { fill: parent; margins: -8 } onClicked: board.mute(voice.one) } }
                }
            }
        }

        Item {
            x: 1804; y: 886
            width: 540
            Head { part: "p"; title: "busiest programs"; note: board.programs.length ? "x asks first" : "counting" }
            Repeater {
                model: board.programs.length
                Rectangle {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    readonly property bool mine: board.part === "p" && board.at === index
                    readonly property color tint: mine ? root.c.bg : root.c.fg
                    visible: !!one
                    y: 34 + index * 40; width: 540; height: 38
                    color: mine ? root.c.fg : on.containsMouse ? root.c.ghost : "transparent"
                    MouseArea { id: on; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    Emblem { x: 8; y: 5; width: 28; height: 28; k: root.k; paper: work.mine !== root.light; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                    M { x: 48; anchors.verticalCenter: parent.verticalCenter; width: 150; text: work.one?.name ?? ""; color: work.tint; font { pixelSize: 16; bold: true } }
                    // One strand for each two per cent.
                    Row {
                        x: 206; anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Repeater { model: 25; Rectangle { required property int index; width: 3; height: 16; color: index * 4 < (work.one?.cpu ?? 0) ? (work.one.cpu > 80 ? root.c.deep : work.tint) : Qt.alpha(work.tint, 0.22) } }
                    }
                    M { x: 340; width: 56; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Math.round(work.one?.cpu ?? 0) + "%"; color: work.tint; font { pixelSize: 16; bold: true } }
                    M { x: 404; width: 84; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: (work.one?.memory ?? 0).toFixed(1) + " gb"; color: work.mine ? root.c.bg : root.c.muted }
                    Cross { x: 510; anchors.verticalCenter: parent.verticalCenter; color: work.tint; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                }
            }
        }

        Item {
            x: 1804; y: 1134
            width: 540
            // The disks: a click opens one. And the net.
            Repeater {
                model: Math.min(2, Stats.disks.length)
                Item {
                    id: disk
                    required property int index
                    readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                    y: index * 30; width: 540; height: 28
                    Dim { anchors.verticalCenter: parent.verticalCenter; width: 124; text: disk.one.path === "/" ? "disk" : disk.one.name; font.underline: opens.containsMouse }
                    Item { x: 144; width: 200; height: parent.height; Rectangle { y: 14; width: parent.width; height: 1; color: root.c.fg } Rectangle { y: 10; width: parent.width * disk.one.used / disk.one.all; height: 9; color: disk.one.used / disk.one.all > 0.9 ? root.c.deep : root.c.fg } }
                    M { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                    MouseArea { id: opens; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                }
            }
            Item {
                y: 30 * Math.min(2, Stats.disks.length)
                width: 540; height: 28
                Dim { anchors.verticalCenter: parent.verticalCenter; text: "network" }
                M { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: Net.online ? `↓ ${Net.rate} mb/s${Net.up ? "  ↑ " + Net.up : ""}` : "no connection" }
            }
            Item {
                y: 30 * Math.min(2, Stats.disks.length) + 36
                width: 540; height: 36
                Cap { y: 6; part: "u" }
                M { x: 36; y: 7; width: 300; text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : ""); font.pixelSize: 16
                    MouseArea { anchors { fill: parent; margins: -6 } enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") } }
                Btn { visible: Updates.list.length > 0; anchors.right: parent.right; k: root.k; on: board.part === "u"; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
            }
        }

        // ==================== the eight switches: an open eye is on
        Repeater {
            model: 8
            Item {
                id: sw
                required property int index
                readonly property var one: board.switches[index]
                x: 90 + index * 272; y: 1296; width: 264; height: 112
                opacity: one.here ? 1 : 0.45
                Rectangle { visible: hit.containsMouse; anchors.fill: parent; color: root.c.ghost }
                Item {
                    x: 62; y: 56
                    Rectangle { visible: root.light; anchors.centerIn: parent; width: 108; height: 84; color: root.ink }
                    Eye { k: root.k; w: 76; lid: sw.one.on ? "open" : "shut" }
                }
                Cap { x: 122; y: 18; key: String(sw.index + 1); act: () => sw.one.press() }
                M { x: 154; y: 19; width: 108; text: sw.one.label; font { pixelSize: 15; bold: true } }
                Dim { x: 122; y: 52; width: 140; text: sw.one.detail; color: sw.one.on ? root.c.accText : root.c.muted; font.pixelSize: 14 }
                MouseArea { id: hit; z: -1; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
            }
        }
        Column {
            x: 2286; y: 1312
            spacing: 12
            Repeater {
                model: [["esc", "close"], ["?", "all keys"]]
                Row {
                    id: way2
                    required property var modelData
                    spacing: 10
                    Cap { key: way2.modelData[0]; act: () => way2.modelData[0] === "?" ? board.help = true : root.leave() }
                    Dim { y: 1; text: way2.modelData[1] }
                }
            }
        }

        // ---------- the keys
        Rectangle { visible: board.help; x: -2000; y: -root.rise; width: 6560; height: 1440 + 2 * root.rise; color: Qt.alpha(root.ink, 0.72); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.help = false } }
        Rectangle {
            visible: board.help
            x: 780; y: 420; width: 1000; height: 560
            color: root.c.slab
            Rectangle { width: parent.width; height: 5; color: root.c.deep }
            B { x: 50; y: 36; text: "Every key"; color: root.c.onSlab; font.pixelSize: 44 }
            M { anchors { right: parent.right; rightMargin: 50 } y: 60; text: "any key closes this"; color: root.c.onSlab; opacity: 0.75 }
            Repeater {
                model: board.keys
                Item {
                    id: hint
                    required property var modelData
                    required property int index
                    x: 50 + 470 * (index >> 3); y: 126 + 50 * (index & 7)
                    Cap { key: hint.modelData[0]; ink: root.c.onSlab; ground: root.c.slab; act: () => {} }
                    M { x: 124; y: 1; text: hint.modelData[1]; color: root.c.onSlab; font.pixelSize: 17 }
                }
            }
        }
    }
}
