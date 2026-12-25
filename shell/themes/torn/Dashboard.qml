import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: the tape over everything, torn in two rows with her eyes between them. Above, the day burnt into the
// wound, and the month and the workspaces on tape. Below, what plays in the wound, and the machine on tape. An upright
// screen has them one under the other.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var tape: Object.assign({}, t, { dark: Object.assign({}, c, { fg: c.onTape, muted: c.grey, card: c.tape, cast: 0 }) })
    readonly property var wound: Object.assign({}, t, { dark: Object.assign({}, c, { fg: c.ink, muted: c.dim, card: c.void, cast: light ? 0 : 3 }) })
    readonly property bool tall: screen.width < 1.2 * screen.height
    readonly property real unit: tall ? screen.width / 1400 : Math.min(screen.height / 1440, screen.width / 2200)
    readonly property real wide: screen.width / unit
    property real openedAt: Date.now()
    property bool full: false              // the many small bars come a frame after the rest, so that it opens at once
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: { Hyprland.refreshToplevels(); if (Look.motion !== "none") come.start() }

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

    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: os; path: "/etc/os-release"; blockLoading: true; printErrors: false }
    FileView { id: kernel; path: "/proc/sys/kernel/osrelease"; blockLoading: true; printErrors: false }
    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: clock; function onDateChanged() { up.reload() } }
    readonly property int minutes: Math.floor(parseFloat(up.text()) / 60) || 0

    function until(date) {
        const m = Math.round((date - clock.date) / 60000), h = Math.floor(m / 60);
        return h < 1 ? `${m} min` : h < 48 ? `${h} h ${String(m % 60).padStart(2, "0")}` : `${Math.round(h / 24)} days`;
    }

    component Burnt: Dot { t: root.t; height: 44; color: root.c.ink; cast: root.light ? 0 : 3; font.pixelSize: 32 }
    component Dim: Burnt { color: root.c.dim }
    component Word: Dot { t: root.t; height: 36; color: root.c.onTape }
    component Faint: Word { color: root.c.grey; font.pixelSize: 22 }
    component Cap: Key { t: root.t; ink: root.c.ink; back: root.c.void; size: 24; button: true }

    Item {
        id: page
        width: root.wide
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            if (!activeFocus) return;        // somebody writes a task or a town
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space) Media.toggle();
            else if (event.key === Qt.Key_Left) month.turn--;
            else if (event.key === Qt.Key_Right) month.turn++;
            else if (event.key === Qt.Key_Home) month.turn = 0;
            else event.accepted = false;
        }
        MouseArea { anchors.fill: parent; onClicked: page.forceActiveFocus() }
        ParallelAnimation {
            id: come
            NumberAnimation { target: above; property: "x"; from: 160; to: 0; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { target: below; property: "x"; from: -160; to: 0; duration: 120; easing.type: Easing.OutQuad }
        }

        // ---- her eyes, as far as they are open here
        Item {
            y: above.height
            width: parent.width; height: below.y - y
            clip: true
            Rectangle { anchors.fill: parent; color: root.light ? root.c.rim : "#000000" }
            Picture {
                y: 14
                width: Math.max(parent.width, (parent.height - 26) * 2560 / 242); height: width * 242 / 2560
                sourceSize: Qt.size(2560, 1440)
                sourceClipRect: Qt.rect(0, 580, 2560, 242)
                from: {
                    const own = Look.picture("torn"), all = [root.t.dir + (root.light ? "art/wall-light.jpg" : "art/wall.jpg")];
                    return own ? [root.light ? own.replace(/([^/]+)$/, "light/$1") : own, ...all] : all;
                }
            }
            Rip { t: root.t; dark: root.light; y: 1; width: parent.width; height: 12; row: 2; from: 300 }
            Rip { t: root.t; dark: root.light; y: parent.height - 13; width: parent.width; height: 12; row: 5; from: 1100 }
        }

        Item {
            id: above
            width: parent.width; height: root.tall ? 1164 : 590
            z: 1        // the towns lie over what is under them

            // ---- the day
            Counter { id: counter; x: 64; y: 10; t: root.t; size: 190; ink: root.c.ink; cut: root.c.cast; digits: [Settings.hour(clock.date), Qt.formatTime(clock.date, "mm")]; half: Settings.half(clock.date) }
            Item {
                id: day
                readonly property var now: Weather.now
                readonly property var sun: now ? [["sun", now.daily.sunrise[0]], ["dusk", now.daily.sunset[0]], ["sun", now.daily.sunrise[1]]].find(s => new Date(s[1]) > clock.date) : null
                x: counter.x + counter.width + 34; y: 16
                z: 1
                width: (root.tall ? root.wide - 72 : 1002) - x
                Burnt { width: parent.width; text: Settings.date(clock.date, "dddd").toLowerCase() + " " + "日月火水木金土"[clock.date.getDay()] + "曜日" }
                Burnt { y: 42; width: parent.width; text: Settings.date(clock.date, "d MMMM").toLowerCase() }
                Town {
                    id: town
                    y: 84
                    height: 42
                    t: root.wound
                    size: 32
                    family: root.t.fonts.display
                    ink: root.c.ink; faint: root.c.dim; ground: root.c.void; accent: open ? root.c.ink : root.c.dim
                    width: parent.width
                }
                Burnt { visible: !town.open; y: 126; width: parent.width; text: day.now ? Weather.name(day.now.current.weather_code) + " " + Math.round(day.now.current.temperature_2m) + "°" : Weather.place ? "no weather yet" : "for the weather" }
            }
            // The next hours, and after them the next days.
            Row {
                visible: Weather.hours.length > 0
                x: 72; y: 192
                Repeater {
                    model: [...Weather.hours, ...Weather.days]
                    Item {
                        id: then
                        required property var modelData
                        required property int index
                        width: (root.tall ? root.wide - 144 : 930) / (Weather.hours.length + Weather.days.length); height: 90
                        Rectangle { visible: then.index === Weather.hours.length; x: -12; y: 6; width: 3; height: 76; color: root.c.dim }
                        Row {
                            spacing: 8
                            Dim { height: 38; text: then.modelData.at; font.pixelSize: 24 }
                            Burnt { height: 38; text: then.modelData.warm }
                        }
                        Dim { y: 38; width: parent.width - 16; height: 46; verticalAlignment: Text.AlignTop; wrapMode: Text.WordWrap; maximumLineCount: 2; lineHeight: 22; lineHeightMode: Text.FixedHeight; text: then.modelData.name; font.pixelSize: 20 }
                    }
                }
            }
            Dim { x: 72; y: 281; height: 30; font.pixelSize: 22; text: day.sun ? `${day.sun[0]} ${Settings.time(new Date(day.sun[1]))}, in ${root.until(new Date(day.sun[1]))} · wind ${Math.round(day.now.current.wind_speed_10m)} km/h` : "" }
            Tasks { t: root.t; c: root.c; home: page; x: 72; y: 312; width: root.tall ? root.wide - 144 : 930; rows: 5.5 }

            // ---- the month, and every workspace as a small screen
            Slab {
                t: root.t; c: root.c
                x: root.tall ? 0 : 1040; y: root.tall ? 590 : 0
                width: parent.width - x; height: 574
                Column {
                    x: root.tall ? 56 : 40; y: 8
                    width: 640
                    Heading { t: root.tape; text: "month"; note: month.name; opens: month.turn !== 0; onClicked: month.turn = 0 }
                    Item { width: 1; height: 10 }
                    Calendar { id: month; t: root.tape; width: 644; row: 62; size: 32 }
                    Row {
                        spacing: 12
                        Cap { anchors.verticalCenter: parent.verticalCenter; ink: root.c.onTape; back: root.c.tape; text: "←"; onClicked: month.turn-- }
                        Cap { anchors.verticalCenter: parent.verticalCenter; ink: root.c.onTape; back: root.c.tape; text: "→"; onClicked: month.turn++ }
                        Faint { height: 44; width: 540; text: month.plan || "or the wheel: another month" }
                    }
                }
                Column {
                    x: root.tall ? 746 : 730; y: 8
                    width: parent.width - x - 44
                    Heading { id: spaces; readonly property int count: Windows.teams.reduce((n, s) => n + s.windows.length, 0); t: root.tape; text: "workspaces"; note: count ? count + (count === 1 ? " window" : " windows") : "nothing open" }
                    Item { width: 1; height: 10 }
                    Grid {
                        id: screens
                        readonly property var teams: Windows.teams.slice(0, 9)
                        readonly property int many: teams.length > 4 ? 3 : 2
                        readonly property real side: Math.min((parent.width - 18 * (many - 1)) / many, (many === 3 ? 120 : 196) * 16 / 9)
                        columns: many
                        columnSpacing: 18; rowSpacing: 14
                        Repeater {
                            model: screens.teams
                            Item {
                                id: team
                                required property var modelData
                                required property int index
                                readonly property bool here: index === Windows.current
                                readonly property var screen: Hyprland.workspaces.values.find(s => Windows.idOf(s) === modelData.id)?.monitor ?? Hyprland.focusedMonitor
                                readonly property real k: Math.min(width / ((screen?.width ?? 2560) / (screen?.scale ?? 1)), 9 * width / 16 / ((screen?.height ?? 1440) / (screen?.scale ?? 1)))
                                width: screens.side; height: 32 + 9 * width / 16
                                Rectangle { visible: team.here; x: 6; y: 6; width: parent.width; height: parent.height; color: root.c.hot }
                                Rectangle { anchors.fill: parent; color: team.here ? root.c.plate : over.containsMouse ? root.c.onTape : root.c.rim }
                                Word { x: 10; height: 30; width: parent.width - 20 - open.width; text: Windows.called(team.modelData); color: team.here || over.containsMouse ? root.c.onPlate : root.c.onTape }
                                Word { id: open; anchors { right: parent.right; rightMargin: 10 } height: 30; font.pixelSize: 20; text: team.modelData.windows.length || "empty"; color: team.here || over.containsMouse ? root.c.onPlate : root.c.onTape }
                                Rectangle { x: 3; y: 32; width: parent.width - 6; height: parent.height - 35; color: root.c.void }
                                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const s = team.modelData; root.leave(); Windows.enter(s) } }
                                Repeater {
                                    model: [...team.modelData.windows].reverse()
                                    Rectangle {
                                        id: win
                                        required property var modelData
                                        readonly property var at: modelData.lastIpcObject
                                        readonly property bool on: modelData === Windows.front
                                        visible: !!at.at
                                        x: 3 + Math.max(0, ((at.at?.[0] ?? 0) - (team.screen?.x ?? 0)) * team.k)
                                        y: 32 + Math.max(0, ((at.at?.[1] ?? 0) - (team.screen?.y ?? 0)) * team.k)
                                        width: Math.min(team.width - x - 3, Math.max(28, (at.size?.[0] ?? 0) * team.k)); height: Math.min(team.height - y - 3, Math.max(24, (at.size?.[1] ?? 0) * team.k))
                                        color: near.containsMouse ? root.c.rim : root.c.tape
                                        border { width: 2; color: on ? root.c.onTape : root.c.faint }
                                        Emblem { t: root.t; w: win.modelData; on: root.light; anchors.centerIn: parent; width: Math.min(48, 0.62 * parent.height, 0.62 * parent.width); height: width }
                                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: event => { if (event.button === Qt.MiddleButton) return Windows.close(win.modelData); root.leave(); Windows.go(win.modelData) } }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: below
            y: page.height - height
            width: parent.width; height: root.tall ? 1040 : 524

            // ---- the machine, with the last two minutes behind each number
            Slab {
                t: root.t; c: root.c
                y: 14
                width: root.tall ? parent.width : 1300; height: 510
                Grid {
                    x: 56; y: 8
                    columns: 2
                    columnSpacing: 48; rowSpacing: 6
                    Repeater {
                        id: machine
                        readonly property var rows: [
                            { name: "cpu", part: (Stats.cpu || 0) / 100, text: Math.round(Stats.cpu || 0) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                            { name: "gpu", part: Stats.gpu / 100, text: Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                            { name: "memory", part: Stats.memory / Stats.memoryAll, text: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory },
                            { name: "disk", part: Stats.disk / Stats.diskAll, text: String(Math.round(Stats.disk)), note: "of " + Math.round(Stats.diskAll) + " gb", past: null }].filter(row => !isNaN(row.part))
                        model: rows.length      // a number: a meter stays while its words change
                        Item {
                            id: meter
                            required property int index
                            readonly property var modelData: machine.rows[index] ?? machine.rows[0]
                            width: 570; height: 212
                            Faint { height: 68; text: meter.modelData.name; font.pixelSize: 32 }
                            Row {
                                anchors.right: parent.right
                                spacing: 14
                                Word { height: 68; text: meter.modelData.text; font.pixelSize: 64 }
                                Faint { height: 74; visible: !!text; text: meter.modelData.note; font.pixelSize: 24 }
                            }
                            Rectangle { visible: !!meter.modelData.past; y: 76; width: 570; height: 128; color: root.light ? "#c5beab" : "#151516" }
                            Row {
                                visible: !!meter.modelData.past
                                y: 76; height: 128
                                spacing: 2.5
                                Repeater {
                                    model: root.full && meter.modelData.past ? 60 : 0
                                    Rectangle {
                                        required property int index
                                        anchors.bottom: parent.bottom
                                        width: 7; height: 4 + 4 * Math.round(0.31 * Math.min(100, meter.modelData.past?.[index] ?? 0))
                                        color: index === 59 ? root.c.hot : root.c.onTape
                                    }
                                }
                            }
                            Cells { visible: !meter.modelData.past; y: 100; c: root.c; tape: true; count: 30; wide: 16; tall: 60; value: meter.modelData.part }
                        }
                    }
                }
                Faint { x: 56; y: 446; height: 48; width: 1190; text: (/^PRETTY_NAME="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux") + " · " + kernel.text().trim() + " · on for " + (root.minutes >= 60 ? Math.floor(root.minutes / 60) + " h " : "") + root.minutes % 60 + " min" + (Updates.state === "known" ? " · " + (Updates.list.length || "no") + " update" + (Updates.list.length === 1 ? "" : "s") : "") + " · the last two minutes" }
            }

            // ---- what plays
            Item {
                id: song
                readonly property var player: Media.player
                readonly property real side: sleeve.visible ? 296 : 0
                x: root.tall ? 72 : 1356; y: root.tall ? 526 : 0
                width: parent.width - x - 56; height: 524
                Rectangle { visible: sleeve.visible; x: 8; y: 48; width: 264; height: 264; color: root.light ? root.c.hot : "#000000" }
                Image { id: sleeve; visible: status === Image.Ready; y: 40; width: 264; height: 264; source: Media.cover; sourceSize: Qt.size(528, 528); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Column {
                    x: song.side; y: 28
                    width: parent.width - x
                    Dot { t: root.t; width: parent.width; height: 84; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 40; text: song.player ? Notifs.clean(Media.title, 80) : "silence"; color: root.c.ink; cast: 0; font.pixelSize: 72 }
                    Burnt { width: parent.width; text: song.player ? Media.artist || "unknown artist" : "nothing is playing" }
                    Dim { width: parent.width; text: song.player ? Media.album : "play something and it shows here" }
                    Item { width: 1; height: 14 }
                    Row {
                        visible: !!song.player
                        spacing: 14
                        Cap { text: "back"; opacity: Media.canPrevious ? 1 : 0.5; onClicked: Media.previous() }
                        Cap { text: Media.playing ? "pause" : "play"; on: true; onClicked: Media.toggle() }
                        Cap { text: "next"; opacity: Media.canNext ? 1 : 0.5; onClicked: Media.next() }
                    }
                }
                Row {
                    visible: !!song.player
                    y: 326
                    spacing: 24
                    Fader {
                        t: root.wound
                        width: song.width - 230; height: 44; pitch: 24
                        fixed: !song.player?.canSeek || !song.player?.lengthSupported
                        value: song.player?.lengthSupported && song.player.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0
                        onMoved: v => song.player.position = v * song.player.length
                    }
                    Burnt { text: Media.time.replace(/\b0(\d:)/g, "$1") }
                }
                // the line that is sung, and while only music plays the last five seconds out of the speaker
                Burnt { visible: !!Lyrics.line; y: 376; width: parent.width; height: 84; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 42; lineHeightMode: Text.FixedHeight; text: Lyrics.line }
                Row {
                    visible: !Lyrics.line
                    y: 378; height: 84
                    spacing: (parent.width - 64 * 12) / 63
                    Repeater {
                        model: root.full ? 64 : 0
                        Rectangle { required property int index; anchors.bottom: parent.bottom; width: 12; height: 4 + 4 * Math.round(20 * Math.sqrt(Media.playing ? Media.wave[index] : 0)); color: root.c.ink }
                    }
                }
                Row {
                    y: 468
                    spacing: 14
                    Dim { font.pixelSize: 22; text: Audio.speaker ? Audio.muted ? "muted" : "volume " + Audio.volume : "no speaker" }
                    Dim { font.pixelSize: 22; width: Math.min(implicitWidth, song.width - 480); text: Lyrics.line ? Lyrics.next && "·  then: " + Lyrics.next : Media.playing ? "·  how loud it was, the last 5 seconds" : "·  no sound right now" }
                    // who can play
                    Repeater {
                        model: Mpris.players.values.length > 1 ? Mpris.players.values.slice(0, 3) : []
                        Cap { required property var modelData; size: 20; anchors.verticalCenter: parent.verticalCenter; text: Notifs.clean(modelData.identity, 14); on: modelData === song.player; onClicked: Media.chosen = modelData.dbusName }
                    }
                }
            }
        }
    }
}
