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
import "map.js" as Map

// The dashboard: one scope on the face behind the desktop. Its inner ring is the day, with noon at the top. The outer
// ring is the last minute: on the left what the machine did, on the right what came out of the speaker. A line leads
// from each part to what it says in words, and every workspace stands below. In colour: her eyes, the cover of what
// plays and the window in front.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: screen.height / 1440
    readonly property real wide: screen.width / unit
    readonly property var english: Qt.locale("en_US")
    property real openedAt: Date.now()
    property bool full: false              // the rings come a frame after the rest, so that it opens at once
    property real entry: 1
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    NumberAnimation { id: close; target: root; property: "entry"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
    Component.onCompleted: { Hyprland.refreshToplevels(); Updates.look(); if (Look.motion === "full") close.start() }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: 64 * unit; bottom: 44 * unit }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: os; path: "/etc/os-release"; blockLoading: true; printErrors: false }
    FileView { id: kernel; path: "/proc/sys/kernel/osrelease"; blockLoading: true; printErrors: false }
    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: clock; function onDateChanged() { up.reload() } }
    readonly property int minutes: Math.floor(parseFloat(up.text()) / 60) || 0

    readonly property var sky: Weather.now
    readonly property var sun: sky ? [new Date(sky.daily.sunrise[0]), new Date(sky.daily.sunset[0])] : null
    readonly property var orders: [...(Todo.next ? [Todo.next] : []), ...Todo.rest]
    readonly property var today: Todo.tasks.filter(task => task.time && task.when.toDateString() === clock.date.toDateString())
    function until(task) {
        if (!task.when) return "";
        const now = clock.date, ms = task.when - now, day = task.when.toDateString() === now.toDateString();
        if (ms < 0) return "late";
        if (day) return !task.time ? "today" : ms < 3600000 ? `in ${Math.max(1, Math.ceil(ms / 60000))} min` : task.time;
        return (task.when.toLocaleDateString(english, ms < 6 * 86400000 ? "ddd" : "d MMM").toLowerCase() + " " + task.time).trim();
    }

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }
    component Line: Dash { k: root.k }
    // The line over a group.
    component Head: Item {
        property alias title: name.text
        property alias note: note.text
        property alias strong: strong.text
        height: 32
        Dim { id: name; font.letterSpacing: 1.12 }
        Row {
            anchors.right: parent.right
            spacing: 8
            M { id: strong; visible: text; color: root.c.accText; width: Math.min(implicitWidth, 300) }
            Dim { id: note; visible: text; width: Math.min(implicitWidth, name.parent.width - name.width - strong.width - 28) }
        }
        Line { y: 31; width: parent.width }
    }
    component Row2: Item {
        property alias name: name.text
        property alias text: value.text
        property alias note: note.text
        width: 560; height: 38
        Dim { id: name; anchors.verticalCenter: parent.verticalCenter }
        M { id: value; x: 112; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, note.x - x - 14); font.bold: true }
        Dim { id: note; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
        Line { y: 37; width: parent.width }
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

    Item {
        id: page
        y: -64 * root.unit
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space && Media.player?.canTogglePlaying) Media.player.togglePlaying();
            else if (event.key === Qt.Key_Left) month.turn--;
            else if (event.key === Qt.Key_Right) month.turn++;
            else if (event.key === Qt.Key_Home) month.turn = 0;
            else event.accepted = false;
        }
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
            readonly property var starts: [Qt.point(616, 212), Qt.point(616, 452), Qt.point(616, 692), Qt.point(song.x, 1127)]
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
                    readonly property bool now: index === clock.date.getHours() * 4 + Math.floor(clock.date.getMinutes() / 15)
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
                    text: String(3 * index).padStart(2, "0")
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
        M { x: scope.x; width: scope.width; horizontalAlignment: Text.AlignHCenter; y: 408; text: Qt.formatTime(clock.date, "hh:mm"); font { pixelSize: 88; bold: true; letterSpacing: -1.8 } }
        M { x: scope.x; width: scope.width; horizontalAlignment: Text.AlignHCenter; y: 752; text: clock.date.toLocaleDateString(root.english, "d MMMM").toLowerCase(); font { pixelSize: 26; bold: true } }
        Dim { x: scope.x; width: scope.width; horizontalAlignment: Text.AlignHCenter; y: 790; text: clock.date.toLocaleDateString(root.english, "dddd").toLowerCase(); font.pixelSize: 18 }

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
                x: 56; y: 92 + 240 * index
                width: 560; height: 190
                Dim { y: 88; text: load.modelData.name; font.pixelSize: 22 }
                M { x: 134; y: 0; text: load.there ? load.modelData.big : "--"; font { pixelSize: 96; bold: true; letterSpacing: -1.9 } }
                M { anchors.right: parent.right; y: 82; text: load.there ? load.modelData.note : "no sensor here"; color: load.modelData.hot ? root.c.warn : root.c.muted; font.pixelSize: 26 }
                Rectangle { y: 119; width: parent.width; height: 2; color: root.c.muted }
                Seg { k: root.k; y: 134; height: 24; cells: 40; pitch: 14.08; value: load.modelData.part || 0; ink: load.modelData.hot ? root.c.warn : root.c.acc }
            }
        }
        Column {
            x: 56; y: 820
            Line { width: 560 }
            Row2 { name: "disk"; text: Stats.diskAll ? Math.round(Stats.disk) + " gb used" : "--"; note: Stats.diskAll ? `${Math.round(Stats.diskAll - Stats.disk)} of ${Math.round(Stats.diskAll)} gb free` : "" }
            Row2 { name: "network"; text: Net.online ? `↓ ${Net.rate} mb/s` : "offline"; note: Vpn.state === "connected" ? "via mullvad " + Vpn.place : ({ "": "", connecting: "vpn is connecting", disconnecting: "vpn is stopping", error: "vpn is blocked" })[Vpn.state] ?? "vpn is off" }
            Row2 { name: "system"; text: (/^PRETTY_NAME="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux").toLowerCase(); note: "kernel " + kernel.text().trim() }
            Row2 { name: "running"; text: (root.minutes >= 1440 ? Math.floor(root.minutes / 1440) + " d " : "") + (root.minutes >= 60 ? Math.floor(root.minutes / 60) % 24 + " h " : "") + root.minutes % 60 + " min"; note: "since it was switched on" }
            Row2 { visible: Updates.here; name: "updates"; text: Updates.busy ? "looking" : Updates.state === "failed" ? "could not look" : Updates.state ? Updates.list.length ? Updates.list.length + " pending" : "all up to date" : "not looked yet"; note: Updates.list.length ? "super+x installs them" : "" }
        }

        // ---------- right: the sky, the month, the orders
        Item {
            x: page.width - 616; y: 92
            width: 560
            Head { width: 560; title: "// sky"; note: root.sky ? "asked at " + Qt.formatTime(new Date(Weather.at), "hh:mm") : Weather.place ? "no answer yet" : "no town" }
            M { visible: !!root.sky; id: degrees; x: -4; y: 26; text: root.sky ? Math.round(root.sky.current.temperature_2m) + "°" : ""; font { pixelSize: 96; bold: true; letterSpacing: -1.9 } }
            M { visible: !!root.sky; anchors { left: degrees.right; leftMargin: 14 } y: 58; text: root.sky ? Weather.name(root.sky.current.weather_code) : ""; font { pixelSize: 22; bold: true } }
            Dim { visible: !!root.sky; anchors { left: degrees.right; leftMargin: 14 } y: 92; text: root.sky ? `wind ${Math.round(root.sky.current.wind_speed_10m)} km/h` : ""; font.pixelSize: 16 }
            Column {
                visible: !!root.sky
                anchors.right: parent.right
                y: 60; spacing: 12
                Dim { anchors.right: parent.right; text: root.sun ? "sunrise " + Qt.formatTime(root.sun[0], "hh:mm") : ""; font.pixelSize: 16 }
                Dim { anchors.right: parent.right; text: root.sun ? "sunset " + Qt.formatTime(root.sun[1], "hh:mm") : ""; font.pixelSize: 16 }
            }
            M { visible: !root.sky; y: 52; text: Weather.place ? "no weather yet" : "no town set"; font { pixelSize: 26; bold: true } }
            Dim { visible: !root.sky; y: 94; text: Weather.place ? "trying again every minute" : "aryshell weather <town>" }
        }
        Column {
            x: page.width - 616; y: 262
            width: 560
            Head { width: 560; title: "// " + month.name; note: month.plan || "week " + month.week; strong: month.turn ? "home: this month" : "" }
            Month { id: month; k: root.k; width: parent.width; small: 15 }
        }
        Item {
            id: plans
            readonly property int room: Lyrics.here ? 6 : 10      // the words of the song stand under them
            x: page.width - 616; y: 586
            width: 560
            Head { width: 560; title: "// orders"; strong: Todo.tasks.length || ""; note: Todo.tasks.length ? "open" : "nothing planned" }
            Column {
                y: 32
                Repeater {
                    model: root.orders.slice(0, root.orders.length > plans.room ? plans.room - 1 : plans.room)
                    Item {
                        id: task
                        required property var modelData
                        required property int index
                        readonly property bool next: index === 0 && !!Todo.next
                        width: 560; height: 42
                        Rectangle { visible: task.next; width: parent.width; height: 41; color: root.c.lit }
                        Rectangle { visible: task.next; width: 3; height: 41; color: root.c.acc }
                        Dim { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "[ ]"; font.pixelSize: 16 }
                        M { x: 56; anchors.verticalCenter: parent.verticalCenter; width: due.x - x - 14; text: task.modelData.what; font { pixelSize: 16; bold: task.next } }
                        M { id: due; anchors { right: parent.right; rightMargin: task.next ? 12 : 0; verticalCenter: parent.verticalCenter } text: root.until(task.modelData); color: text === "late" ? root.c.warn : task.next ? root.c.accText : root.c.muted; font.pixelSize: 16 }
                        Line { y: 41; width: parent.width }
                    }
                }
                Dim { visible: root.orders.length > plans.room; height: 42; verticalAlignment: Text.AlignVCenter; text: `and ${root.orders.length - plans.room + 1} more in todo.txt` }
            }
            M { visible: !root.orders.length; y: 52; text: "no orders"; font { pixelSize: 26; bold: true } }
            Dim { visible: !root.orders.length; y: 94; text: "one line in todo.txt is one order" }
            Dim { visible: !root.orders.length; y: 120; text: "2026-12-24 10:00 call   puts a mark on the ring" }
        }

        Column {
            visible: Lyrics.here
            x: page.width - 616; y: 896
            width: 560
            spacing: 10
            Head { width: 560; title: "// words"; note: Lyrics.line ? "" : "music only" }
            M { visible: text; width: parent.width; topPadding: 2; wrapMode: Text.Wrap; maximumLineCount: 3; text: Lyrics.line; font { pixelSize: 24; bold: true } }
            Dim { visible: text; width: parent.width; text: Lyrics.next; font.pixelSize: 16 }
        }

        // ---------- below: every workspace, and the window in front in its bracket
        Item {
            id: map
            readonly property var teams: Windows.teams.slice(0, 9)
            readonly property int count: teams.reduce((n, team) => n + team.windows.length, 0)
            readonly property real shape: { const m = Hyprland.monitorFor(root.screen), r = m?.width ? Map.room(m) : { w: 16, h: 9 }; return r.w / r.h }
            readonly property real side: Math.min(212 * shape, (width - 20 * (teams.length - 1)) / Math.max(1, teams.length))
            property var hovered: null       // the window under the pointer
            x: 56; y: 1096
            width: song.x - 60 - x; height: 280
            Head {
                width: parent.width
                title: "// sectors"
                note: map.hovered ? Apps.of(map.hovered).name.toLowerCase() + (Apps.title(map.hovered) ? " · " + Apps.title(map.hovered) : "")
                    : !map.count ? "no window is open" : `${map.count} ${map.count === 1 ? "window" : "windows"} · click a window or a sector to go there`
            }
            Row {
                y: 38
                spacing: 20
                Repeater {
                    model: map.teams
                    Item {
                        id: sector
                        required property var modelData
                        required property int index
                        readonly property bool here: index === Windows.current
                        width: map.side; height: 30 + width / map.shape
                        M { id: mark; text: sector.modelData.mark; font { pixelSize: 17; bold: true } color: sector.here || over.containsMouse ? root.c.accText : root.c.fg }
                        Dim { anchors { left: mark.right; leftMargin: 10; baseline: mark.baseline } text: sector.modelData.name === sector.modelData.mark ? "" : sector.modelData.name; width: Math.min(implicitWidth, open.x - x - 8) }
                        Dim { id: open; anchors { right: parent.right; baseline: mark.baseline } text: sector.modelData.windows.length || "empty" }
                        Rectangle {
                            id: ground
                            y: 28
                            width: parent.width; height: width / map.shape
                            color: over.containsMouse ? root.c.lit : Look.light ? root.c.track : "#0a0a0a"
                            border { width: 1; color: over.containsMouse ? root.c.acc : sector.here ? root.c.muted : root.c.edge }
                            M { visible: !sector.modelData.windows.length; anchors { right: parent.right; rightMargin: 14; bottom: parent.bottom } text: sector.modelData.mark; color: Look.light ? root.c.line : root.c.edge; font { pixelSize: ground.height * 0.5; bold: true } }
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const s = sector.modelData; root.leave(); Windows.enter(s) } }
                            Repeater {
                                model: Map.arrange(sector.modelData.windows)
                                Rectangle {
                                    id: win
                                    required property var modelData
                                    readonly property var w: modelData[0]
                                    readonly property var at: modelData[1]
                                    readonly property bool front: w === Windows.front
                                    x: 4 + at[0] * (ground.width - 8) + 1; y: 4 + at[1] * (ground.height - 8) + 1
                                    z: front ? 1 : 0
                                    width: Math.max(24, at[2] * (ground.width - 8) - 2); height: Math.max(20, at[3] * (ground.height - 8) - 2)
                                    color: root.c.card
                                    border { width: near.containsMouse ? 2 : 1; color: near.containsMouse || front ? root.c.acc : w.lastIpcObject.floating ? root.c.fg : root.c.edge }
                                    WindowView {
                                        id: still
                                        readonly property size shape: hasContent ? sourceSize : Qt.size(16, 9)
                                        readonly property real fit: Math.min((win.width - 6) / shape.width, (win.height - 6) / shape.height)
                                        w: win.w
                                        capture: root.full && map.count <= 16
                                        anchors.centerIn: parent
                                        width: shape.width * fit; height: shape.height * fit
                                        layer { enabled: !win.front && hasContent; effect: MultiEffect { saturation: -1; brightness: Look.light ? 0.05 : -0.08 } }
                                    }
                                    Emblem { k: root.k; w: win.w; on: win.front; width: Math.min(still.hasContent ? 26 : 56, 0.7 * win.height, 0.7 * win.width); height: width
                                        x: still.hasContent ? 5 : (win.width - width) / 2; y: still.hasContent ? win.height - height - 5 : (win.height - height) / 2 }
                                    Bracket { visible: win.front; anchors { fill: parent; margins: -6 } ink: root.c.acc; arm: 16; thick: 3 }
                                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true
                                        onContainsMouseChanged: if (containsMouse) map.hovered = win.w; else if (map.hovered === win.w) map.hovered = null
                                        onClicked: { const to = win.w.address; root.leave(); Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${to}" })`) } }
                                }
                            }
                        }
                    }
                }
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
                model: [["← →", "another month"], ["esc", "close"]]
                Row {
                    id: hint
                    required property var modelData
                    spacing: 10
                    Key { k: root.k; size: 15; text: hint.modelData[0] }
                    Dim { anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[1] }
                }
            }
        }
    }
}
