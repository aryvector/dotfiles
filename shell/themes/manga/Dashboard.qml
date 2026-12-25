import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "gfx.js" as Gfx
import "pages.js" as Pages
import "skin.js" as Skin

// The dashboard: one page of action. The song is the splash in the middle and the other panels are cut around it, the day in
// spot colour, the machine in ink, the month with a balloon, and every workspace as a page with its windows on it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // the bar has the same
    readonly property var player: Media.player
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    function go(space, w) {
        leave();
        if (w) Windows.go(w);
        else Windows.enter(space);
    }
    Component.onCompleted: { Hyprland.refreshToplevels(); Updates.look(); if (Look.motion !== "none") come.start() }

    screen: bar.screen
    color: s.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 72 * unit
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

    // The cuts between the panels: the upper row leans like the page of the desktop, the gutter under it climbs to the right.
    readonly property var cuts: ({
        day: [[40, 88], [600, 88], [479, 803], [40, 812]],
        song: [[618, 88], [1760, 88], [1642, 780], [496, 803]],
        machine: [[1778, 88], [2520, 88], [2520, 762], [1661, 779]],
        month: [[40, 828], [1112, 807], [1170, 1400], [40, 1400]],
        pages: [[1130, 806], [2520, 778], [2520, 1400], [1188, 1400]]
    })

    // Half a pixel aside: five units then end on whole pixels.
    component Cut: Poly { x: 0.5; y: 0.5; stroke: root.s.fg; thick: 5 }

    Item {
        id: sheet
        x: (root.width - width * scale) / 2
        y: (root.screen.height - height * scale) / 2 - root.margins.top
        width: 2560; height: 1440
        scale: Math.min(root.unit, root.width / 2560)
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space && root.player?.canTogglePlaying) root.player.togglePlaying();
            else if (event.key === Qt.Key_Left) month.turn--;
            else if (event.key === Qt.Key_Right) month.turn++;
            else if (event.key === Qt.Key_Home) month.turn = 0;
            else if (event.text === "+") jobs.add();
            else event.accepted = false;
        }
        ParallelAnimation {
            id: come
            NumberAnimation { target: upper; property: "x"; from: 120; to: 0; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { target: lower; property: "x"; from: -120; to: 0; duration: 120; easing.type: Easing.OutQuad }
        }

        Item {
            id: upper
            width: parent.width; height: 820

            // ---- the splash: what plays, with every line of the page running into it
            Item {
                x: 496; y: 88
                width: 1264; height: 716
                clip: true
                Rectangle { anchors.fill: parent; color: root.player ? root.s.card : root.s.black }
                Lines { visible: !!root.player || figure.status !== Image.Ready; x: -118; y: -40; width: 1500; height: 760; path: Gfx.focus; box: Qt.size(1000, 400); ink: root.player ? root.s.fg : root.s.print; opacity: 0.9 }
                // Silence: she is the one who says so. Somebody's picture, see wallpapers/others/README.md.
                Image {
                    id: figure
                    visible: !root.player && status === Image.Ready
                    x: -110; y: -44
                    width: 1720; height: 922
                    source: Look.picture("manga")
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 1720
                    layer { enabled: figure.visible; effect: MultiEffect { colorization: 1; colorizationColor: root.s.print } }
                }
            }
            Inked { visible: !root.player; x: figure.status === Image.Ready ? 560 : 800; y: figure.status === Image.Ready ? 640 : 420; s: root.s; size: figure.status === Image.Ready ? 118 : 200; edge: 12; ink: root.s.black; fill: root.s.acc; text: "シーン" }
            Balloon {
                visible: !root.player
                x: 620; y: 134
                width: 400; height: 190
                s: root.s
                tip: figure.status === Image.Ready ? Qt.point(470, 272) : Qt.point(330, 250)
                Column {
                    anchors.centerIn: parent
                    Serif { anchors.horizontalCenter: parent.horizontalCenter; s: root.s; color: root.s.black; font.pixelSize: 34; text: "Not a sound." }
                    Mono { anchors.horizontalCenter: parent.horizontalCenter; s: root.s; color: root.s.black; font.pixelSize: 16; text: "start something to hear it" }
                }
            }
            Item {
                id: song
                visible: !!root.player
                // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
                readonly property string cover: /^(file:|data:image\/)/.test(root.player?.trackArtUrl ?? "") ? root.player.trackArtUrl : ""
                // the last five seconds out of the speaker, as a skyline in ink
                Row {
                    x: 508
                    y: 800 - height
                    height: 150
                    spacing: 5
                    Repeater {
                        model: 64
                        Rectangle {
                            required property int index
                            anchors.bottom: parent.bottom
                            width: 13; height: 24 + 120 * Math.sqrt(Media.playing ? Media.wave[index] : 0)
                            color: index === 63 && Media.playing ? root.s.acc : root.s.fg
                        }
                    }
                }
                Item {
                    x: 706; y: 170
                    width: 370; height: 370
                    rotation: -6
                    Rectangle { x: 18; y: 18; width: parent.width; height: parent.height; antialiasing: true; color: root.s.acc; border { width: 5; color: root.s.black } }
                    Rectangle { anchors.fill: parent; antialiasing: true; color: root.s.paper; border { width: 5; color: root.s.black } }
                    // Without a cover a record.
                    Item {
                        visible: sleeve.status !== Image.Ready
                        anchors { fill: parent; margins: 14 }
                        clip: true
                        Dots { anchors.fill: parent; grow: true; most: 5; ink: root.s.black }
                        Rectangle { anchors.centerIn: parent; width: 306; height: 306; radius: 153; color: root.s.black; border { width: 6; color: root.s.paper } }
                        Repeater { model: 4; Rectangle { required property int index; anchors.centerIn: parent; width: 270 - 34 * index; height: width; radius: width / 2; color: "transparent"; border { width: 2; color: "#4a4a4a" } } }
                        Rectangle { anchors.centerIn: parent; width: 120; height: 120; radius: 60; color: root.s.acc; Dela { anchors.centerIn: parent; s: root.s; color: root.s.black; font.pixelSize: 60; text: "♪" } }
                    }
                    Image { id: sleeve; visible: status === Image.Ready; anchors { fill: parent; margins: 14 } source: song.cover; sourceSize: Qt.size(700, 700); fillMode: Image.PreserveAspectCrop; asynchronous: true; antialiasing: true }
                }
                Tag { x: 1106; y: 176; s: root.s; spot: true; text: !Media.playing ? "paused" : Audio.muted ? "now playing · muted" : "now playing · volume " + Audio.volume }
                Rectangle {
                    id: slab
                    x: 1106; y: 204
                    width: 556; height: name.height + 48
                    color: root.s.fg
                    Dela {
                        id: name
                        x: 24; y: 24
                        width: parent.width - 48
                        s: root.s
                        color: root.s.bg
                        wrapMode: Text.Wrap
                        maximumLineCount: text.length > 45 ? 3 : 2
                        elide: Text.ElideRight
                        lineHeight: 0.8
                        // As large as the lines allow.
                        font.pixelSize: Math.max(33, Math.min(76, 1250 / text.length))
                        text: Notifs.clean(Media.title, 90)
                    }
                }
                Rectangle {
                    id: who
                    anchors { top: slab.bottom; topMargin: -4 }
                    x: 1106
                    width: Math.min(530, Math.max(by.implicitWidth, from.implicitWidth) + 48); height: from.text ? 84 : 56
                    color: root.s.bg
                    border { width: 4; color: root.s.fg }
                    Serif { id: by; x: 24; y: 10; width: parent.width - 48; s: root.s; font.pixelSize: 26; text: Notifs.clean(root.player?.trackArtist ?? "", 90) || "unknown artist" }
                    Mono { id: from; x: 24; y: 48; width: parent.width - 48; s: root.s; color: root.s.muted; font.pixelSize: 16; text: Notifs.clean(root.player?.trackAlbum ?? "", 90) }
                }
                Row {
                    x: 1106; y: 480
                    spacing: 14
                    Repeater {
                        model: [["previous", root.player?.canGoPrevious], [Media.playing ? "pause" : "play", root.player?.canTogglePlaying], ["next", root.player?.canGoNext]]
                        MouseArea {
                            id: press
                            required property var modelData
                            required property int index
                            readonly property bool main: index === 1
                            anchors.verticalCenter: parent.verticalCenter
                            width: main ? 190 : 76; height: main ? 100 : 60
                            enabled: !!modelData[1]
                            hoverEnabled: true
                            onClicked: modelData[0] === "previous" ? root.player.previous() : modelData[0] === "next" ? root.player.next() : root.player.togglePlaying()
                            Lines { visible: press.main; anchors { fill: parent; margins: -10 } path: Gfx.shout; box: Qt.size(600, 300); ink: root.s.black }
                            Lines { visible: press.main; anchors.fill: parent; path: Gfx.shout; box: Qt.size(600, 300); ink: press.containsMouse ? root.s.paper : root.s.acc }
                            Rectangle { visible: !press.main; anchors.fill: parent; color: press.containsMouse ? root.s.acc : root.s.bg; border { width: 4; color: root.s.fg } }
                            Glyph { anchors.centerIn: parent; name: press.modelData[0]; full: true; ink: !press.enabled ? root.s.muted : press.main || press.containsMouse ? root.s.black : root.s.fg; width: 34; height: 34 }
                        }
                    }
                }
                Rectangle {
                    visible: root.player?.lengthSupported ?? false
                    x: 706; y: 594
                    width: 956; height: 52
                    color: root.s.bg
                    border { width: 4; color: root.s.fg }
                    Rectangle {
                        id: line
                        x: 18; anchors.verticalCenter: parent.verticalCenter
                        width: 730; height: 20
                        color: "transparent"
                        border { width: 3; color: root.s.fg }
                        Rectangle { x: 3; y: 3; height: 14; width: (parent.width - 6) * (root.player?.length > 0 ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0); color: root.s.acc }
                        MouseArea {
                            anchors { fill: parent; margins: -14 }
                            enabled: root.player?.canSeek ?? false
                            function go(x) { root.player.position = root.player.length * Math.max(0, Math.min(1, (x - 14) / line.width)) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                        }
                    }
                    Mono { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } s: root.s; font { pixelSize: 19; bold: true } text: Media.time }
                }
                // the words
                Item {
                    visible: Lyrics.here
                    x: 706; y: 662
                    width: 916; height: 106
                    Rectangle { x: 10; y: 10; width: parent.width; height: parent.height; color: root.s.acc }
                    Rectangle { anchors.fill: parent; color: root.s.paper; border { width: 4; color: root.s.black } }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 24
                        width: parent.width - 48
                        spacing: 12
                        Dela { width: parent.width; s: root.s; color: root.s.black; elide: Text.ElideRight; font.pixelSize: Math.max(22, Math.min(38, 1150 / text.length)); text: Lyrics.line || "♪" }
                        Serif { visible: Lyrics.line && text; width: parent.width; s: root.s; color: root.t.light.muted; font.pixelSize: 22; text: Lyrics.next }
                    }
                }
                // who can play
                Row {
                    visible: Mpris.players.values.length > 1
                    x: 1732 - width; y: 108
                    spacing: 10
                    Repeater {
                        model: Mpris.players.values.slice(0, 4)
                        Rectangle {
                            required property var modelData
                            width: pick.width; height: pick.height
                            color: root.s.bg
                            Key { id: pick; s: root.s; button: true; on: parent.modelData === root.player; text: Notifs.clean(parent.modelData.identity, 14).toLowerCase(); onClicked: Media.chosen = parent.modelData.dbusName }
                        }
                    }
                }
            }
            // what sticks out of the splash
            Poly { fill: root.s.bg; points: [[490, 84], [618, 84], [618, 88], [496, 803], [490, 820]] }
            Poly { fill: root.s.bg; points: [[1760, 84], [1766, 84], [1766, 810], [490, 810], [496, 803], [1642, 780]] }

            Cut { points: root.cuts.song }

            // ---- the day
            Cut { fill: root.s.spot; points: root.cuts.day }
            Item {
                x: 40; y: 440
                width: 520; height: 364
                clip: true
                Dots { width: 440; height: 364; grow: true; most: 4.4; ink: root.s.black; opacity: 0.55; transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.17, 0, 61, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) } }
            }
            Dela { x: 76; y: 128; s: root.s; color: root.s.black; font.pixelSize: 54; text: clock.date.getMonth() + 1 + "月" }
            Dela { x: 70; y: 196; s: root.s; color: root.s.black; font.pixelSize: 210; text: clock.date.getDate() }
            Dela { x: 76; y: 424; s: root.s; color: root.s.black; font.pixelSize: 56; text: "日月火水木金土"[clock.date.getDay()] + "曜日" }
            Tag { x: 40; y: 88; s: root.s; text: Settings.date(clock.date, "dddd d MMMM").toLowerCase() + " · week " + month.thisWeek }
            Rectangle {
                id: sky
                readonly property var now: Weather.now?.current ?? null
                x: 64; y: 776 - height
                width: 396; height: outside.height + 30
                color: root.s.black
                border { width: 4; color: root.s.white }
                Column {
                    id: outside
                    x: 20; y: 14
                    width: parent.width - 40
                    spacing: 8
                    Mono { width: parent.width; s: root.s; color: "#a9a79f"; font.pixelSize: 16; text: "// outside" + (sky.now && Weather.town ? " · " + Weather.town.toLowerCase() : "") }
                    Serif {
                        width: parent.width
                        s: root.s
                        color: root.s.white
                        font.pixelSize: 25
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        textFormat: Text.StyledText
                        text: {
                            const spot = text => `<font color="${root.t.dark.acc}">${text}</font>`;
                            if (!sky.now) return Weather.place ? "No weather yet. Trying again." : "No town yet.";
                            const sun = Weather.text.match(/(sunrise|sunset) (.+)$/);
                            return `${spot(Math.round(sky.now.temperature_2m) + "°")} and ${Weather.name(sky.now.weather_code)}, wind ${Math.round(sky.now.wind_speed_10m)} km/h.` + (sun ? ` The ${sun[1]} is at ${spot(sun[2])}.` : "");
                        }
                    }
                    Town { visible: !Weather.place; width: parent.width; z: 2; up: true; t: root.t; ink: root.s.white; faint: "#a9a79f"; accent: root.t.dark.acc }
                    // the next hours, and under the line the next days
                    Repeater {
                        model: sky.now ? [Weather.hours, Weather.days] : []
                        Column {
                            id: strip
                            required property var modelData
                            required property int index
                            visible: modelData.length > 0
                            width: outside.width
                            topPadding: 2
                            spacing: 6
                            Rectangle { width: parent.width; height: 2; color: "#4a4a48" }
                            Row {
                                Repeater {
                                    model: strip.modelData
                                    Column {
                                        required property var modelData
                                        width: outside.width / strip.modelData.length
                                        Mono { s: root.s; color: "#a9a79f"; font.pixelSize: 16; text: modelData.at }
                                        Mono { s: root.s; color: root.s.white; font { pixelSize: 18; bold: true } text: modelData.warm }
                                        Mono { visible: strip.index === 1; s: root.s; color: "#a9a79f"; font.pixelSize: 16; text: modelData.cold ?? "" }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- the machine: a number, and the last two minutes of it as a skyline
            Cut { fill: root.s.card; points: root.cuts.machine }
            Repeater {
                id: machine
                readonly property var rows: [
                    { name: "cpu", part: Stats.cpu / 100, big: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                    { name: "gpu", part: Stats.gpu / 100, big: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                    { name: "memory", part: Stats.memory / Stats.memoryAll, big: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory },
                    { name: "disk", part: Stats.disk / Stats.diskAll, big: Math.round(Stats.disk), note: "of " + Math.round(Stats.diskAll) + " gb", past: null }]
                model: rows.length      // a number: a meter stays while its words change
                Item {
                    id: meter
                    readonly property var modelData: machine.rows[index] ?? machine.rows[0]
                    required property int index
                    readonly property bool hot: modelData.part >= 0.8
                    readonly property real high: 88
                    x: 1802 - 0.17 * (y - 88); y: 130 + 128 * index
                    width: 2488 - x; height: 118
                    Mono { y: 6; s: root.s; font { pixelSize: 17; bold: true } text: meter.modelData.name }
                    Mono { x: 236 - width; y: 6; s: root.s; color: root.s.muted; font.pixelSize: 17; text: meter.modelData.note }
                    Dela { y: 44; s: root.s; font.pixelSize: 62; color: meter.hot ? root.s.accText : root.s.fg; text: meter.modelData.big }
                    // a skyline, or how full it is
                    Item {
                        id: town
                        x: 262; y: 16
                        width: parent.width - x; height: 92
                        Dots { visible: !!meter.modelData.past; anchors.fill: parent; ink: root.s.line; most: 2.2 }
                        Poly {
                            visible: !!meter.modelData.past
                            fill: meter.hot ? root.s.acc : root.s.fg
                            points: {
                                const past = meter.modelData.past;
                                if (!past) return [];
                                const step = town.width / 60, out = [[0, town.height]];
                                past.forEach((v, i) => { const y = town.height - 3 - 0.89 * Math.max(0, Math.min(100, v)); out.push([i * step, y], [(i + 1) * step, y]) });
                                return [...out, [town.width, town.height]];
                            }
                        }
                        Rectangle {
                            visible: !meter.modelData.past
                            y: 26; width: parent.width; height: 46
                            color: "transparent"
                            border { width: 4; color: root.s.fg }
                            Dots { x: 4; y: 4; width: parent.width - 8; height: 38; ink: root.s.line; most: 2.2 }
                            Rectangle { x: 4; y: 4; width: (parent.width - 8) * Math.max(0, Math.min(1, meter.modelData.part || 0)); height: 38; color: meter.hot ? root.s.acc : root.s.fg }
                        }
                    }
                }
            }
            Column {
                x: 1698; y: 652
                width: 2488 - x
                spacing: 8
                Rectangle { width: parent.width; height: 3; color: root.s.fg }
                Repeater {
                    model: [["system", (/^PRETTY_NAME="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux").toLowerCase() + " · kernel " + kernel.text().trim()],
                            ["up", (root.minutes >= 60 ? Math.floor(root.minutes / 60) + " h " : "") + root.minutes % 60 + " min" + (Updates.state === "known" ? " · " + (Updates.list.length || "no") + (Updates.list.length === 1 ? " update" : " updates") + " waiting" : "")],
                            ["net", Net.online ? "↓ " + Net.rate + " mb/s" : "off"]]
                    Item {
                        required property var modelData
                        width: parent.width; height: 22
                        Mono { s: root.s; font { pixelSize: 17; bold: true } text: parent.modelData[0] }
                        Mono { x: 92; width: parent.width - x; s: root.s; color: root.s.muted; font.pixelSize: 17; text: parent.modelData[1] }
                    }
                }
            }
            Tag { x: 1778; y: 88; s: root.s; text: "machine · the last two minutes" }
        }
        Item {
            id: lower
            width: parent.width; height: parent.height

            // ---- the month
            Cut { fill: root.s.card; points: root.cuts.month }
            Month { id: month; x: 66; y: 884; width: 546; s: root.s; row: 61; size: 23 }
            Mono { x: 76; y: 1334; width: 530; height: 44; verticalAlignment: Text.AlignVCenter; s: root.s; color: month.plan ? root.s.fg : root.s.muted; font.pixelSize: 17; text: month.plan || (month.turn ? "home: back to this month" : "← → or the wheel: another month") }
            Tag { x: 40; y: 828; s: root.s; text: month.name }
            Row {
                x: 612 - width; y: 844
                spacing: 8
                Repeater { model: [["‹", -1], ["›", 1]]; Key { required property var modelData; s: root.s; button: true; size: 20; width: 44; text: modelData[0]; onClicked: month.turn += modelData[1] } }
            }

            // ---- what is planned: the next thing is said, the list is there to work with
            Jobs { id: jobs; x: 704; y: 1026; width: 408; height: 368; s: root.s; onDone: sheet.forceActiveFocus() }
            Balloon {
                id: next
                // Its tail comes from the week of the day it talks about.
                readonly property int cell: Todo.next ? Array.from({ length: 42 }, (_, i) => month.date(i).toDateString()).indexOf(Todo.next.when.toDateString()) : -1
                x: 650; y: 776
                width: 470; height: 232
                s: root.s
                tip: Qt.point(month.x + month.width + 4 - x, month.y + (cell < 0 ? 0.5 : 1.5 + Math.floor(cell / 7)) * month.row - y)
                from: Qt.point(0, Math.max(90, Math.min(190, tip.y)))
                Column {
                    anchors.centerIn: parent
                    width: 340
                    spacing: 6
                    Mono { anchors.horizontalCenter: parent.horizontalCenter; s: root.s; color: root.s.black; font { pixelSize: 16; bold: true } text: "// next up" }
                    Serif { width: parent.width; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.black; font.pixelSize: 30; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.9; text: Todo.next?.what ?? "Nothing has a date." }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: date.implicitWidth + 16; height: 36
                        color: Todo.next ? root.t.dark.acc : "transparent"
                        Serif {
                            id: date
                            x: 8
                            s: root.s
                            color: root.s.black
                            font.pixelSize: 26
                            text: {
                                if (!Todo.next) return "The page is yours.";
                                const day = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()), days = Math.round((day(Todo.next.when) - day(clock.date)) / 86400000);
                                return (days === 0 ? "today" : days === 1 ? "tomorrow" : Settings.date(Todo.next.when, "ddd d MMM") + ", in " + days + " days") + (Todo.next.time ? " at " + Settings.time(Todo.next.when) : "");
                            }
                        }
                    }
                }
            }

            // ---- every workspace is a page, the one we are on in large
            Cut { fill: root.s.card; points: root.cuts.pages }
            Item {
                id: pages
                readonly property int here: Math.max(0, Windows.current)
                readonly property int panels: Windows.teams.reduce((n, team) => n + team.windows.length, 0)
                readonly property int others: Math.min(8, Windows.teams.length - 1)
                readonly property real large: 760
                readonly property real room: width - large - 32
                // The number of columns that shows the small ones largest.
                readonly property var small: [1, 2, 3].map(columns => ({ columns, wide: Math.min((room - 20 * (columns - 1)) / columns, ((large * 9 / 16 + 58) / Math.ceil(others / columns) - 58) * 16 / 9) }))
                    .reduce((best, one) => one.wide > best.wide ? one : best)
                x: 1204; y: 874
                width: 1284; height: 470
                Repeater {
                    model: Windows.teams.slice(0, 9)
                    Item {
                        id: leaf
                        required property var modelData
                        required property int index
                        readonly property bool current: index === pages.here
                        readonly property int place: index - (index > pages.here ? 1 : 0)
                        readonly property int count: modelData.windows.length
                        readonly property var cells: Pages.lay(modelData.windows, Hyprland.focusedMonitor, width - 36, sheetOf.height - 36, 14, 0)
                        x: current ? 0 : pages.large + 32 + (place % pages.small.columns) * (width + 20)
                        y: current ? 0 : Math.floor(place / pages.small.columns) * (height + 16)
                        width: current ? pages.large : pages.small.wide
                        height: 42 + width * 9 / 16
                        Dela { id: mark; y: 4; s: root.s; font.pixelSize: leaf.current ? 32 : 26; text: leaf.modelData.mark }
                        Mono { anchors { left: mark.right; leftMargin: 10; right: tally.left; rightMargin: 10 } y: leaf.current ? 10 : 6; s: root.s; font { pixelSize: 17; bold: true } text: leaf.modelData.name !== leaf.modelData.mark ? leaf.modelData.name : "" }
                        Rectangle { visible: leaf.current; anchors { fill: tally; leftMargin: -10; rightMargin: -10; topMargin: -4; bottomMargin: -4 } color: root.s.acc }
                        Mono { id: tally; anchors { right: parent.right; rightMargin: leaf.current ? 10 : 0 } y: 8; s: root.s; color: leaf.current ? root.s.black : root.s.muted; font { pixelSize: 16; bold: leaf.current } text: leaf.current ? "you are here" : leaf.count ? "" : "empty" }
                        Item {
                            id: sheetOf
                            y: 42
                            width: parent.width; height: parent.height - 42
                            Poly {
                                readonly property real edge: leaf.current ? 3 : 1.5
                                points: [[edge, edge], [parent.width - edge, edge], [parent.width - edge, parent.height - edge], [edge, parent.height - edge]]
                                fill: over.containsMouse ? root.s.ghost : root.s.bg
                                stroke: over.containsMouse ? root.s.accText : leaf.count || leaf.current ? root.s.fg : root.s.muted
                                thick: 2 * edge
                                dashed: !leaf.count && !leaf.current
                            }
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.go(leaf.modelData) }
                            Serif { visible: !leaf.count && leaf.width > 220; anchors.centerIn: parent; s: root.s; color: root.s.muted; font.pixelSize: leaf.current ? 30 : 20; text: leaf.current ? "Nothing drawn here yet." : "a blank page" }
                            Repeater {
                                model: leaf.cells
                                Item {
                                    id: panel
                                    required property var modelData
                                    readonly property var w: modelData.window
                                    readonly property color ink: near.containsMouse ? root.s.accText : w === Windows.front ? root.s.accText : root.s.fg
                                    x: 14 + modelData.x; y: 14 + modelData.y
                                    width: modelData.w; height: modelData.h
                                    Rectangle { visible: !!panel.w.lastIpcObject.floating; x: leaf.current ? 8 : 5; y: x; width: parent.width; height: parent.height; color: root.s.acc }
                                    Rectangle { anchors.fill: parent; color: root.s.card }
                                    // One still for each.
                                    WindowView { id: still; anchors.fill: parent; w: panel.w; capture: pages.panels <= 16; layer { enabled: still.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) } }
                                    Rectangle { anchors.fill: parent; color: "transparent"; border { width: leaf.current ? 4 : 3; color: panel.ink } }
                                    Sticker { visible: !still.hasContent; anchors.centerIn: parent; s: root.s; w: panel.w; width: 0.6 * Math.min(parent.width, parent.height); height: width }
                                    Rectangle {
                                        visible: leaf.current && panel.width > 90
                                        x: 0; y: parent.height - height
                                        width: Math.min(parent.width, label.implicitWidth + 60); height: 36
                                        color: near.containsMouse ? root.s.acc : root.s.bg
                                        border { width: 4; color: panel.ink }
                                        Sticker { x: 9; anchors.verticalCenter: parent.verticalCenter; s: root.s; w: panel.w; width: 26; height: 26 }
                                        Mono { id: label; x: 44; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - 54); s: root.s; color: near.containsMouse ? root.s.black : root.s.fg; font { pixelSize: 16; bold: true } text: Apps.of(panel.w).name.toLowerCase() }
                                    }
                                    Sticker { visible: still.hasContent && !leaf.current; anchors { right: parent.right; bottom: parent.bottom; margins: 6 } s: root.s; w: panel.w; width: Math.min(34, 0.5 * parent.width, 0.5 * parent.height); height: width }
                                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: root.go(leaf.modelData, panel.w) }
                                }
                            }
                        }
                    }
                }
                Serif { visible: !pages.others; x: pages.large + 60; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.muted; font.pixelSize: 30; text: "There is no other page." }
            }
            Tag { x: 1130; y: 806; s: root.s; text: "pages · " + (pages.panels === 1 ? "1 panel" : (pages.panels || "no") + " panels") + " on " + (Windows.teams.length === 1 ? "one page" : Windows.teams.length + " pages") }
        }

        Mono {
            x: 40; y: 1409; height: 22
            s: root.s
            color: root.s.muted
            font { pixelSize: 16; letterSpacing: 0.96 }
            text: "esc close · " + (root.player ? "space " + (Media.playing ? "pause" : "play") + " · " : "") + "← → another month · + something new to do · click a page or a panel to go there"
        }
    }
}
