import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: the whole card over the windows, with the lamp lit. The day is in the lamp, beside it what the desktop
// says in short: outside, to do and the workspaces on the left, what plays and the machine on the right.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var lent: Object.assign({}, t, { dark: c })
    readonly property var lit: Object.assign({}, t, { dark: Object.assign({}, t.dark, t.light, { muted: "#3a4037" }) })     // what lies on the lamp
    readonly property color ink: "#0a0a08"
    // On an upright screen the lamp stands between the blocks and not beside them.
    readonly property bool tall: screen.width < 1.2 * screen.height
    readonly property real unit: tall ? screen.width / 1500 : screen.height / 1440
    readonly property real wide: screen.width / unit
    readonly property var at: tall ? { left: wide / 2 - 576, right: wide / 2 + 24, top: 52, lamp: 1410, low: 2024, small: 548 }
        : { left: 56, right: wide - 608, top: 52, lamp: 720, low: 846, small: 538 }
    property real openedAt: Date.now()
    property bool full: false              // the many small bars come a frame after the rest, so that it opens at once
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: { Hyprland.refreshToplevels(); Updates.look() }

    screen: bar.screen
    color: "black"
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

    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 18; height: 26 }
    component Said: Mono { t: root.t; color: root.c.fg; font { pixelSize: 20; bold: true } height: 38 }
    component Ink: Mono { t: root.t; color: root.ink; height: 38; anchors.horizontalCenter: parent.horizontalCenter; font { pixelSize: 20; bold: true } }
    component Block: Box { t: root.t; c: root.c }
    component Cap: Key { t: root.t; ink: root.c.fg; size: 18; button: true }

    Item {
        id: page
        width: root.wide
        height: root.screen.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            if (!activeFocus) return;        // someone writes in a field
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space) Media.toggle();
            else if (event.key === Qt.Key_Left) month.turn--;
            else if (event.key === Qt.Key_Right) month.turn++;
            else if (event.key === Qt.Key_Home) month.turn = 0;
            else event.accepted = false;
        }

        Card { id: card; t: root.t; c: root.c; light: Look.light; width: parent.width; height: parent.height; centre: root.at.lamp; radius: root.tall ? 590 : Math.min(660, middle - 620); picture: root.t.dir + "art/lamp.jpg" }
        MouseArea { anchors.fill: parent; onPressed: page.forceActiveFocus() }      // a click beside a field leaves it
        Hours { t: root.t; c: root.c; width: parent.width }

        // ---- the day, in the lamp
        Item {
            x: card.middle - 420; y: card.centre - 720
            width: 840; height: 1440
            scale: card.radius / 660
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 122
                Repeater {
                    model: [Settings.hour(clock.date), ":", Qt.formatTime(clock.date, "mm")]
                    Anton { required property string modelData; t: root.t; text: modelData; color: root.ink; elide: Text.ElideNone; font { pixelSize: 260; letterSpacing: 4 } }
                }
                Anton { t: root.t; visible: text; leftPadding: 16; text: Settings.half(clock.date); color: root.ink; font.pixelSize: 90 }
            }
            Ink { y: 388; height: 44; text: Settings.date(clock.date, "dddd d MMMM").toLowerCase() + " · " + "日月火水木金土"[clock.date.getDay()] + "曜日"; font.pixelSize: 30 }
            Ink { y: 434; width: Math.min(implicitWidth, 820); text: Todo.next ? "next " + (Todo.next.time ? Settings.time(Todo.next.when) + " " : "") + Todo.next.what + " · in " + root.until(Todo.next.when) : "nothing planned" }
            Calendar { id: month; t: root.lit; y: 492; width: 840; row: 66; size: 22 }
            Ink { y: 952; width: Math.min(implicitWidth, 800); text: month.plan || month.name }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 1000
                spacing: 10
                Cap { ink: root.ink; text: "←"; onClicked: month.turn-- }
                Cap { ink: root.ink; text: "today"; on: month.turn === 0; onClicked: month.turn = 0 }
                Cap { ink: root.ink; text: "→"; onClicked: month.turn++ }
            }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 1060; width: 700; height: 2; color: root.ink }
            Ink { y: 1074; width: Math.min(implicitWidth, 700); text: (/^PRETTY_NAME="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux").toLowerCase() + " · " + kernel.text().trim() }
            Ink { y: 1110; text: "on for " + (root.minutes >= 60 ? Math.floor(root.minutes / 60) + " h " : "") + root.minutes % 60 + " min" + (Updates.state === "known" ? " · " + (Updates.list.length || "no") + " update" + (Updates.list.length === 1 ? "" : "s") : "") }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 1196
                Mono { t: root.t; text: Quickshell.env("USER") + "/index"; color: root.ink; font { pixelSize: 26; bold: true } }
                Rectangle { width: 17; height: 30; color: root.ink; Rectangle { x: 2; y: 24; width: 13; height: 4; color: root.t.dark.acc } }
            }
            Ink { y: 1240; text: "esc close · space play · ← → month"; font { pixelSize: 17; bold: false } }
        }

        // ---- outside
        Item {
            id: left
            Component.onCompleted: if (Look.motion !== "none") come.start()
            ParallelAnimation {
                id: come
                NumberAnimation { target: left; property: "x"; from: -200; to: 0; duration: 120; easing.type: Easing.OutQuad }
                NumberAnimation { target: right; property: "x"; from: 200; to: 0; duration: 120; easing.type: Easing.OutQuad }
            }
            Block {
                readonly property var now: Weather.now
                readonly property var sun: now ? [["sunrise", now.daily.sunrise[0]], ["sunset", now.daily.sunset[0]], ["sunrise", now.daily.sunrise[1]]].find(s => new Date(s[1]) > clock.date) : null
                id: sky
                x: root.at.left; y: root.at.top; height: 330
                z: 1        // the towns lie over what is under them
                head: "outside"
                Town {
                    id: town
                    x: open ? 0 : 520 - width
                    z: 2
                    t: Object.assign({}, root.t, { dark: root.c })
                    size: 18
                    width: open ? 520 : Math.min(340, named.advanceWidth + 4)
                    TextMetrics { id: named; font { family: root.t.fonts.mono; pixelSize: 18 } text: Weather.town || "set a town" }
                }
                Anton { t: root.t; y: 34; width: 520; height: 120; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 60; text: parent.parent.now ? Weather.name(parent.parent.now.current.weather_code) + "  " + Math.round(parent.parent.now.current.temperature_2m) + "°" : "no signal"; color: root.c.fg; font { pixelSize: 116; letterSpacing: 2 } }
                Said { y: 158; width: 520; text: sky.sun ? `${sky.sun[0]} ${Settings.time(new Date(sky.sun[1]))} · in ${root.until(new Date(sky.sun[1]))} · wind ${Math.round(sky.now.current.wind_speed_10m)} km/h` : Weather.place ? "it tries again every minute" : "with a town the weather is here" }
                // The next hours, and after them the next days: a castellation of the card again.
                Row {
                    y: 204
                    Repeater {
                        model: [...Weather.hours, ...Weather.days]
                        Rectangle {
                            id: then
                            required property var modelData
                            required property int index
                            readonly property bool day: index >= Weather.hours.length
                            width: 520 / (Weather.hours.length + Weather.days.length); height: 94
                            color: index % 2 ? root.c.cast : root.c.castOdd
                            Rectangle { visible: then.day && then.index === Weather.hours.length; width: 3; height: parent.height; color: root.c.muted }
                            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 4; height: 22; text: then.modelData.at; color: then.day ? root.c.accText : root.c.muted }
                            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 26; height: 28; text: then.modelData.warm; color: root.c.fg; font { pixelSize: 21; bold: true } }
                            Mono { t: root.t; y: 56; width: parent.width; height: 32; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop; wrapMode: Text.WordWrap; maximumLineCount: 2; lineHeight: 16; lineHeightMode: Text.FixedHeight; text: then.modelData.name; color: root.c.muted; font { pixelSize: 13; letterSpacing: -0.4 } }
                        }
                    }
                }
            }
            Block {
                x: root.at.left; y: root.at.top + 346; height: 432
                head: "to do"
                note: Todo.tasks.length ? Todo.tasks.length + " open" : ""
                Tasks { t: root.t; c: root.c; home: page; y: 34; width: 520 }
            }

            // ---- every workspace as a small screen, with its windows where they stand
            Block {
                id: spaces
                readonly property int count: Windows.teams.reduce((n, s) => n + s.windows.length, 0)
                x: root.at.left; y: root.at.low; height: root.at.small
                head: "workspaces"
                note: count ? count + (count === 1 ? " window" : " windows") : "all of them are empty"
                Grid {
                    y: 38
                    readonly property var teams: Windows.teams.slice(0, 12)
                    readonly property real wide: teams.length > 6 ? 162 : 252
                    id: screens
                    columns: teams.length > 6 ? 3 : 2
                    columnSpacing: 16; rowSpacing: 14
                    Repeater {
                        model: screens.teams
                        Item {
                            id: team
                            required property var modelData
                            required property int index
                            readonly property bool here: index === Windows.current
                            readonly property var screen: Hyprland.workspaces.values.find(s => Windows.idOf(s) === modelData.id)?.monitor ?? Hyprland.focusedMonitor
                            readonly property real across: (screen?.width ?? 2560) / (screen?.scale ?? 1)
                            readonly property real k: Math.min(screens.wide / across, 9 * screens.wide / 16 / ((screen?.height ?? 1440) / (screen?.scale ?? 1)))
                            width: screens.wide; height: 22 + 9 * width / 16
                            Rectangle {
                                width: parent.width; height: 22
                                color: team.here ? root.c.acc : over.containsMouse ? root.c.slab : root.c.tile
                                Mono { t: root.t; x: 8; height: 22; width: parent.width - 78; text: Windows.called(team.modelData); color: team.here ? "#0a0a08" : over.containsMouse ? root.c.onSlab : root.c.fg; font { pixelSize: 15; bold: true } }
                                Mono { t: root.t; anchors { right: parent.right; rightMargin: 8 } height: 22; text: team.modelData.windows.length ? team.modelData.windows.length + " open" : "empty"; color: team.here ? "#0a0a08" : over.containsMouse ? root.c.onSlab : root.c.stripText; font.pixelSize: 14 }
                            }
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const s = team.modelData; root.leave(); Windows.enter(s) } }
                            Rectangle { y: 22; width: parent.width; height: parent.height - 22; color: root.c.ghost }
                            Hatch { visible: !team.modelData.windows.length; anchors { fill: parent; topMargin: 22 } ink: root.c.line }
                            Repeater {
                                model: [...team.modelData.windows].reverse()
                                Rectangle {
                                    id: win
                                    required property var modelData
                                    readonly property var at: modelData.lastIpcObject
                                    readonly property bool on: modelData === Windows.front
                                    visible: !!at.at
                                    x: Math.max(0, ((at.at?.[0] ?? 0) - (team.screen?.x ?? 0)) * team.k) + 1
                                    y: 22 + Math.max(0, ((at.at?.[1] ?? 0) - (team.screen?.y ?? 0)) * team.k) + 1
                                    width: Math.max(26, (at.size?.[0] ?? 0) * team.k - 2); height: Math.max(22, (at.size?.[1] ?? 0) * team.k - 2)
                                    color: near.containsMouse ? root.c.slab : root.c.bg
                                    border { width: 2; color: on ? root.c.accText : root.c.lifted }
                                    Emblem { t: root.t; w: win.modelData; anchors.centerIn: parent; width: Math.min(44, 0.62 * parent.height, 0.62 * parent.width); height: width }
                                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: event => { if (event.button === Qt.MiddleButton) return Windows.close(win.modelData); root.leave(); Windows.go(win.modelData) } }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- what plays
        Item {
            id: right
            Block {
                id: song
                readonly property var player: Media.player
                x: root.at.right; y: root.at.top; height: 596
                head: player ? Media.playing ? "playing" : "paused" : "sound"
                note: Audio.speaker ? Audio.muted ? "muted" : "vol " + Audio.volume : "no speaker"
                Rectangle {
                    y: 38; width: 196; height: 196
                    color: root.c.ghost
                    border { width: 3; color: root.c.slab }
                    Image { id: sleeve; anchors { fill: parent; margins: 3 } source: Media.cover; sourceSize: Qt.size(400, 400); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    // no picture: the circle of the card
                    Repeater {
                        model: sleeve.status === Image.Ready ? [] : [[164, root.c.slab], [146, root.c.bg], [92, root.c.lifted], [30, root.c.bg]]
                        Rectangle { required property var modelData; anchors.centerIn: parent; width: modelData[0]; height: width; radius: width / 2; antialiasing: true; color: modelData[1] }
                    }
                }
                Anton { t: root.t; x: 216; y: 38; width: 304; height: 92; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 26; text: song.player ? Media.title : "silence"; color: root.c.fg; font { pixelSize: 80; letterSpacing: 1 } }
                Said { x: 216; y: 134; width: 304; height: 32; text: song.player ? Media.artist || "unknown artist" : "nothing is playing" }
                Small { x: 216; y: 166; width: 304; text: song.player ? Media.album : "play something and it shows here" }
                Row {
                    visible: !!song.player
                    x: 216; y: 202
                    spacing: -2
                    Cap { text: "back"; opacity: Media.canPrevious ? 1 : 0.45; onClicked: Media.previous() }
                    Cap { text: Media.playing ? "pause" : "play"; on: Media.playing; onClicked: Media.toggle() }
                    Cap { text: "next"; opacity: Media.canNext ? 1 : 0.45; onClicked: Media.next() }
                }
                Fader {
                    t: root.t
                    visible: !!song.player
                    y: 254; width: 520; height: 20
                    fixed: !song.player?.canSeek || !song.player?.lengthSupported
                    value: song.player?.lengthSupported && song.player.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0
                    onMoved: v => song.player.position = v * song.player.length
                }
                Said { y: 280; text: Media.time.replace(/\b0(\d:)/g, "$1") }
                // who can play
                Row {
                    anchors.right: parent.right
                    y: 284
                    spacing: -2
                    Repeater {
                        model: Mpris.players.values.length > 1 ? Mpris.players.values.slice(0, 3) : []
                        Key { required property var modelData; t: root.t; ink: root.c.fg; size: 16; button: true; text: Notifs.clean(modelData.identity, 12).toLowerCase(); on: modelData === song.player; onClicked: Media.chosen = modelData.dbusName }
                    }
                }
                // the words, as captions
                Item {
                    visible: Lyrics.here
                    y: 326
                    Key { t: root.t; y: 3; ink: root.c.fg; size: 16; text: "cc" }
                    Mono { t: root.t; x: 50; width: 470; height: 64; text: Lyrics.line || "[music]"; color: Lyrics.line ? root.c.fg : root.c.muted; wrapMode: Text.Wrap; maximumLineCount: 2; verticalAlignment: Text.AlignTop; lineHeight: 31; lineHeightMode: Text.FixedHeight; font { pixelSize: 22; bold: true } }
                    Small { x: 50; y: 66; width: 470; text: Lyrics.next }
                }
                // the last five seconds out of the speaker
                Row {
                    id: wave
                    height: Lyrics.here ? 86 : 180
                    y: 514 - height
                    spacing: 520 / 64 - 5
                    Repeater {
                        model: root.full ? 64 : 0
                        Rectangle { required property int index; anchors.bottom: parent.bottom; width: 5; height: 4 + (wave.height - 4) * Math.sqrt(Media.playing ? Media.wave[index] : 0); color: root.c.fg }
                    }
                }
                Small { y: 522; text: Media.playing ? "loudness, 5 seconds ago" : "no sound right now"; font.pixelSize: 16 }
                Small { y: 522; anchors.right: parent.right; text: Media.playing ? "now" : ""; font.pixelSize: 16 }
            }

            // ---- the machine, with the last two minutes behind each number
            Block {
                x: root.at.right; y: root.tall ? root.at.low : 664; height: root.tall ? root.at.small : 720
                head: "machine"
                note: "the last two minutes"
                Column {
                    y: 38
                    Repeater {
                        model: [
                            { name: "cpu", part: (Stats.cpu || 0) / 100, text: Math.round(Stats.cpu || 0) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                            { name: "gpu", part: Stats.gpu / 100, text: Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                            { name: "memory", part: Stats.memory / Stats.memoryAll, text: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory },
                            { name: "disk", part: Stats.disk / Stats.diskAll, text: String(Math.round(Stats.disk)), note: "of " + Math.round(Stats.diskAll) + " gb", past: null }].filter(row => !isNaN(row.part)).slice(0, root.tall ? 3 : 4)
                        Item {
                            id: meter
                            required property var modelData
                            width: 520; height: modelData.past ? 172 : 100
                            Said { height: 56; text: meter.modelData.name; font.pixelSize: 24 }
                            Row {
                                anchors.right: parent.right
                                spacing: 12
                                Anton { t: root.t; height: 56; verticalAlignment: Text.AlignVCenter; text: meter.modelData.text; color: root.c.fg; font.pixelSize: 50 }
                                Small { height: 56; visible: !!text; text: meter.modelData.note; font.pixelSize: 20 }
                            }
                            Rectangle { visible: !!meter.modelData.past; y: 60; width: 520; height: 92; color: root.c.ghost }
                            Row {
                                visible: !!meter.modelData.past
                                y: 60; height: 92
                                spacing: 2
                                Repeater {
                                    model: root.full && meter.modelData.past ? 60 : 0
                                    Rectangle {
                                        required property int index
                                        anchors.bottom: parent.bottom
                                        width: 522 / 60 - 2; height: 3 + 0.89 * Math.min(100, meter.modelData.past?.[index] ?? 0)
                                        color: index === 59 ? root.c.accText : root.c.fg
                                    }
                                }
                            }
                            Steps { visible: !meter.modelData.past; t: root.t; light: Look.light; y: 60; width: 520; height: 30; value: meter.modelData.part }
                        }
                    }
                }
            }
        }
    }
}
