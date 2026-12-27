import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "gfx.js" as Gfx
import "skin.js" as Skin

// The dashboard: one page of action, and every part a panel on it. In the large one she says what comes next; when the focus runs
// it is all speed lines and the time is the sound effect. The day is printed in spot colour, a switch that is on goes off with a bang.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // the bar has the same
    readonly property var desk: board          // inside a component `board: board` would mean itself
    readonly property var player: Media.player
    readonly property var sky: Weather.now?.current ?? null
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: if (Look.motion !== "none") come.start()

    screen: bar.screen
    color: s.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 52 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    // ---- pieces
    component M: Mono { s: root.s; font.pixelSize: 16 }
    component Dim: Mono { s: root.s; font.pixelSize: 16; color: root.s.muted }
    component Say: Serif { s: root.s; font.pixelSize: 22; maximumLineCount: 1 }
    // A panel. Its edge has the colour while its part has the keys. Half a pixel aside: five units then end on whole pixels.
    component Cut: Poly { property string part; x: 0.5; y: 0.5; fill: root.s.card; stroke: part && board.part === part ? root.s.accText : root.s.fg; thick: part && board.part === part ? 9 : 5 }
    // The label in the corner of a panel: the key that brings you there, and the name.
    component Head: Rectangle {
        id: head
        property string part
        property string key: part
        property string text
        property string note
        property var act: () => part === "t" ? board.write() : part === "n" ? board.note() : board.goTo(part)
        readonly property bool lit: !!part && board.part === part
        width: said.x + said.implicitWidth + 14; height: 30
        color: lit || over.containsMouse ? root.s.acc : root.s.fg
        Rectangle {
            x: 4; y: 4
            width: Math.max(22, letter.implicitWidth + 12); height: 22
            color: head.lit || over.containsMouse ? root.s.black : root.s.acc
            M { id: letter; anchors.centerIn: parent; color: head.lit || over.containsMouse ? root.s.acc : root.s.black; font { pixelSize: 15; bold: true } text: head.key }
        }
        M { id: said; x: Math.max(22, letter.implicitWidth + 12) + 14; anchors.verticalCenter: parent.verticalCenter; color: head.lit || over.containsMouse ? root.s.black : root.s.bg; font.bold: true; text: head.text + (head.note ? " · " + head.note : "") }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: head.act() }
    }
    component Entry: BoardField {
        id: entry
        board: root.desk
        height: 36
        verticalAlignment: TextInput.AlignVCenter
        color: root.s.fg; selectionColor: root.s.fg; selectedTextColor: root.s.bg
        font { family: root.s.hand; pixelSize: 22 }
        cursorDelegate: Rectangle { visible: entry.activeFocus; width: 4; color: root.s.accText }
    }
    component Cross: M {           // takes a line away
        id: cross
        signal pressed
        text: "×"; font { pixelSize: 24; bold: true }
        opacity: at.containsMouse ? 1 : 0.55
        MouseArea { id: at; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Box: Rectangle { color: "transparent"; border { width: 4; color: root.s.fg } }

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
        MouseArea { x: -2000; y: -1000; width: 6560; height: 3440; onClicked: board.stop() }      // a click elsewhere ends the typing
        ParallelAnimation {
            id: come
            NumberAnimation { target: upper; property: "x"; from: 120; to: 0; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { target: middle; property: "x"; from: -120; to: 0; duration: 120; easing.type: Easing.OutQuad }
        }

        // ==================== the upper row: the day, what comes next, the machine
        Item {
            id: upper
            width: parent.width; height: 650

            // ---- the splash
            Item {
                id: splash
                readonly property bool runs: Pomodoro.running
                x: 488; y: 88
                width: 1232; height: 552
                clip: true
                Rectangle { anchors.fill: parent; color: splash.runs ? root.s.card : root.s.black }
                // She is the one who says it. Somebody's picture, see wallpapers/others/README.md.
                Image {
                    id: figure
                    readonly property string hung: Look.picture("manga")
                    readonly property bool room: hung.endsWith("/room.jpg")        // the desktop's, in the colours of the page already
                    readonly property var about: root.t.pictures?.[decodeURIComponent(hung.replace(/^.*\//, ""))] ?? ({})
                    visible: !splash.runs && status === Image.Ready
                    x: -40; y: room ? -90 : -60
                    width: room ? 1920 : 1500; height: width * 9 / 16
                    source: room && Look.light ? hung.replace("room.jpg", "light/room.jpg") : hung
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: width
                    layer { enabled: figure.visible && !figure.room; effect: MultiEffect { colorization: 1; colorizationColor: root.s.print } }
                }
                Lines { visible: splash.runs || figure.status !== Image.Ready; x: -134; y: -110; width: 1500; height: 772; path: Gfx.focus; box: Qt.size(1000, 400); ink: splash.runs ? root.s.fg : root.s.print; opacity: 0.9 }
            }
            Poly { fill: root.s.bg; points: [[482, 84], [578, 84], [578, 88], [488, 640], [482, 648]] }
            Poly { fill: root.s.bg; points: [[1720, 84], [1726, 84], [1726, 648], [482, 648], [488, 640], [1640, 640]] }
            Cut { part: "f"; fill: "transparent"; points: [[578, 88], [1720, 88], [1640, 640], [488, 640]] }

            Item {
                visible: !board.question
                Balloon {
                    id: next
                    visible: !splash.runs
                    x: 590; y: 136
                    width: 430; height: 262
                    s: root.s
                    tip: figure.status !== Image.Ready ? Qt.point(520, 330) : Qt.point(splash.x + figure.x + (figure.about.mid ?? root.t.mid) / 2560 * figure.width - 90 - x, Math.min(420, splash.y + figure.y + (figure.about.eye ?? 0.38) * figure.height + 50 - y))
                    Column {
                        anchors.centerIn: parent
                        width: 330
                        spacing: 8
                        M { anchors.horizontalCenter: parent.horizontalCenter; color: root.s.black; font.bold: true; text: !root.main ? "// nothing to do" : Pomodoro.task ? "// go on with" : "// next up" }
                        Say { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: root.s.black; font.pixelSize: 32; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 0.9; text: root.main?.what ?? "The page is yours." }
                        Rectangle { visible: !!due.text; anchors.horizontalCenter: parent.horizontalCenter; width: due.implicitWidth + 18; height: 36; color: root.t.dark.acc; Say { id: due; x: 9; anchors.verticalCenter: parent.verticalCenter; color: root.s.black; font.pixelSize: 25; text: root.main ? board.when(root.main) : "" } }
                    }
                }
                // The time as the sound of the panel.
                Inked { visible: !splash.runs; x: 1652 - implicitWidth; y: 470; s: root.s; size: 130; edge: 11; ink: root.s.black; fill: root.s.white; text: Pomodoro.time }
                Inked { visible: splash.runs; x: 1104 - implicitWidth / 2; y: 176; s: root.s; size: 270; edge: 16; drop: 12; ink: root.s.black; fill: root.s.acc; shade: root.s.black; text: Pomodoro.time }
                Rectangle {
                    visible: splash.runs
                    x: 1104 - width / 2; y: 476
                    width: Math.min(820, doing.implicitWidth + 56); height: 58
                    color: root.s.paper
                    border { width: 5; color: root.s.black }
                    Say { id: doing; anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 28 } color: root.s.black; font.pixelSize: 30; text: Pomodoro.task?.what ?? Pomodoro.name }
                }
                Row {
                    x: splash.runs ? 1104 - width / 2 : 524; y: splash.runs ? 556 : 572
                    spacing: 12
                    Repeater {
                        model: [[Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start", true], [Pomodoro.task ? "finish" : "reset", Pomodoro.begun]]
                        Rectangle {
                            id: act
                            required property var modelData
                            required property int index
                            visible: modelData[1]
                            width: key.width; height: key.height
                            color: root.s.bg
                            Key { id: key; s: root.s; button: true; on: !act.index; size: 24; width: implicitWidth + 16; text: act.modelData[0]; onClicked: act.index ? Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() : !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                        }
                    }
                }
            }
            Head { x: 578; y: 88; part: "f"; text: Pomodoro.begun ? Pomodoro.name : "focus"; note: Pomodoro.running ? Pomodoro.about : root.main && !Pomodoro.begun ? "for what comes next" : "" }

            // ---- a question is shouted
            Item {
                readonly property var q: board.question
                visible: !!q
                Lines { x: 548; y: 96; width: 1130; height: 540; path: Gfx.shout; box: Qt.size(600, 300); ink: root.s.black }
                Lines { x: 566; y: 108; width: 1094; height: 516; path: Gfx.shout; box: Qt.size(600, 300); ink: root.s.paper }
                Dela { x: 780; y: 252; width: 666; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; s: root.s; color: root.s.black; font.pixelSize: 66; text: parent.q?.title ?? "" }
                Say { x: 780; y: 330; width: 666; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; color: root.s.black; font.pixelSize: 24; text: parent.q?.line ?? "" }
                Row {
                    x: 1113 - width / 2; y: 404
                    spacing: 18
                    Repeater {
                        model: parent.parent.q ? [parent.parent.q.no, parent.parent.q.yes] : []
                        Rectangle {
                            id: answer
                            required property string modelData
                            required property int index
                            readonly property bool on: board.sure === (index === 1)
                            width: word.implicitWidth + 44; height: 54
                            color: on ? root.s.black : "transparent"
                            border { width: 4; color: root.s.black }
                            Say { id: word; anchors.centerIn: parent; color: answer.on ? root.t.dark.acc : root.s.black; font.pixelSize: 26; text: answer.modelData }
                            MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: board.sure = answer.index === 1; onClicked: board.answer(answer.index === 1) }
                        }
                    }
                }
                M { x: 1113 - width / 2; y: 472; color: root.s.black; text: "← → choose, enter does it, esc is no" }
            }

            // ---- the day
            Cut { fill: root.s.spot; points: [[40, 88], [560, 88], [470, 640], [40, 640]] }
            Item {
                x: 40; y: 336
                width: 480; height: 300
                clip: true
                Dots { width: 400; height: 300; grow: true; most: 4.4; ink: root.s.black; opacity: 0.55; transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.163, 0, 48, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) } }
            }
            Dela { x: 68; y: 138; s: root.s; color: root.s.black; font.pixelSize: 230; text: board.now.getDate() }
            Column {
                x: 302; y: 142
                spacing: 12
                Dela { s: root.s; color: root.s.black; font.pixelSize: 46; text: board.now.getMonth() + 1 + "月" }
                Dela { s: root.s; color: root.s.black; font.pixelSize: 46; text: "日月火水木金土"[board.now.getDay()] + "曜日" }
                Dela { s: root.s; color: root.s.black; font.pixelSize: 64; text: Settings.time(board.now) }
            }
            Tag { x: 40; y: 88; s: root.s; text: Settings.date(board.now, "dddd d MMMM").toLowerCase() + " · week " + board.week }
            Rectangle {
                id: outside
                x: 62; y: 366
                width: 402; height: 252
                color: root.s.black
                border { width: 4; color: root.s.white }
                Town { id: town; z: 2; x: 18; y: 14; width: 366; t: root.t; size: 17; ink: root.s.white; faint: "#a9a79f"; accent: root.t.dark.acc }
                Item {
                    visible: !town.open
                    Say { x: 18; y: 40; width: 366; color: root.s.white; font.pixelSize: 23; text: !root.sky ? Weather.place ? "No weather yet. Trying again." : "No town yet." : `${Math.round(root.sky.temperature_2m)}° and ${Weather.name(root.sky.weather_code)}, wind ${Math.round(root.sky.wind_speed_10m)}` }
                    // The rain falls in the hours it will fall.
                    Repeater {
                        model: Weather.rain.length
                        Item {
                            id: hour
                            required property int index
                            readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                            readonly property bool wet: one.rain >= 0.1
                            x: 18 + index * 30.5; y: 76
                            Rectangle { width: 27; height: 3; color: hour.wet ? root.t.dark.acc : "#4a4a48" }
                            Repeater { model: hour.wet ? 5 : 0; Rectangle { required property int index; x: 3 + index * 5; y: 6; width: 2; height: Math.min(48, 16 + hour.one.rain * 14) * (0.6 + 0.4 * Math.abs(Math.sin(index * 2.4 + hour.index))); rotation: 9; transformOrigin: Item.Top; antialiasing: true; color: root.t.dark.acc } }
                            M { visible: !(hour.index % 2); y: 58; color: hour.wet ? root.s.white : "#a9a79f"; font.pixelSize: 15; text: hour.one.at }
                        }
                    }
                    M { x: 18; y: 160; width: 366; color: root.t.dark.acc; font.bold: true; text: Weather.rain.length ? Weather.rainWords || "no rain in sight" : "" }
                    Row {
                        x: 18; y: 188
                        Repeater {
                            model: Weather.days.slice(0, 4)
                            Column {
                                required property var modelData
                                width: 92
                                M { color: "#a9a79f"; font.pixelSize: 15; text: modelData.at }
                                M { width: 88; color: root.s.white; font { pixelSize: 16; bold: true } text: modelData.warm + " " + modelData.name }
                            }
                        }
                    }
                }
            }

            // ---- the machine, and who keeps it busy
            Cut { part: "p"; points: [[1738, 88], [2520, 88], [2520, 640], [1658, 640]] }
            Repeater {
                id: machine
                readonly property var rows: [
                    { part: Stats.cpu / 100, big: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%", name: "cpu" + (isNaN(Stats.cpuHeat) ? "" : " " + Math.round(Stats.cpuHeat) + "°"), past: Stats.past.cpu },
                    { part: Stats.gpu / 100, big: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", name: "gpu" + (isNaN(Stats.gpuHeat) ? "" : " " + Math.round(Stats.gpuHeat) + "°"), past: Stats.past.gpu },
                    { part: Stats.memory / Stats.memoryAll, big: Stats.memory.toFixed(1), name: "memory of " + Math.floor(Stats.memoryAll), past: Stats.past.memory }]
                model: 3
                Item {
                    id: meter
                    required property int index
                    readonly property var one: machine.rows[index]
                    readonly property bool hot: one.part >= 0.8
                    x: 1762 + 250 * index; y: 134
                    width: 226; height: 128
                    Dela { s: root.s; font.pixelSize: 56; color: meter.hot ? root.s.accText : root.s.fg; text: meter.one.big }
                    Dim { anchors.right: parent.right; y: 2; font.pixelSize: 15; text: meter.one.name }
                    Item {
                        id: skyline
                        y: 62
                        width: parent.width; height: 62
                        Dots { anchors.fill: parent; ink: root.s.line; most: 2.2 }
                        Poly {
                            fill: meter.hot ? root.s.acc : root.s.fg
                            points: {
                                const step = skyline.width / 60, out = [[0, skyline.height]];
                                meter.one.past.forEach((v, i) => { const y = skyline.height - 3 - 0.58 * Math.max(0, Math.min(100, v)); out.push([i * step, y], [(i + 1) * step, y]) });
                                return [...out, [skyline.width, skyline.height]];
                            }
                        }
                    }
                }
            }
            Repeater {
                model: board.programs.length
                Rectangle {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    readonly property bool mine: board.part === "p" && board.at === index
                    readonly property color tint: mine ? root.s.black : root.s.fg
                    visible: !!one
                    x: 1744 - 6.5 * index; y: 276 + index * 45; width: 2492 - x; height: 42
                    color: mine ? root.s.acc : on.containsMouse ? root.s.ghost : "transparent"
                    MouseArea { id: on; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    Sticker { x: 10; y: 4; width: 34; height: 34; s: root.s; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                    Say { x: 56; anchors.verticalCenter: parent.verticalCenter; width: 190; color: work.tint; text: work.one?.name ?? "" }
                    Rectangle {
                        x: 256; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 500; height: 18
                        color: "transparent"
                        border { width: 3; color: work.tint }
                        Rectangle { x: 3; y: 3; height: 12; width: (parent.width - 6) * Math.min(1, (work.one?.cpu ?? 0) / 100); color: !work.mine && work.one?.cpu > 80 ? root.s.acc : work.tint }
                    }
                    M { anchors { right: parent.right; rightMargin: 158; verticalCenter: parent.verticalCenter } color: work.tint; font { pixelSize: 17; bold: true } text: Math.round(work.one?.cpu ?? 0) + "%" }
                    M { anchors { right: parent.right; rightMargin: 50; verticalCenter: parent.verticalCenter } color: work.mine ? root.s.black : root.s.muted; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                    Cross { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } color: work.tint; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                }
            }
            Rectangle { x: 1704; y: 508; width: 2492 - x; height: 3; color: root.s.fg }
            // The disks: a click opens one. And the net.
            Repeater {
                model: Math.min(2, Stats.disks.length)
                Item {
                    id: disk
                    required property int index
                    readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                    x: 1702 - 4 * index; y: 520 + index * 28; width: 2492 - x; height: 26
                    M { anchors.verticalCenter: parent.verticalCenter; width: 110; font { bold: true; underline: opens.containsMouse } text: disk.one.path === "/" ? "disk" : disk.one.name }
                    Rectangle { x: 120; anchors.verticalCenter: parent.verticalCenter; width: 250; height: 16; color: "transparent"; border { width: 3; color: root.s.fg } Rectangle { x: 3; y: 3; height: 10; width: 244 * disk.one.used / disk.one.all; color: disk.one.used / disk.one.all > 0.9 ? root.s.acc : root.s.fg } }
                    Dim { x: 386; anchors.verticalCenter: parent.verticalCenter; text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                    M { visible: !disk.index; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Net.online ? `net ↓ ${Net.rate}${Net.up ? "  ↑ " + Net.up : ""} mb/s` : "no connection" }
                    MouseArea { id: opens; width: 520; height: parent.height; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                }
            }
            Item {
                x: 1686; y: 586
                width: 2492 - x; height: 40
                Head { anchors.verticalCenter: parent.verticalCenter; part: "u"; text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : ""); act: () => Updates.list.length ? Busy.toggle("config", "updates") : board.goTo("u") }
                Key { visible: Updates.list.length > 0; anchors { right: parent.right; verticalCenter: parent.verticalCenter } s: root.s; button: true; size: 18; on: board.part === "u"; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
            }
            Head { x: 1738; y: 88; part: "p"; text: "machine and programs"; note: board.programs.length ? "x asks first" : "counting" }
        }

        // ==================== the middle row: days, to do, song, note, loudness
        Item {
            id: middle
            width: parent.width; height: parent.height

            Cut { part: "d"; points: [[40, 660], [640, 660], [604, 1180], [40, 1180]] }
            Item {
                id: days
                x: 62; y: 700
                width: 532
                function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
                Repeater { model: Settings.weekdays; Dim { required property string modelData; required property int index; x: index * 76; y: 10; width: 76; horizontalAlignment: Text.AlignHCenter; text: modelData } }
                Repeater {
                    model: 42
                    Rectangle {
                        id: cell
                        required property int index
                        readonly property var one: board.month[index]
                        readonly property bool full: one.marked || one.today
                        x: index % 7 * 76; y: 38 + Math.floor(index / 7) * 61; width: 73; height: 58
                        color: one.today ? root.s.acc : one.marked ? root.s.fg : near.containsMouse ? root.s.ghost : "transparent"
                        border { width: one.picked ? 5 : 0; color: one.today ? root.s.black : root.s.accText }
                        Dela { x: (parent.width - width) / 2; y: 13; s: root.s; font.pixelSize: 27; color: cell.one.today ? root.s.black : cell.one.marked ? root.s.bg : cell.one.inside ? root.s.fg : root.s.muted; opacity: cell.one.inside || cell.full ? 1 : 0.6; text: cell.one.date.getDate() }
                        Row {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 }
                            spacing: 4
                            Repeater { model: Math.min(4, cell.one.tasks); Rectangle { width: 10; height: 5; color: cell.one.today ? root.s.black : cell.one.marked ? root.s.bg : root.s.accText } }
                        }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                    }
                }
                Item {
                    y: 414
                    width: 510; height: 40
                    readonly property bool on: board.typing === "day"
                    readonly property var there: board.on(board.day).filter(task => !task.done)
                    Rectangle { visible: parent.on; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: root.s.accText }
                    M { id: dated; visible: parent.on; anchors.verticalCenter: parent.verticalCenter; color: root.s.accText; font.bold: true; text: board.meaning }
                    Entry { x: dated.width + 12; width: parent.width - x; what: "day" }
                    Say { visible: !parent.on; anchors.verticalCenter: parent.verticalCenter; width: parent.width; font.pixelSize: 20; color: board.part === "d" ? root.s.fg : root.s.muted
                        text: board.part !== "d" ? "a click opens a day, a second one writes on it" : Settings.date(board.day, "ddd d MMM").toLowerCase() + ": " + (parent.there.map(task => task.what).join(", ") || "free, enter writes on it") }
                }
            }
            Head { x: 40; y: 660; part: "d"; text: Settings.date(board.day, "MMMM yyyy").toLowerCase() }
            Row {
                x: 612 - width; y: 672
                spacing: 8
                Repeater { model: [["‹", -1], ["›", 1]]; Key { required property var modelData; s: root.s; button: true; size: 14; width: 44; text: modelData[0]; onClicked: days.turn(modelData[1]) } }
            }

            // ---- to do
            Cut { part: "t"; points: [[658, 660], [1300, 660], [1264, 1180], [622, 1180]] }
            Item {
                id: todo
                x: 672; y: 704
                width: 580
                Item {
                    readonly property bool on: board.typing === "new"
                    width: parent.width; height: 44
                    Rectangle { anchors.fill: parent; color: "transparent"; border { width: 4; color: parent.on ? root.s.accText : root.s.fg } }
                    Dela { x: 14; y: 11; s: root.s; font.pixelSize: 26; text: "+" }
                    Say { visible: !parent.on; x: 42; anchors.verticalCenter: parent.verticalCenter; color: root.s.muted; font.pixelSize: 21; text: "a new one, like: tomorrow 9:30 dentist" }
                    MouseArea { anchors.fill: parent; enabled: !parent.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                    Rectangle { visible: parent.on && !!read.text; anchors { fill: read; margins: -6 } color: root.s.acc }
                    M { id: read; visible: parent.on; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } color: root.s.black; font.bold: true; text: board.meaning }
                    Entry { x: 42; y: 4; width: parent.width - 54 - (read.text ? read.width + 24 : 0); what: "new" }
                }
                ListView {
                    id: list
                    y: 52
                    width: parent.width; height: 400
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
                        readonly property color tint: mine && !edits ? root.s.black : task?.done ? root.s.muted : root.s.fg
                        width: list.width; height: 44
                        Rectangle { anchors { fill: parent; bottomMargin: 2 } color: row.mine && !row.edits ? root.s.acc : over.hovered ? root.s.ghost : "transparent"; border { width: row.edits ? 4 : 0; color: root.s.accText } }
                        HoverHandler { id: over }
                        Rectangle {
                            x: 12; y: 10; width: 22; height: 22
                            color: row.task?.done ? row.tint : "transparent"
                            border { width: 4; color: row.tint }
                            MouseArea { anchors { fill: parent; margins: -10 } onClicked: row.task.done ? Todo.untick(row.task) : Todo.tick(row.task) }
                        }
                        Say { visible: !row.edits; x: 48; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 } width: Math.min(implicitWidth, due2.x - 62); text: row.task?.what ?? ""; color: row.tint; font.strikeout: row.task?.done ?? false }
                        MouseArea { x: 44; width: parent.width - 90; height: parent.height; enabled: !row.edits; cursorShape: Qt.IBeamCursor; onClicked: board.edit(row.task) }
                        M { id: due2; visible: !row.edits; x: parent.width - width - (over.hovered ? 38 : 12); anchors.verticalCenter: parent.verticalCenter; text: row.task?.done ? "done" : (Todo.late(row.task) ? "late " : "") + board.when(row.task); color: row.mine ? root.s.black : row.soon ? root.s.accText : root.s.muted; font.bold: row.soon }
                        Cross { visible: over.hovered && !row.edits; x: parent.width - 26; anchors.verticalCenter: parent.verticalCenter; color: row.tint; onPressed: Todo.remove(row.task) }
                        Loader { active: row.edits; x: 46; y: 3; sourceComponent: Entry { width: 516; what: "edit" } }
                    }
                }
            }
            Head { x: 658; y: 660; part: "t"; text: "to do"; note: Todo.tasks.length ? Todo.tasks.length + " left" : "all done" }
            Tag { readonly property int below: board.tasks.length - Math.round((list.contentY + list.height) / 44); visible: below > 0; x: 1252 - width; y: 1140; s: root.s; text: below + " more below" }

            // ---- the song
            Cut { points: [[1318, 660], [1960, 660], [1924, 1180], [1282, 1180]] }
            Item {
                id: song
                readonly property bool measured: !!root.player?.lengthSupported && root.player.length > 0
                x: 1330; y: 710
                width: 574
                Item {
                    x: 10; y: 8
                    width: 190; height: 190
                    rotation: -5
                    Rectangle { x: 12; y: 12; width: parent.width; height: parent.height; antialiasing: true; color: root.s.acc; border { width: 4; color: root.s.black } }
                    Rectangle { anchors.fill: parent; antialiasing: true; color: root.s.paper; border { width: 4; color: root.s.black } }
                    Item {                 // without a cover a record
                        visible: sleeve.status !== Image.Ready
                        anchors { fill: parent; margins: 10 }
                        clip: true
                        Dots { anchors.fill: parent; grow: true; most: 5; ink: root.s.black }
                        Rectangle { anchors.centerIn: parent; width: 154; height: 154; radius: 77; color: root.s.black; border { width: 4; color: root.s.paper } }
                        Repeater { model: 3; Rectangle { required property int index; anchors.centerIn: parent; width: 134 - 22 * index; height: width; radius: width / 2; color: "transparent"; border { width: 2; color: "#4a4a4a" } } }
                        Rectangle { anchors.centerIn: parent; width: 60; height: 60; radius: 30; color: root.s.acc; Dela { anchors.centerIn: parent; s: root.s; color: root.s.black; font.pixelSize: 32; text: "♪" } }
                    }
                    Image { id: sleeve; visible: status === Image.Ready; anchors { fill: parent; margins: 10 } source: Media.cover; sourceSize: Qt.size(360, 360); fillMode: Image.PreserveAspectCrop; asynchronous: true; antialiasing: true }
                }
                Dela { x: 236; y: 6; width: 338; s: root.s; font.pixelSize: Math.max(30, Math.min(48, 1050 / Math.max(1, text.length))); wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; lineHeight: 0.86; text: root.player ? Notifs.clean(Media.title, 90) : "Not a sound." }
                Say { x: 236; y: 168; width: 338; color: root.s.muted; text: root.player ? Media.artist || "unknown artist" : "start something to hear it" }
                Item {
                    visible: !!root.player
                    y: 232
                    Row {
                        spacing: 12
                        Repeater {
                            model: [["previous", Media.canPrevious], [Media.playing ? "pause" : "play", !!root.player?.canTogglePlaying], ["next", Media.canNext]]
                            Rectangle {
                                id: press
                                required property var modelData
                                required property int index
                                width: index === 1 ? 96 : 60; height: 52
                                color: over.containsMouse ? root.s.fg : index === 1 ? root.s.acc : root.s.bg
                                border { width: 4; color: root.s.fg }
                                Glyph { anchors.centerIn: parent; width: 28; height: 28; full: true; name: press.modelData[0]; ink: !press.modelData[1] ? root.s.muted : over.containsMouse ? root.s.bg : press.index === 1 ? root.s.black : root.s.fg }
                                MouseArea { id: over; anchors.fill: parent; enabled: press.modelData[1]; hoverEnabled: true; onClicked: press.index === 1 ? Media.toggle() : press.index ? Media.next() : Media.previous() }
                            }
                        }
                    }
                    Rectangle {
                        visible: song.measured
                        x: 252; y: 6
                        width: 318; height: 20
                        color: "transparent"
                        border { width: 3; color: root.s.fg }
                        Rectangle { x: 3; y: 3; height: 14; width: song.measured ? 312 * Math.min(1, root.player.position / root.player.length) : 0; color: root.s.acc }
                        MouseArea {
                            anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
                            enabled: root.player?.canSeek ?? false
                            preventStealing: true
                            function go(x) { root.player.position = root.player.length * Math.max(0, Math.min(1, x / width)) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                        }
                    }
                    M { x: 252; y: 34; font.bold: true; text: Media.time }
                }
                // the words, or the last five seconds out of the speaker as a skyline
                Item {
                    y: 306
                    Rectangle { visible: Lyrics.here; x: 8; y: 8; width: 556; height: 126; color: root.s.acc }
                    Rectangle {
                        visible: Lyrics.here
                        width: 556; height: 126
                        color: root.s.paper
                        border { width: 4; color: root.s.black }
                        Say { x: 20; y: 14; width: 516; color: root.s.black; font.pixelSize: 28; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.9; text: Lyrics.line || "♪" }
                        Say { x: 20; y: 88; width: 516; color: root.t.light.muted; font.pixelSize: 19; text: Lyrics.next }
                    }
                    Row {
                        visible: !Lyrics.here
                        y: 156 - height
                        height: 130
                        spacing: 4
                        Repeater { model: 48; Rectangle { required property int index; anchors.bottom: parent.bottom; width: 7; height: 12 + 118 * Math.sqrt(Media.playing ? Media.wave[index + 16] : 0); color: index === 47 && Media.playing ? root.s.acc : root.s.fg } }
                    }
                }
            }
            Head { x: 1318; y: 660; key: "space"; text: !root.player ? "silence" : Media.playing ? "playing" : "paused"; note: Mpris.players.values.length > 1 ? Notifs.clean(root.player?.identity ?? "", 16).toLowerCase() : ""; act: () => Media.toggle() }
            Key { visible: Mpris.players.values.length > 1; x: 1934 - width; y: 672; s: root.s; button: true; size: 14; text: "another player"; onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(root.player) + 1) % all.length].dbusName } }

            // ---- the note, on the paper of the page
            Cut { part: "n"; fill: root.s.paper; points: [[1978, 660], [2520, 660], [2520, 900], [1961, 900]] }
            Flickable {
                id: leaf
                x: 1996; y: 702; width: 500; height: 184
                clip: true
                contentHeight: Math.max(height, note.implicitHeight)
                boundsBehavior: Flickable.StopAtBounds
                BoardText {
                    id: note
                    board: root.desk
                    width: leaf.width; height: leaf.contentHeight
                    color: root.s.black; selectionColor: root.s.black; selectedTextColor: root.s.paper
                    font { family: root.s.hand; pixelSize: 23 }
                    onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                    cursorDelegate: Rectangle { visible: note.writes; width: 4; color: "#5a7300" }
                }
            }
            Head { x: 1978; y: 660; part: "n"; text: "note"; note: Memo.trouble || (board.typing === "note" ? "kept while you write" : Memo.text ? "" : "nothing written yet") }

            // ---- loudness
            Cut { part: "v"; points: [[1960, 918], [2520, 918], [2520, 1180], [1942, 1180]] }
            Repeater {
                model: Math.min(5, board.voices.length)
                Rectangle {
                    id: voice
                    required property int index
                    readonly property int nth: (board.part === "v" ? 5 * Math.floor(board.at / 5) : 0) + index
                    readonly property var one: board.voices[nth] ?? null
                    readonly property bool mine: board.part === "v" && board.at === nth
                    visible: !!one
                    x: 1966; y: 958 + index * 42; width: 532; height: 38
                    color: mine ? root.s.ghost : "transparent"
                    Rectangle { visible: voice.mine; width: 6; height: parent.height; color: root.s.accText }
                    Say { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 140; text: voice.one?.name ?? "" }
                    Rectangle {
                        x: 166; anchors.verticalCenter: parent.verticalCenter; width: 278; height: 22
                        color: "transparent"
                        border { width: 3; color: voice.one?.muted ? root.s.muted : root.s.fg }
                        Rectangle { x: 3; y: 3; width: 272 * Math.min(1, voice.one?.volume ?? 0); height: 16; color: voice.one?.muted ? root.s.muted : root.s.acc }
                        MouseArea {
                            anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                            preventStealing: true
                            function go(x) { board.goTo("v"); board.at = voice.nth; board.loud(voice.one, x / width) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                            onWheel: event => board.loud(voice.one, voice.one.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                    }
                    M { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } color: voice.one?.muted ? root.s.muted : root.s.fg; font.bold: true; text: voice.one?.muted ? "muted" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; MouseArea { anchors { fill: parent; margins: -8 } onClicked: board.mute(voice.one) } }
                }
            }
            Head { x: 1960; y: 918; part: "v"; text: "loudness" }
            Key { x: 2508 - width; y: 926; s: root.s; button: Audio.speakers.length > 1; size: 10; width: Math.min(330, implicitWidth); text: Audio.name(Audio.speaker).toLowerCase() + (Audio.speakers.length > 1 ? " ›" : ""); onClicked: board.output() }
        }

        // ==================== the lower row: the eight switches, and the screenshots as panels of their own
        Repeater {
            model: 8
            Item {
                id: sw
                required property int index
                readonly property var one: board.switches[index]
                readonly property bool on: one.on
                x: 40 + index * 205; y: 1200
                width: 214; height: 200
                opacity: one.here ? 1 : 0.4
                Cut { fill: sw.on ? root.s.spot : hit.containsMouse ? root.s.ghost : root.s.card; points: [[sw.index ? 14 : 0, 0], [205, 0], [191, 200], [0, 200]] }
                Dots { visible: sw.on; x: 8; y: 96; width: 180; height: 98; grow: true; most: 4; ink: root.s.black; opacity: 0.4 }
                Dela { x: 22; y: 50; s: root.s; color: sw.on ? root.s.black : root.s.fg; font.pixelSize: 36; text: sw.one.label }
                Say { x: 21; y: 88; width: 168; color: sw.on ? root.s.black : root.s.muted; font.pixelSize: 19; text: sw.one.detail }
                Inked { visible: sw.on; x: 60; y: 128; rotation: -8; s: root.s; size: 46; edge: 7; ink: root.s.black; fill: root.s.white; text: "ドン!" }
                Rectangle { x: sw.index ? 14 : 0; width: 30; height: 30; color: sw.on ? root.s.black : root.s.fg; M { anchors.centerIn: parent; color: sw.on ? root.s.acc : root.s.bg; font.bold: true; text: sw.index + 1 } }
                MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
            }
        }
        Item {
            x: 1704; y: 1200
            Repeater {
                model: 3
                Item {
                    id: photo
                    required property int index
                    readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                    readonly property var one: board.shots[first + index] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: index * 274; width: 268; height: 200
                    Rectangle { anchors.fill: parent; color: root.s.card; Dots { visible: !photo.one; anchors.fill: parent; ink: root.s.line; most: 2.2 } }
                    Image { anchors.fill: parent; source: photo.one?.url ?? ""; sourceSize.width: 560; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    Rectangle { anchors.fill: parent; color: "transparent"; border { width: photo.mine ? 9 : 5; color: photo.mine ? root.s.accText : root.s.fg } }
                    MouseArea { anchors.fill: parent; enabled: !!photo.one; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                }
            }
            Head { part: "s"; text: "screenshots"; note: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "the newest " + board.shots[0].when : "none yet") }
        }
        Dim {
            x: 40; y: 1409; height: 22
            font.letterSpacing: 0.96
            text: "? all keys · esc close · a letter or a number does what stands beside it"
            MouseArea { anchors.fill: parent; onClicked: board.help = true }
        }

        // ---------- the keys
        Rectangle { visible: board.help; x: -2000; y: -1000; width: 6560; height: 3440; color: Qt.alpha(root.s.black, 0.75); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.help = false } }
        Item {
            visible: board.help
            x: 760; y: 400
            Rectangle { x: 16; y: 16; width: 1040; height: 600; color: root.s.acc }
            Rectangle { width: 1040; height: 600; color: root.s.paper; border { width: 6; color: root.s.black } }
            Dela { x: 50; y: 44; s: root.s; color: root.s.black; font.pixelSize: 62; text: "Every key" }
            Say { x: 990 - width; y: 62; color: root.t.light.muted; text: "any key closes this" }
            Repeater {
                model: board.keys
                Item {
                    id: hint
                    required property var modelData
                    required property int index
                    x: 50 + 490 * (index >> 3); y: 138 + 54 * (index & 7)
                    Rectangle { width: Math.max(34, cap.implicitWidth + 18); height: 34; color: root.s.black; M { id: cap; anchors.centerIn: parent; color: root.t.dark.acc; font.bold: true; text: hint.modelData[0] } }
                    Say { x: 126; y: 4; color: root.s.black; text: hint.modelData[1] }
                }
            }
        }
    }
}
