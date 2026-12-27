import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: one scope on the face behind the desktop. Its inner ring is the day, with noon at the top. The outer
// ring is the last minute: on the left what the machine did, on the right what came out of the speaker. A line leads
// from each part to what it says in words. What you work with stands round it: programs, days and orders at the sides, focus,
// note, captures, loudness and the switches below. In colour: her eyes and the cover of what plays.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    property real openedAt: Date.now()
    property bool full: false              // the rings come a frame after the rest, so that it opens at once
    property real entry: 1
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    NumberAnimation { id: close; target: root; property: "entry"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
    Component.onCompleted: if (Look.motion === "full") close.start()
    readonly property var desk: board          // inside a component `board: board` would mean itself
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: 48 * unit; bottom: 33 * unit }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { up.reload() } }
    readonly property int minutes: Math.floor(parseFloat(up.text()) / 60) || 0

    readonly property var sky: Weather.now
    readonly property var sun: sky ? [new Date(sky.daily.sunrise[0]), new Date(sky.daily.sunset[0])] : null
    readonly property var today: Todo.tasks.filter(task => task.time && task.when.toDateString() === board.now.toDateString())

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }
    component Line: Dash { k: root.k }
    // A key and what it opens. Lit while its part has the keys.
    component Cap: Key {
        id: cap
        property string part
        property var act: () => part === "t" ? board.write() : part === "n" ? board.note() : board.goTo(part)
        k: root.k
        text: part
        on: !!part && board.part === part || at.containsMouse
        MouseArea { id: at; anchors { fill: parent; margins: -5 } hoverEnabled: true; onClicked: cap.act() }
    }
    // The line over a group, with its key.
    component Head: Item {
        id: head
        property alias part: cap.part
        property alias title: name.text
        property alias note: note.text
        property alias strong: strong.text
        property real tail: 0            // room for buttons at the end
        property bool link: false
        signal pressed
        width: parent?.width ?? 0
        height: 38
        Cap { id: cap; visible: part }
        Dim { id: name; x: cap.visible ? cap.width + 12 : 0; y: 4; font.letterSpacing: 1.12 }
        Row {
            anchors { right: parent.right; rightMargin: head.tail }
            y: 4
            spacing: 8
            M { id: strong; visible: text; color: root.c.accText; width: Math.min(implicitWidth, 300) }
            Dim { id: note; visible: text; color: over.containsMouse ? root.c.accText : root.c.muted; width: Math.min(implicitWidth, head.width - name.x - name.width - strong.width - head.tail - 28)
                MouseArea { id: over; anchors { fill: parent; margins: -6 } enabled: head.link; hoverEnabled: enabled; onClicked: head.pressed() } }
        }
        Line { y: 37; width: parent.width }
    }
    component Mine: Rectangle { anchors.fill: parent; color: root.c.lit; Rectangle { width: 3; height: parent.height; color: root.c.acc } }      // the line that has the keys
    component Field: BoardField {
        id: field
        board: root.desk
        height: 38
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.fg; selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
        font { family: root.k.fonts.mono; pixelSize: 16 }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 9; color: root.c.acc; opacity: 0.7 }
    }
    component Cross: M {                       // takes a line away
        id: cross
        signal pressed
        width: 34; height: parent.height
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        color: at2.containsMouse ? root.c.accText : root.c.muted
        text: "×"
        MouseArea { id: at2; anchors.fill: parent; hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Row2: Item {
        property alias name: name.text
        property alias text: value.text
        property alias note: note.text
        width: 560; height: 36
        Dim { id: name; anchors.verticalCenter: parent.verticalCenter }
        M { id: value; x: 112; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, note.x - x - 14); font.bold: true }
        Dim { id: note; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
        Line { y: 35; width: parent.width }
    }
    // Something on a ring: `from` is its distance from the middle, 0 degrees is the top.
    component Spoke: Rectangle {
        id: spoke
        property real angle
        property real from
        x: scope.width / 2 - width / 2
        y: scope.height / 2 - from - height
        antialiasing: true
        transform: Rotation { origin { x: spoke.width / 2; y: spoke.from + spoke.height } angle: spoke.angle }
    }
    component Rim: Rectangle {
        property real radii
        anchors.centerIn: parent
        width: 2 * radii; height: width; radius: radii
        antialiasing: true
        color: "transparent"
        border { width: 1; color: root.c.edge }
    }

    FocusScope {
        id: page
        y: ((root.screen.height - 1440 * root.unit) / 2) - 48 * root.unit       // an upright screen has room above and below
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        MouseArea { anchors.fill: parent; onClicked: board.stop() }      // a click elsewhere ends the typing
        readonly property string picture: Look.picture("deck")
        readonly property rect hole: Qt.rect(width / 2 - 208, 534, 400, 200)

        // ---------- the face, in grey and far away; her eyes stand in the bracket in colour
        Feed { id: feed; anchors.fill: parent; k: root.k; light: Look.light; source: page.picture; pixels: Qt.size(root.screen.width, root.screen.height) }
        Rectangle { visible: feed.there; anchors.fill: parent; color: Qt.alpha(root.c.bg, Look.light ? 0.8 : 0.66) }

        // ---------- from the rings to the words
        Shape {
            id: leads
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            component Lead: ShapePath {
                property list<point> way
                strokeColor: root.c.muted; strokeWidth: 1.5
                fillColor: "transparent"
                PathPolyline { path: way }
            }
            readonly property real x0: scope.x + scope.width / 2
            readonly property real y0: scope.y + scope.height / 2
            function on(angle) { return Qt.point(x0 + 456 * Math.sin(angle * Math.PI / 180), y0 - 456 * Math.cos(angle * Math.PI / 180)) }
            // On a narrow screen the words begin under the scope.
            readonly property var ends: [on(318), on(270), on(222), on(song.x > x0 + 400 ? 128 : 150)]
            readonly property var starts: [Qt.point(616, 180), Qt.point(616, 324), Qt.point(616, 468), Qt.point(song.x, 1133)]
            function lead(i) {
                const a = starts[i], b = ends[i], high = Math.abs(b.y - a.y);
                return i < 3 ? [a, Qt.point(Math.max(a.x, b.x - high), a.y), b] : [a, Qt.point(a.x - 30, a.y), Qt.point(a.x - 30, b.y + a.x - 30 - b.x), b];
            }
            Lead { way: leads.lead(0) }
            Lead { way: leads.lead(1) }
            Lead { way: leads.lead(2) }
            Lead { way: leads.lead(3) }
        }
        Repeater { model: leads.ends; Rectangle { required property point modelData; x: modelData.x - 5; y: modelData.y - 5; width: 10; height: 10; color: root.c.bg; border { width: 2; color: root.c.acc } } }

        // ---------- the scope
        Item {
            id: scope
            x: page.width / 2 - 8 - width / 2; y: 150
            width: 900; height: 900

            Rim { radii: 250; color: Qt.alpha(root.c.bg, feed.there ? 0.55 : 0.8) }
            Rim { radii: 340 }
            Rim { radii: 395; border.color: root.c.line }
            Rim { radii: 450 }
            Repeater { model: [0, 180, 240, 300]; Spoke { required property int modelData; angle: modelData; from: 328; width: 2; height: 134; color: root.c.muted } }

            // The last minute, oldest first, clockwise. The newest one is lit.
            Repeater {
                model: root.full ? [[180, "memory"], [240, "gpu"], [300, "cpu"]] : []
                Repeater {
                    id: part
                    required property var modelData
                    model: 30
                    Spoke {
                        required property int index
                        angle: part.modelData[0] + 2 * index + 1
                        from: 342
                        width: 8; height: Math.max(3, 1.06 * Math.min(100, Stats.past[part.modelData[1]][30 + index]))
                        color: index === 29 ? root.c.acc : root.c.muted
                    }
                }
            }
            // How loud the last five seconds were.
            Repeater {
                model: root.full ? 60 : 0
                Spoke {
                    required property int index
                    angle: 3 * index + 1.5
                    from: 342
                    width: 12; height: Math.max(3, 106 * Math.sqrt(Media.playing ? Media.wave[index + 4] : 0))
                    color: Media.playing ? root.c.acc : root.c.edge
                }
            }

            // The day: a cell for a quarter of an hour, the light ones are day. A mark for what is planned.
            Repeater {
                model: root.full ? 96 : 0
                Spoke {
                    required property int index
                    readonly property real hour: index / 4
                    readonly property bool now: index === board.now.getHours() * 4 + Math.floor(board.now.getMinutes() / 15)
                    readonly property bool day: root.sun && hour >= root.sun[0].getHours() + root.sun[0].getMinutes() / 60 - 0.125 && hour <= root.sun[1].getHours() + root.sun[1].getMinutes() / 60 - 0.125
                    angle: 15 * (hour - 12) + 1.875
                    from: 258
                    width: 14; height: now ? 34 : 18
                    color: now ? root.c.acc : day ? root.c.fg : Look.light ? root.c.line : root.c.edge
                }
            }
            Repeater {
                model: root.today
                Spoke {
                    required property var modelData
                    angle: 15 * (modelData.when.getHours() + modelData.when.getMinutes() / 60 - 12)
                    from: 282
                    width: 4; height: 50
                    color: modelData.what === Todo.next?.what && modelData.time === Todo.next.time ? root.c.accText : root.c.muted
                }
            }
            Repeater {
                model: 8
                Dim {
                    required property int index
                    readonly property real angle: (45 * index - 180) * Math.PI / 180
                    x: scope.width / 2 + 308 * Math.sin(angle) - width / 2
                    y: scope.height / 2 - 308 * Math.cos(angle) - height / 2
                    text: { const at = new Date(2000, 0, 1, 3 * index); return Settings.hour(at) + Settings.half(at) }
                    font { pixelSize: 16; bold: true }
                }
            }
        }

        Item {
            x: page.hole.x; y: page.hole.y
            width: page.hole.width; height: page.hole.height
            Rectangle { visible: !feed.there; anchors.fill: parent; color: root.c.card }
            Item {
                anchors.fill: parent
                visible: feed.there
                clip: true
                Image { source: feed.there ? page.picture : ""; x: -page.hole.x; y: -page.hole.y; width: page.width; height: 1440; fillMode: Image.PreserveAspectCrop; sourceSize: feed.pixels; asynchronous: true }
            }
            Column {
                visible: !feed.there
                anchors.centerIn: parent
                Jp { k: root.k; anchors.horizontalCenter: parent.horizontalCenter; text: root.t.kanji; font { pixelSize: 64; weight: Font.Bold } }
                Dim { anchors.horizontalCenter: parent.horizontalCenter; text: root.t.name }
            }
            Bracket { anchors { fill: parent; margins: -8 - 30 * (1 - root.entry) } ink: root.c.acc; arm: 40; thick: 4 }
        }
        M { id: time; anchors.horizontalCenter: scope.horizontalCenter; y: 408; text: Settings.time(board.now).split(" ")[0]; font { pixelSize: 88; bold: true; letterSpacing: -1.8 } }
        Dim { visible: text; anchors { left: time.right; leftMargin: 8; baseline: time.baseline } text: Settings.half(board.now); font { pixelSize: 26; bold: true } }
        M { x: scope.x; width: scope.width; horizontalAlignment: Text.AlignHCenter; y: 752; text: Settings.date(board.now, "d MMMM").toLowerCase(); font { pixelSize: 26; bold: true } }
        Dim { x: scope.x; width: scope.width; horizontalAlignment: Text.AlignHCenter; y: 790; text: Settings.date(board.now, "dddd").toLowerCase(); font.pixelSize: 18 }

        // ---------- left: the machine
        Repeater {
            id: machine
            readonly property var rows: [
                { name: "cpu", part: Stats.cpu / 100, big: Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + " °c", hot: Stats.cpuHeat >= 90 },
                { name: "gpu", part: Stats.gpu / 100, big: Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + " °c", hot: Stats.gpuHeat >= 90 },
                { name: "memory", part: Stats.memory / Stats.memoryAll, big: Stats.memory.toFixed(1), note: `of ${Math.floor(Stats.memoryAll)} gb`, hot: Stats.memory > 0.93 * Stats.memoryAll }]
            model: rows.length      // a number: a meter stays while its words change
            Item {
                id: load
                readonly property var modelData: machine.rows[index] ?? machine.rows[0]
                required property int index
                readonly property bool there: !isNaN(modelData.part)
                x: 56; y: 86 + 144 * index
                width: 560; height: 130
                Dim { y: 64; text: load.modelData.name; font.pixelSize: 20 }
                M { x: 134; y: 0; text: load.there ? load.modelData.big : "--"; font { pixelSize: 74; bold: true; letterSpacing: -1.5 } }
                M { anchors.right: parent.right; y: 62; text: load.there ? load.modelData.note : "no sensor here"; color: load.modelData.hot ? root.c.warn : root.c.muted; font.pixelSize: 21 }
                Rectangle { y: 93; width: parent.width; height: 2; color: root.c.muted }
                Seg { k: root.k; y: 104; height: 18; cells: 40; pitch: 14.08; value: load.modelData.part || 0; ink: load.modelData.hot ? root.c.warn : root.c.acc }
            }
        }
        // ---------- left, below it: who works, and what holds it all
        Item {
            x: 56; y: 536
            width: 560
            Head { part: "p"; title: "// programs"; note: board.programs.length ? "x asks first" : "counting" }
            Repeater {
                model: board.programs.length
                Item {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    readonly property bool hot: work.one?.cpu > 80
                    visible: !!one
                    y: 40 + 42 * index
                    width: 560; height: 42
                    Rectangle { visible: on.hovered; anchors.fill: parent; color: root.c.ghost }
                    HoverHandler { id: on }
                    Mine { visible: board.part === "p" && board.at === work.index }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    Emblem { x: 8; y: 7; width: 28; height: 28; k: root.k; on: board.part === "p" && board.at === work.index; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                    M { x: 48; width: 160; height: 42; verticalAlignment: Text.AlignVCenter; font { pixelSize: 16; bold: true } text: work.one?.name ?? "" }
                    Seg { x: 220; y: 14; k: root.k; cells: 14; pitch: 12; value: Math.min(1, (work.one?.cpu ?? 0) / 100); ink: work.hot ? root.c.warn : root.c.acc }
                    M { x: 396; width: 52; height: 42; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; color: work.hot ? root.c.warn : root.c.fg; text: Math.round(work.one?.cpu ?? 0) + "%" }
                    Dim { x: 456; width: 66; height: 42; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                    Cross { anchors.right: parent.right; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                    Line { y: 41; width: parent.width }
                }
            }
        }
        Column {
            x: 56; y: 812
            Line { width: 560 }
            Repeater {
                model: Math.min(3, Stats.disks.length)
                Row2 {
                    id: disk
                    required property int index
                    readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                    name: one.path === "/" ? "disk" : one.name
                    note: Math.round(one.all - one.used) + " gb free"
                    Seg { x: 112; y: 11; k: root.k; cells: 22; pitch: 12; value: disk.one.used / disk.one.all; ink: disk.one.used / disk.one.all > 0.9 ? root.c.warn : root.c.muted }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                }
            }
            Row2 { name: "network"; text: Net.online ? `↓ ${Net.rate} mb/s` : "offline"; note: Vpn.state === "connected" ? "via mullvad " + Vpn.place : Vpn.state === "" ? "" : "vpn " + Vpn.state }
            Row2 { name: "running"; text: (root.minutes >= 1440 ? Math.floor(root.minutes / 1440) + " d " : "") + (root.minutes >= 60 ? Math.floor(root.minutes / 60) % 24 + " h " : "") + root.minutes % 60 + " min" }
            Item {
                width: 560; height: 44
                Cap { y: 9; part: "u" }
                M {
                    x: 112; width: 300; height: 44; verticalAlignment: Text.AlignVCenter; font.bold: true
                    text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: could not look" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "all up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : "")
                    MouseArea { anchors.fill: parent; enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") }
                }
                Btn { visible: Updates.list.length > 0; anchors.right: parent.right; y: 6; k: root.k; on: board.part === "u"; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
            }
        }

        // ---------- right: the sky, the month, the orders
        Item {
            id: weather
            x: page.width - 616; y: 92
            z: town.open ? 1 : 0         // the towns it finds lie over the month
            width: 560
            Head { width: 560; title: "// sky"; strong: Weather.rainWords; note: Weather.rainWords ? "" : root.sky ? "no rain in sight" : Weather.place ? "no answer yet" : "no town" }
            M { visible: !!root.sky; id: degrees; x: -4; y: 32; text: root.sky ? Math.round(root.sky.current.temperature_2m) + "°" : ""; font { pixelSize: 80; bold: true; letterSpacing: -1.6 } }
            Town { id: town; t: root.t; x: root.sky ? degrees.width + 14 : 0; y: 38; width: open ? 560 - x : 300; size: 18; ground: root.c.card }
            M { visible: !!root.sky; x: town.x; y: 80; text: root.sky ? Weather.name(root.sky.current.weather_code) : ""; font { pixelSize: 18; bold: true } }
            Dim { visible: !!root.sky; x: town.x; y: 106; text: root.sky ? (Weather.feels ? `feels ${Weather.feels} · ` : "") + `wind ${Math.round(root.sky.current.wind_speed_10m)} km/h` : "" }
            Column {
                visible: !!root.sun
                anchors.right: parent.right
                y: 82; spacing: 5
                Dim { anchors.right: parent.right; text: root.sun ? "sunrise " + Settings.time(root.sun[0]) : "" }
                Dim { anchors.right: parent.right; text: root.sun ? "sunset " + Settings.time(root.sun[1]) : "" }
            }
            Dim { visible: !root.sky; y: 90; text: Weather.place ? "trying again every minute" : "the hours and the days to come stand here" }
            // The next hours, and under them the next days.
            Repeater {
                model: [Weather.hours, Weather.days.slice(0, 6)]
                Item {
                    id: ahead
                    required property var modelData
                    required property int index
                    visible: modelData.length > 0
                    y: 138 + 70 * index
                    width: 560; height: 70
                    Line { width: parent.width }
                    Row {
                        y: 7
                        Repeater {
                            model: ahead.modelData
                            Column {
                                required property var modelData
                                width: 560 / ahead.modelData.length
                                Dim { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.at; font.pixelSize: 14 }
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 6
                                    M { text: modelData.warm; font.bold: true }
                                    Dim { visible: text; text: modelData.cold ?? "" }
                                }
                                Dim { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name.split(" ").pop(); font.pixelSize: 14 }
                            }
                        }
                    }
                }
            }
        }
        Item {
            id: days
            x: page.width - 616; y: 378
            width: 560
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
            Head { part: "d"; title: "// " + Settings.date(board.day, "MMMM yyyy").toLowerCase(); tail: 88; note: "week " + board.week }
            Row {
                anchors.right: parent.right
                y: 2; spacing: 6
                Repeater { model: ["<", ">"]; Btn { required property string modelData; required property int index; k: root.k; width: 34; height: 26; text: modelData; onClicked: days.turn(2 * index - 1) } }
            }
            Repeater { model: Settings.weekdays; Dim { required property string modelData; required property int index; x: index * 80; y: 44; width: 80; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 14 } }
            Repeater {
                model: 42
                Rectangle {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    readonly property bool full: one.today || one.marked
                    x: index % 7 * 80; y: 68 + Math.floor(index / 7) * 30
                    width: 80; height: 30
                    color: full ? root.c.acc : near.containsMouse ? root.c.lit : "transparent"
                    M { anchors { centerIn: parent; verticalCenterOffset: -1 } text: cell.one.date.getDate(); color: cell.full ? root.c.onAcc : cell.one.inside ? root.c.fg : root.c.muted; opacity: cell.one.inside || cell.full ? 1 : 0.6; font { pixelSize: 16; bold: cell.full || cell.one.tasks > 0 } }
                    Rectangle { visible: cell.one.tasks > 0; anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter } width: Math.min(4, cell.one.tasks) * 10; height: 3; color: cell.full ? root.c.onAcc : root.c.acc }
                    Bracket { visible: cell.one.picked; anchors.fill: parent; ink: cell.full ? root.c.fg : root.c.acc; arm: 9; thick: 2 }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                }
            }
            // What stands on the day that is chosen, and the line to write on it.
            Item {
                id: plan
                readonly property bool on: board.typing === "day"
                readonly property var there: board.on(board.day).filter(task => !task.done)
                y: 252
                width: 560; height: 38
                Rectangle { visible: plan.on; anchors.fill: parent; color: root.c.card; border { width: 1; color: root.c.acc } }
                M { id: dated; x: plan.on ? 10 : 0; height: 38; verticalAlignment: Text.AlignVCenter; color: plan.on || board.part === "d" ? root.c.accText : root.c.muted; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase() }
                Field { x: dated.x + dated.width + 14; width: parent.width - x - 8; what: "day" }
                M { visible: !plan.on; x: dated.width + 14; width: parent.width - x; height: 38; verticalAlignment: Text.AlignVCenter; color: plan.there.length ? root.c.fg : root.c.muted
                    text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free. enter writes on it" : "nothing planned") }
                Line { y: 37; width: 560 }
            }
        }
        Item {
            id: orders
            x: page.width - 616; y: 688
            width: 560; height: 40 * Math.floor(((Lyrics.here ? 944 : 1072) - 688 - 80) / 40) + 80      // the words of the song stand under them
            Head { part: "t"; title: "// orders"; strong: Todo.tasks.length || ""; note: (Todo.tasks.length ? "open" : Todo.all.length ? "all done" : "nothing planned") + (list.below > 0 ? ` · ${list.below} below` : "") }
            Item {
                id: fresh
                readonly property bool on: board.typing === "new"
                y: 40
                width: 560; height: 38
                Rectangle { visible: fresh.on; anchors.fill: parent; color: root.c.card; border { width: 1; color: root.c.acc } }
                M { x: 14; height: 38; verticalAlignment: Text.AlignVCenter; text: "[+]"; color: root.c.accText; font.pixelSize: 16 }
                Dim { visible: !fresh.on || !board.draft; x: fresh.on ? 72 : 56; height: 38; verticalAlignment: Text.AlignVCenter; font.pixelSize: 16; text: fresh.on ? "fri 18:00 call home" : "a new order" }
                MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                Field { x: 56; width: told.x - x - 10; what: "new" }
                M { id: told; x: parent.width - width - 12; height: 38; verticalAlignment: Text.AlignVCenter; color: root.c.accText; text: fresh.on && board.draft ? board.meaning || "enter adds it" : "" }
                Line { visible: !fresh.on; y: 37; width: 560 }
            }
            ListView {
                id: list
                readonly property int below: board.tasks.length - Math.round((contentY + height) / 40)
                readonly property int at: board.part === "t" ? board.at : -1
                y: 80
                width: 560; height: parent.height - y
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: board.tasks.length          // a number: the list stays where it is when one changes
                onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                delegate: Item {
                    id: job
                    required property int index
                    readonly property var task: board.tasks[index] ?? null
                    readonly property bool done: task?.done ?? false
                    readonly property bool edits: board.typing === "edit" && board.edited === task
                    width: 560; height: 40
                    Rectangle { visible: over.hovered; anchors.fill: parent; color: root.c.ghost }
                    HoverHandler { id: over }
                    Mine { visible: !!job.task && board.task === job.task && !fresh.on }
                    M { x: 14; height: 40; verticalAlignment: Text.AlignVCenter; color: job.done || box.containsMouse ? root.c.accText : root.c.muted; font.pixelSize: 16; text: job.done ? "[x]" : "[ ]" }
                    MouseArea { id: box; width: 50; height: 40; hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                    M { visible: !job.edits; x: 56; width: due.x - x - 12; height: 40; verticalAlignment: Text.AlignVCenter; color: job.done ? root.c.muted : root.c.fg; font { pixelSize: 16; bold: job.task === Todo.next; strikeout: job.done } text: job.task?.what ?? ""
                        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) } }
                    Loader { active: job.edits; x: 56; width: due.x - x - 12; sourceComponent: Field { what: "edit" } }
                    M { id: due; x: parent.width - width - 36; height: 40; verticalAlignment: Text.AlignVCenter; color: job.edits || job.task === Todo.next || Todo.late(job.task) ? root.c.accText : root.c.muted; text: job.edits ? board.meaning || "enter keeps it" : job.done ? "done" : (Todo.late(job.task) ? "late " : "") + board.when(job.task) }
                    Cross { anchors.right: parent.right; opacity: over.hovered ? 1 : 0; onPressed: Todo.remove(job.task) }
                    Line { y: 39; width: 560 }
                }
            }
        }

        Column {
            visible: Lyrics.here
            x: page.width - 616; y: 950
            width: 560
            spacing: 6
            Head { width: 560; title: "// words"; note: Lyrics.line ? "" : "music only" }
            M { visible: text; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; text: Lyrics.line; font { pixelSize: 20; bold: true } }
            Dim { visible: text; width: parent.width; text: Lyrics.next; font.pixelSize: 16 }
        }

        // ---------- below: focus, note, captures, loudness, and under them the eight switches
        Row {
            id: below
            readonly property real side: (song.x - 60 - 56 - 3 * spacing) / 4
            x: 56; y: 1096
            spacing: 36
            Item {
                width: below.side; height: 180
                Head { part: "f"; title: "// focus"; strong: Pomodoro.running ? "running" : ""; note: Pomodoro.running || !Pomodoro.begun ? "" : "paused" }
                M { y: 42; text: Pomodoro.time; color: Pomodoro.running ? root.c.accText : root.c.fg; font { pixelSize: 58; bold: true; letterSpacing: -1.2 } }
                Row {
                    anchors.right: parent.right
                    y: 64; spacing: 8
                    Btn { visible: Pomodoro.begun; k: root.k; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                    Btn { k: root.k; on: true; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                }
                Seg { y: 122; k: root.k; cells: Math.max(1, Math.floor(parent.width / 12)); pitch: 12; height: 10; value: Pomodoro.begun ? 1 - Pomodoro.left / Pomodoro.total : 0 }
                M { y: 146; width: parent.width; color: root.main ? root.c.fg : root.c.muted; font.pixelSize: 16; text: root.main?.what ?? (Pomodoro.begun ? Pomodoro.about : "no order to work on") }
            }
            Item {
                width: below.side; height: 180
                Head { part: "n"; title: "// note"; note: Memo.trouble || (board.typing === "note" ? "kept while you write" : "") }
                Rectangle { y: 46; width: parent.width; height: 128; color: Qt.alpha(root.c.card, 0.8); border { width: 1; color: board.typing === "note" ? root.c.acc : root.c.edge } }
                Dim { visible: !Memo.text && board.typing !== "note"; x: 14; y: 58; text: "nothing written yet" }
                Flickable {
                    id: leaf
                    x: 14; y: 56; width: parent.width - 28; height: 108
                    clip: true
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: leaf.width; height: leaf.contentHeight
                        color: root.c.fg; selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
                        font { family: root.k.fonts.mono; pixelSize: 16 }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Rectangle { visible: note.writes; width: 9; color: root.c.acc; opacity: 0.7 }
                    }
                }
            }
            Item {
                id: captures
                readonly property int count: width > 300 ? 3 : 2
                width: below.side; height: 180
                Head { part: "s"; title: "// captures"; strong: Shots.said; note: Shots.said ? "" : board.shot ? "enter copies, e draws" : board.shots.length ? board.shots[0].when : "none yet" }
                Repeater {
                    model: Math.min(captures.count, board.shots.length)
                    Item {
                        id: photo
                        required property int index
                        readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - captures.count, board.at - 1)) : 0
                        readonly property var one: board.shots[first + index] ?? null
                        readonly property bool mine: !!one && board.shot === one
                        width: (captures.width - 14 * (captures.count - 1)) / captures.count; height: 128
                        x: index * (width + 14); y: 46
                        Rectangle { anchors.fill: parent; color: root.c.card }
                        Image { anchors { fill: parent; margins: 1 } source: photo.one?.url ?? ""; sourceSize.width: 320; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: root.c.edge } }
                        Bracket { visible: photo.mine; anchors { fill: parent; margins: -4 } ink: root.c.acc; arm: 20; thick: 3 }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                    }
                }
            }
            Item {
                id: loudness
                width: below.side; height: 180
                Head { part: "v"; title: "// loudness"; link: Audio.speakers.length > 1; note: Audio.name(Audio.speaker).toLowerCase() + (link ? " >" : ""); onPressed: board.output() }
                Repeater {
                    model: Math.min(4, board.voices.length)
                    Item {
                        id: voice
                        required property int index
                        readonly property int nth: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                        readonly property var one: board.voices[nth] ?? null
                        readonly property bool dim: one?.muted ?? false
                        visible: !!one
                        y: 42 + 34 * index
                        width: loudness.width; height: 34
                        Mine { visible: board.part === "v" && board.at === voice.nth }
                        M { x: 8; width: 100; height: 34; verticalAlignment: Text.AlignVCenter; color: voice.dim ? root.c.muted : root.c.fg; text: voice.one?.name ?? "" }
                        Seg { id: gauge; x: 116; y: 10; k: root.k; cells: Math.max(4, Math.floor((loudness.width - 116 - 58) / 12)); value: voice.one?.volume ?? 0; ink: voice.dim ? root.c.muted : root.c.acc }
                        MouseArea {
                            x: 116; width: gauge.width; height: 34
                            preventStealing: true
                            function go(x) { board.goTo("v"); board.at = voice.nth; board.loud(voice.one, x / width) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                            onWheel: event => board.loud(voice.one, voice.one.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                        M { anchors.right: parent.right; height: 34; verticalAlignment: Text.AlignVCenter; color: voice.dim ? root.c.muted : root.c.fg; text: voice.dim ? "off" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; MouseArea { anchors { fill: parent; margins: -4 } onClicked: board.mute(voice.one) } }
                    }
                }
            }
        }
        Repeater {
            model: 8
            Rectangle {
                id: sw
                required property int index
                readonly property var one: board.switches[index]
                readonly property real step: (song.x - 60 - 56 + 12) / 8
                x: 56 + index * step; y: 1296
                width: step - 12; height: 76
                opacity: one.here ? 1 : 0.45
                color: hit.containsMouse ? root.c.lit : Qt.alpha(root.c.card, 0.8)
                border { width: 1; color: one.on ? root.c.acc : root.c.edge }
                Rectangle { visible: sw.one.on; width: parent.width; height: 5; color: root.c.acc }
                Key { x: 12; y: 16; k: root.k; on: sw.one.on; text: String(sw.index + 1) }
                M { x: 54; y: 20; width: parent.width - x - 8; font { pixelSize: 16; bold: true } text: sw.one.label }
                M { x: 54; y: 46; width: parent.width - x - 8; font.pixelSize: 14; color: sw.one.on ? root.c.accText : root.c.muted; text: sw.one.detail.replace("mullvad · ", "") }
                MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
            }
        }

        // ---------- below, right: what plays
        Item {
            id: song
            readonly property var player: Media.player
            readonly property bool seeks: !!player?.canSeek && player.lengthSupported && player.length > 0
            // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
            readonly property string cover: /^(file:|data:image\/)/.test(player?.trackArtUrl ?? "") ? player.trackArtUrl : ""
            x: page.width - 816; y: 1096
            width: 760; height: 280
            Head { width: parent.width; title: "// audio"; strong: Media.playing ? "playing" : ""; note: (Media.playing ? "· " : song.player ? "paused · " : "silent · ") + (!Audio.speaker ? "no speaker" : Audio.muted ? "speakers off" : `speakers ${Audio.volume}%`) }
            Rectangle {
                id: sleeve
                y: 54
                width: 212; height: 212
                color: root.c.card
                Image { id: art; anchors.fill: parent; source: song.cover; sourceSize: Qt.size(424, 424); fillMode: Image.PreserveAspectCrop; asynchronous: true
                    layer { enabled: !Media.playing && art.status === Image.Ready; effect: MultiEffect { saturation: -1 } } }
                Jp { k: root.k; visible: art.status !== Image.Ready; anchors.centerIn: parent; text: song.player ? "音" : "無音"; color: song.player ? root.c.accText : root.c.muted; font { pixelSize: song.player ? 96 : 60; weight: Font.Bold } }
                Bracket { anchors { fill: parent; margins: -7 } ink: Media.playing ? root.c.acc : root.c.edge; arm: 28; thick: 3 }
            }
            Item {
                x: 244; y: 46
                width: parent.width - x
                M { width: parent.width; text: song.player ? Notifs.clean(Media.title, 90).toLowerCase() : "nothing playing"; font { pixelSize: 28; bold: true } }
                Dim { y: 40; width: parent.width; text: song.player ? [song.player.trackArtist, song.player.trackAlbum].filter(s => s).map(s => Notifs.clean(s, 60)).join(" · ").toLowerCase() || "unknown artist" : "music and films show up here when they start"; font.pixelSize: 16 }
                Seg {
                    id: seek
                    y: 84
                    k: root.k
                    height: 26; cells: 36; pitch: parent.width / 36
                    value: song.player?.lengthSupported && song.player.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0
                    MouseArea {
                        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                        enabled: song.seeks
                        preventStealing: true
                        function go(x) { song.player.position = song.player.length * Math.max(0, Math.min(1, x / width)) }
                        onPressed: event => go(event.x)
                        onPositionChanged: event => go(event.x)
                    }
                }
                M { y: 122; text: Media.time.split(" / ")[0] || "--:--"; color: song.player ? root.c.fg : root.c.muted; font { pixelSize: 16; bold: true } }
                Dim { y: 122; anchors.right: parent.right; text: Media.time.split(" / ")[1] || "--:--"; font.pixelSize: 16 }
                Row {
                    y: 184; spacing: 10
                    Btn { k: root.k; size: 15; height: 36; text: "prev"; enabled: song.player?.canGoPrevious ?? false; onClicked: song.player.previous() }
                    Btn { k: root.k; size: 15; height: 36; text: "space · " + (Media.playing ? "pause" : "play"); on: true; enabled: song.player?.canTogglePlaying ?? false; onClicked: song.player.togglePlaying() }
                    Btn { k: root.k; size: 15; height: 36; text: "next"; enabled: song.player?.canGoNext ?? false; onClicked: song.player.next() }
                }
                // Who can play. One alone has nothing to choose.
                Row {
                    anchors.right: parent.right
                    y: 184; spacing: 10
                    Repeater {
                        model: Mpris.players.values.length > 1 ? Mpris.players.values.slice(0, 2) : []
                        Btn { required property var modelData; k: root.k; size: 15; height: 36; text: Notifs.clean(modelData.identity, 10).toLowerCase(); on: modelData === song.player; onClicked: Media.chosen = modelData.dbusName }
                    }
                }
            }
        }
        Row {
            anchors { horizontalCenter: scope.horizontalCenter }
            y: 88
            spacing: 26
            Repeater {
                model: [["?", "all keys"], ["esc", "close"]]
                Row {
                    id: hint
                    required property var modelData
                    spacing: 10
                    Cap { size: 15; text: hint.modelData[0]; act: () => hint.modelData[0] === "?" ? board.help = true : root.leave() }
                    Dim { anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[1] }
                }
            }
        }

        // ---------- in the middle of the scope: the question, or the keys
        Rectangle { visible: board.help || !!board.question; x: -500; y: -1500; width: page.width + 1000; height: 4500; color: Qt.alpha(root.c.bg, 0.82); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Frame {
            id: ask
            readonly property var q: board.question
            visible: board.help || !!q
            k: root.k
            width: q ? 760 : 940; height: q ? 270 : 540
            x: scope.x + 450 - width / 2; y: scope.y + 450 - height / 2
            title: q ? "// question" : "// every key"
            note: q ? "esc is no" : "any key closes this"
            warn: !!q
            Bracket { anchors { fill: parent; margins: -12 } ink: ask.q ? root.c.warn : root.c.acc; arm: 40; thick: 4 }
        }
        Item {
            visible: ask.visible
            x: ask.x; y: ask.y; width: ask.width; height: ask.height
            M { visible: !!ask.q; x: 30; y: 62; width: parent.width - 60; font { pixelSize: 34; bold: true } text: ask.q?.title ?? "" }
            Dim { visible: !!ask.q; x: 30; y: 116; width: parent.width - 60; font.pixelSize: 17; text: ask.q?.line ?? "" }
            Row {
                x: 30; y: 182
                spacing: 14
                Repeater {
                    model: ask.q ? [ask.q.no, ask.q.yes] : []
                    Rectangle {
                        id: answer
                        required property string modelData
                        required property int index
                        readonly property bool on: board.sure === (index === 1)
                        width: said.implicitWidth + 44; height: 46
                        color: !on ? "transparent" : index ? root.c.warn : root.c.acc
                        border { width: 1; color: on ? color : root.c.muted }
                        M { id: said; anchors.centerIn: parent; color: !answer.on ? root.c.fg : answer.index ? root.c.onWarn : root.c.onAcc; font { pixelSize: 17; bold: true } text: answer.modelData }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: board.sure = answer.index === 1; onClicked: board.answer(answer.index === 1) }
                    }
                }
            }
            Repeater {
                model: ask.q ? [] : board.keys
                Item {
                    id: way
                    required property var modelData
                    required property int index
                    x: 34 + 450 * (index >> 3); y: 66 + 56 * (index & 7)
                    Key { k: root.k; size: 15; text: way.modelData[0] }
                    M { x: 124; y: 3; font.pixelSize: 17; text: way.modelData[1] }
                }
            }
        }
    }
}
