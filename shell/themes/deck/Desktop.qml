import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "due.js" as Due

// The control room on a screen without windows. With a window there only the grey feed is left, the rulers
// along the edges (Work.qml) and the strips above the windows (Frames.qml); nothing in it runs.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: feed.settled
    // The launcher and the settings stand before the grey feed alone.
    readonly property bool calm: Command.open && Hyprland.focusedMonitor?.name === modelData.name

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    // Not the background: a wallpaper program may be there, in front of us.
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: c.bg

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    // The load of the last minute, a value every two seconds while the desktop shows.
    property var cpuPast: Array(30).fill(0)
    Connections {
        target: Stats
        enabled: root.shown
        function onLastChanged() {
            root.cpuPast = [...root.cpuPast.slice(1), Stats.cpu || 0];
        }
    }
    readonly property string trouble: Stats.cpuHeat >= 90 ? "cpu is hot" : Stats.gpuHeat >= 90 ? "gpu is hot" : Stats.memory > 0.93 * Stats.memoryAll ? "memory is full" : ""

    readonly property var launchers: ["steam", "heroic", "lutris", "faugus"].map(name => [name, Games.counts[name] ?? 0])
    // Read once: the time since then is known without it.
    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true }
    readonly property real booted: Date.now() - 1000 * parseFloat(uptime.text())
    readonly property string up: {
        const minutes = Math.max(0, Math.floor((clock.date - booted) / 60000)), d = Math.floor(minutes / 1440), h = Math.floor(minutes / 60) % 24;
        return "up " + (d ? `${d} d ${h} h` : h ? `${h} h` : `${minutes} min`);
    }
    readonly property var commands: ({ faugus: "faugus-launcher" })

    function until(task) { return Due.until(task, clock.date, Settings.date, Settings.time) }
    readonly property int opens: clock.date.getHours() < 6 ? 0 : 6      // the first hour on the ruler, which has 18
    readonly property var today: Todo.tasks.filter(task => task.time && task.when.toDateString() === clock.date.toDateString() && task.when.getHours() >= opens).sort((a, b) => a.when - b.when)

    readonly property string picture: Look.shows("picture") ? Look.picture("deck") : ""
    readonly property string pictureName: decodeURIComponent(picture.split("/").pop()).replace(/\.\w+$/, "").toLowerCase()

    // For the check scripts.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, chosen: 0, weather: Weather.text, peak: Math.max(...Media.peaks), live: [
                [hangar.strong + " " + hangar.note, root.launchers.filter(g => g[1]).map(g => g.join(" ")).join(" · ")], [Media.title || "nothing playing", Media.time],
                [orders.strong + " " + orders.note, Todo.tasks.map(task => task.what).join(" · ")], [day.strong, day.note],
                [Stats.cpu, Stats.memory, Net.rate, root.cpuPast] ] });
        }
    }

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }
    component Line: Dash { k: root.k }

    Item {
        width: root.width / scale
        height: root.height / scale
        scale: Math.min(root.height / 1440, root.width / 2000)
        transformOrigin: Item.TopLeft
        id: page
        // The bracket stands where the face is on the picture that comes with the theme.
        readonly property real eye: Math.min(800, width - 1296)
        readonly property real above: (height - 1440) / 2       // more than nothing on an upright screen
        readonly property rect hole: Qt.rect((width - eye) / 2 - 8, 196, eye, 900)

        Feed {
            id: feed
            anchors.fill: parent
            k: root.k
            light: Look.light
            source: root.picture
            pixels: Qt.size(root.modelData?.width ?? 0, root.modelData?.height ?? 0)
            hole: root.shown && !root.calm ? Qt.rect(page.hole.x, page.hole.y + page.above, page.hole.width, page.hole.height) : Qt.rect(0, 0, 0, 0)
        }
    }

    Loader { active: !root.shown; anchors.fill: parent; sourceComponent: Work { k: root.k; monitor: Hyprland.monitorFor(root.modelData) } }
    Frames { anchors.fill: parent; k: root.k; screen: root.modelData; window: root }

    Item {
        visible: root.shown && !root.calm
        y: page.above * page.scale
        width: page.width
        height: 1440
        scale: page.scale
        transformOrigin: Item.TopLeft

        // ---------- the picture has the lock
        Item {
            visible: Look.shows("picture") || !root.picture
            x: page.hole.x; y: page.hole.y
            width: page.hole.width; height: page.hole.height
            Dial { visible: !feed.there; anchors.fill: parent; k: root.k; now: clock.date; hint: "no picture · aryshell wallpaper" }
            // The song's words as subtitles, under her face.
            Rectangle {
                id: words
                readonly property string line: Lyrics.line
                visible: Lyrics.here && Look.shows("audio")
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: subtitle.height + 28
                color: root.c.panel
                onLineChanged: if (visible && root.shown && Look.motion !== "none") cue.restart()
                NumberAnimation { id: cue; target: subtitle; property: "opacity"; from: 0; to: 1; duration: 160 }
                Column {
                    id: subtitle
                    anchors.centerIn: parent
                    width: parent.width - 48
                    spacing: 4
                    M { visible: words.line; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; text: words.line; font { pixelSize: text.length > 88 ? 24 : 26; bold: true } }
                    Dim { visible: words.line && text; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Lyrics.next; font.pixelSize: 16 }
                    Row { visible: !words.line; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10; Jp { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "間奏" } Dim { anchors.verticalCenter: parent.verticalCenter; text: "music only" } }
                }
            }
            Bracket { anchors.fill: parent; ink: root.c.acc; arm: 56; thick: 4 }
            Tag { k: root.k; y: -34; text: "visual" }
            Rectangle {
                visible: feed.there
                y: parent.height + 8
                width: name.width + rest.width + 20; height: 28
                color: root.c.panel
                M { id: name; k: root.k; anchors.verticalCenter: parent.verticalCenter; text: root.pictureName; font.bold: true; width: Math.min(implicitWidth, 420) }
                Dim { id: rest; anchors { left: name.right; leftMargin: 10; verticalCenter: parent.verticalCenter } text: "· aryshell wallpaper takes another" }
            }
        }

        // ---------- left
        Frame {
            k: root.k
            visible: Look.shows("clock")
            x: 56; y: 104; width: 560; height: 296
            title: "// local time"
            japanese: "待機"; note: "standby"
            Part { name: "Clock"; fit: true; y: 10; width: parent.width; height: 128 }
            M { y: 147; text: Settings.date(clock.date, "dddd d MMMM yyyy").toLowerCase(); font.pixelSize: 20; id: date }
            Dim {
                anchors { left: date.right; leftMargin: 10; baseline: date.baseline }
                // ISO: the week of the nearest Thursday.
                text: { const d = new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate()); d.setDate(d.getDate() + 3 - (d.getDay() + 6) % 7);
                    return "· week " + (1 + Math.round((d - new Date(d.getFullYear(), 0, 4)) / 604800000 - (3 - (new Date(d.getFullYear(), 0, 4).getDay() + 6) % 7) / 7)) }
                font.pixelSize: 16
            }
        }

        Frame {
            k: root.k
            visible: Look.shows("machine")
            x: 56; y: 432; width: 560; height: 380
            title: "// machine"
            lead: root.up + " ·"
            warn: root.trouble !== ""
            strong: root.trouble || "all nominal"
            component Gauge: Item {
                id: gauge
                property string label
                property real value: NaN
                property string number
                property string unit
                property string rest
                property bool hot: false
                width: 518; height: 38
                Dim { anchors.verticalCenter: parent.verticalCenter; text: gauge.label }
                Seg { visible: !isNaN(gauge.value); x: 66; anchors.verticalCenter: parent.verticalCenter; k: root.k; value: gauge.value || 0; ink: gauge.hot ? root.c.warn : root.c.acc }
                M { x: isNaN(gauge.value) ? 66 : 318; width: isNaN(gauge.value) ? implicitWidth : 64; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: gauge.number; font { pixelSize: 18; bold: true } id: figure }
                Dim { visible: text; anchors { left: figure.right; leftMargin: 14; verticalCenter: parent.verticalCenter } text: gauge.unit }
                Dim { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: gauge.rest }
                Line { y: 37; width: parent.width }
            }
            Column {
                y: 1
                Gauge { visible: !isNaN(Stats.cpu); label: "cpu"; value: Stats.cpu / 100; number: Math.round(Stats.cpu) + "%"; rest: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + " °c"; hot: Stats.cpuHeat >= 90 }
                Gauge { visible: !isNaN(Stats.gpu); label: "gpu"; value: Stats.gpu / 100; number: Math.round(Stats.gpu) + "%"; rest: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + " °c"; hot: Stats.gpuHeat >= 90 }
                Gauge { label: "mem"; value: Stats.memory / Stats.memoryAll; number: Stats.memory.toFixed(1); rest: `of ${Math.floor(Stats.memoryAll)} gb`; hot: Stats.memory > 0.93 * Stats.memoryAll }
                Gauge { visible: Stats.diskAll > 0; label: "disk"; value: Stats.disk / Stats.diskAll; number: Math.round(Stats.disk); rest: `of ${Math.round(Stats.diskAll)} gb`; hot: Stats.disk > 0.95 * Stats.diskAll }
                Gauge { label: "net"; number: Net.online ? `↓ ${Net.rate}  ↑ ${Net.up}` : "offline"; unit: Net.online ? "mb/s" : ""; rest: Net.online ? Net.words + (Vpn.state === "connected" ? " · via mullvad" : "") : "" }
            }
            // One bar for two seconds.
            Dim { y: 263; text: "60 s" }
            Repeater {
                model: 30
                Rectangle {
                    required property int index
                    x: 66 + 12 * index; y: 280 - height
                    width: 9
                    height: Math.max(3, Math.round(root.cpuPast[index] * 0.7))
                    color: index === 29 ? root.c.acc : root.c.track
                }
            }
        }

        Frame {
            id: hangar
            k: root.k
            visible: Look.shows("hangar")
            x: 56; y: 844; width: 560; height: 496
            title: "// hangar"
            strong: Games.all ? String(Games.all) : ""
            note: Games.all ? "installed" : "empty"
            property int pointed: -1
            Repeater {
                model: Games.list.slice(0, 6)
                MouseArea {
                    id: row
                    required property var modelData
                    required property int index
                    y: 47 * index
                    width: 518; height: 47
                    hoverEnabled: true
                    onContainsMouseChanged: hangar.pointed = containsMouse ? index : -1
                    onClicked: Command.run(Command.games[index])
                    Rectangle { visible: row.containsMouse; anchors { fill: parent; leftMargin: -12; rightMargin: -12 } color: root.c.lit }
                    Dim { anchors.verticalCenter: parent.verticalCenter; text: String(row.index + 1).padStart(2, "0"); color: row.index ? root.c.muted : root.c.accText; font.pixelSize: 16 }
                    M { id: game; x: 40; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, hours.x - x - 80); text: row.modelData.name.toLowerCase(); font { pixelSize: 17; bold: !row.index } }
                    Tag { k: root.k; visible: row.index === Math.max(0, hangar.pointed); anchors { left: game.right; leftMargin: 14; verticalCenter: parent.verticalCenter } text: "play" }
                    Dim { id: hours; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: row.modelData.launcher + (row.modelData.hours ? ` · ${row.modelData.hours} h` : "") }
                    Line { y: 46; width: parent.width }
                }
            }
            Column {
                visible: !Games.all
                y: 4; spacing: 6
                M { text: "no games found"; font { pixelSize: 24; bold: true } }
                Dim { text: "what your launchers install stands here" }
            }
            Line { y: 360; width: parent.width }
            Row {
                y: 375; spacing: 14
                Repeater {
                    model: root.launchers
                    MouseArea {
                        id: launcher
                        required property var modelData
                        readonly property bool there: modelData[1] > 0
                        width: 44; height: 44
                        hoverEnabled: true
                        enabled: there
                        onContainsMouseChanged: launch.of = containsMouse ? modelData[0] : ""
                        onClicked: Hyprland.dispatch(`hl.dsp.exec_cmd("${root.commands[modelData[0]] ?? modelData[0]}")`)
                        Emblem { k: root.k; app: ({ emblem: launcher.modelData[0] }); on: launcher.containsMouse; anchors.fill: parent; opacity: launcher.there ? 1 : 0.45 }
                    }
                }
            }
            Dim { id: launch; property string of; anchors.right: parent.right; y: 387; text: of ? "open " + of : Games.all ? "open a launcher" : "standing by" }
        }

        // ---------- right
        Frame {
            readonly property var now: Weather.now
            readonly property bool set: !!Weather.place
            readonly property var sun: now ? [new Date(now.daily.sunrise[0]), new Date(now.daily.sunset[0])] : null
            id: sky
            k: root.k
            visible: Look.shows("sky")
            x: page.width - 616; y: 104; width: 560; height: 296
            title: "// sky"
            note: now ? (Weather.text.match(/(sunrise|sunset) .+$/)?.[0] ?? "") + " · updated " + Settings.time(new Date(Weather.at)) : set ? "no answer yet" : "no town"
            Item {
                visible: sky.now
                width: parent.width; height: 120
                M { id: degrees; x: -4; y: -9; text: sky.now ? Math.round(sky.now.current.temperature_2m) + "°" : ""; font { pixelSize: 88; bold: true; letterSpacing: -1.8 } }
                M { anchors { left: degrees.right; leftMargin: 26 } y: 32; text: sky.now ? Weather.name(sky.now.current.weather_code) : ""; font { pixelSize: 20; bold: true } }
                Dim { anchors { left: degrees.right; leftMargin: 26 } y: 61; text: sky.now ? (Weather.feels ? `feels ${Weather.feels} · ` : "") + `wind ${Math.round(sky.now.current.wind_speed_10m)} km/h` : "" }
            }
            Column {
                visible: !sky.now
                y: 8; spacing: 10
                M { text: sky.set ? "no weather yet" : "no town set"; font { pixelSize: 24; bold: true } }
                Dim { visible: sky.set; text: "trying again every minute" }
                Btn { visible: !sky.set; k: root.k; on: true; text: "set a town"; onClicked: Settings.show("weather") }
            }
            Line { y: 106; width: parent.width }
            // The next six hours; without them the light of today.
            Row {
                y: 119
                Repeater {
                    model: Weather.hours
                    Column {
                        required property var modelData
                        width: 518 / 6
                        spacing: 4
                        Dim { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.at }
                        M { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.warm; font { pixelSize: 20; bold: true } }
                        Dim { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name.split(" ").pop() }
                    }
                }
            }
            // The 24 hours of today: the light ones, and the one that is now.
            Repeater {
                model: Weather.hours.length ? 0 : 24
                Rectangle {
                    required property int index
                    x: 21.7 * index; y: 140
                    width: 18; height: 22
                    color: index === clock.date.getHours() ? root.c.acc
                        : sky.sun && index >= sky.sun[0].getHours() && index <= sky.sun[1].getHours() ? root.c.muted : root.c.track
                }
            }
            Dim { visible: !Weather.hours.length; y: 176; text: sky.sun ? "sunrise " + Settings.time(sky.sun[0]) : "00" }
            Dim {
                visible: !Weather.hours.length
                y: 176; anchors.horizontalCenter: parent.horizontalCenter
                readonly property int light: sky.sun ? Math.round((sky.sun[1] - sky.sun[0]) / 60000) : 0
                text: light > 0 ? `${Math.floor(light / 60)} h ${light % 60} min of light` : "hours of the day"
            }
            Dim { visible: !Weather.hours.length; y: 176; anchors.right: parent.right; text: sky.sun ? "sunset " + Settings.time(sky.sun[1]) : "23" }
        }

        Frame {
            id: orders
            k: root.k
            visible: Look.shows("orders")
            x: page.width - 616; y: 432; width: 560; height: 380
            title: "// orders"
            strong: Todo.done.length ? String(Todo.done.length) : Todo.tasks.length ? String(Todo.tasks.length) : ""
            note: Todo.done.length ? `of ${Todo.done.length + Todo.tasks.length} done` : Todo.tasks.length ? "open" : "all done"
            // The box ticks one. What is to be written is written on the dashboard, which a click on the words opens.
            Column {
                y: 1
                Repeater {
                    model: Todo.tasks.length ? Todo.all.slice(0, Todo.tasks.length > 7 ? 6 : 7) : []
                    Item {
                        id: task
                        required property var modelData
                        readonly property string when: modelData.done ? "" : root.until(modelData)
                        width: 518; height: 38
                        Dim {
                            anchors.verticalCenter: parent.verticalCenter; text: task.modelData.done ? "[x]" : box.containsMouse ? "[·]" : "[ ]"; color: task.modelData.done || box.containsMouse ? root.c.accText : root.c.muted; font.pixelSize: 16
                            MouseArea { id: box; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: task.modelData.done ? Todo.untick(task.modelData) : Todo.tick(task.modelData) }
                        }
                        M { x: 42; anchors.verticalCenter: parent.verticalCenter; width: due.x - x - 14; text: task.modelData.what; color: task.modelData.done ? root.c.muted : root.c.fg; font { pixelSize: 16; strikeout: !!task.modelData.done } }
                        M {
                            id: due
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            text: task.when
                            color: task.when === "late" ? root.c.warn : task.modelData === Todo.next ? root.c.accText : root.c.muted
                        }
                        MouseArea { x: 40; width: parent.width - x; height: parent.height; onClicked: Busy.toggle("dashboard") }
                        Line { y: 37; width: parent.width }
                    }
                }
                Dim { visible: Todo.tasks.length > 7; height: 38; verticalAlignment: Text.AlignVCenter; text: `and ${Todo.tasks.length - 6} more` }
            }
            Column {
                visible: !Todo.tasks.length
                y: 4; spacing: 6
                M { text: "no orders"; font { pixelSize: 24; bold: true } }
                Btn { k: root.k; on: true; text: "write one"; onClicked: Busy.toggle("dashboard") }
            }
            Repeater { model: Todo.tasks.length ? 0 : 5; Line { required property int index; y: 107 + 38 * index; width: parent.width } }
        }

        Frame {
            id: audio
            readonly property var player: Media.player
            k: root.k
            visible: Look.shows("audio")
            x: page.width - 616; y: 844; width: 560; height: 496
            title: "// audio"
            strong: Media.playing ? "playing" : ""
            note: (Media.playing ? "· " : player ? "paused · " : "silent · ") + (Audio.muted ? "speakers off" : `speakers ${Audio.volume}%`)
            M { y: 2; width: parent.width; text: audio.player ? Media.title.toLowerCase() : "nothing playing"; font { pixelSize: 24; bold: true } }
            Dim {
                y: 36; width: parent.width
                text: audio.player ? [audio.player.trackArtist, audio.player.trackAlbum].filter(s => s).join(" · ").replace(/\s+/g, " ").toLowerCase() || audio.player.identity.toLowerCase() : "music and films show up here when they start"
            }
            Repeater {
                model: 40      // out of 24
                Item {
                    id: tower
                    required property int index
                    readonly property real place: index * 23 / 39
                    readonly property int lit: Media.playing ? Math.max(1, Math.round(17 * (Media.peaks[Math.floor(place)] * (1 - place % 1) + Media.peaks[Math.ceil(place)] * (place % 1)))) : 0
                    x: 13 * index; y: 82
                    width: 9; height: 187
                    component Cells: Image {
                        property string ink
                        anchors.bottom: parent.bottom
                        width: 9
                        fillMode: Image.Tile
                        verticalAlignment: Image.AlignBottom
                        source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='9' height='11'><rect y='3' width='9' height='8' fill='%23${ink.slice(1)}'/></svg>`
                    }
                    Cells { visible: !Media.playing; ink: root.c.track; height: 187; opacity: 0.6 }
                    Cells { ink: root.c.acc; height: 11 * tower.lit; visible: tower.lit }
                }
            }
            Item {
                y: 286; width: parent.width; height: 22
                readonly property var times: Media.time.replace(/\b0(?=\d:)/g, "").split(" / ")
                M { id: at; text: parent.times[0] || "--:--"; color: audio.player ? root.c.fg : root.c.muted; font.bold: true }
                Seg {
                    x: 62; y: 3
                    k: root.k
                    cells: 33
                    value: audio.player?.lengthSupported && audio.player.length > 0 ? audio.player.position / audio.player.length : 0
                }
                Dim { anchors.right: parent.right; text: parent.times[1] || "--:--" }
            }
            Row {
                y: 326; spacing: 10
                Btn { k: root.k; text: "prev"; enabled: audio.player?.canGoPrevious ?? false; onClicked: audio.player.previous() }
                Btn { k: root.k; text: Media.playing ? "pause" : "play"; on: true; enabled: audio.player?.canTogglePlaying ?? false; onClicked: audio.player.togglePlaying() }
                Btn { k: root.k; text: "next"; enabled: audio.player?.canGoNext ?? false; onClicked: audio.player.next() }
            }
            Line { anchors { bottom: parent.bottom; bottomMargin: 45 } width: parent.width }
            Dim { anchors { bottom: parent.bottom; bottomMargin: 12 } width: Math.min(implicitWidth, parent.width); text: audio.player ? "from " + audio.player.identity.toLowerCase() : "standing by" }
        }

        // ---------- the day
        Frame {
            id: day
            k: root.k
            visible: Look.shows("day")
            x: 672; y: 1164; width: page.width - 1344; height: 176
            title: "// day"
            lead: Todo.next ? "next:" : ""
            strong: Todo.next ? Todo.next.what.slice(0, 60) : ""
            note: Todo.next ? root.until(Todo.next) : "nothing planned"
            readonly property real hour: (width - 42 - 22) / 18
            function at(date) { return hour * (date.getHours() + date.getMinutes() / 60 - root.opens) }

            Repeater {
                model: 73
                Rectangle {
                    required property int index
                    readonly property bool full: index % 4 === 0
                    x: day.hour / 4 * index; y: 36 + (full ? 0 : 7)
                    width: full ? 2 : 1; height: full ? 14 : 7
                    color: full ? root.c.fg : root.c.muted
                }
            }
            Repeater {
                model: 18
                Dim { required property int index; x: day.hour * index - (index ? width / 2 : 0); y: 60; text: { const at = new Date(2000, 0, 1, index + root.opens); return Settings.hour(at) + Settings.half(at) } font.pixelSize: 14 }
            }
            Repeater {
                model: root.today
                Rectangle {
                    id: event
                    required property var modelData
                    required property int index
                    readonly property bool next: modelData === Todo.next
                    x: day.at(modelData.when); y: 2
                    width: 2; height: 34
                    color: next ? root.c.acc : root.c.muted
                    M {
                        x: 9; y: 2
                        visible: width > 90 || width === implicitWidth     // the header names the next one in any case
                        width: Math.max(1, Math.min(implicitWidth, (root.today[event.index + 1] ? day.at(root.today[event.index + 1].when) : day.width - 42) - event.x - 14))
                        text: Settings.time(event.modelData.when) + " " + event.modelData.what
                        color: event.next ? root.c.accText : root.c.muted
                        font.pixelSize: 14
                    }
                }
            }
            Rectangle {
                x: day.at(clock.date); y: 0
                width: 2; height: 54
                color: root.c.acc
                Tag { k: root.k; anchors { right: parent.right; top: parent.top } visible: parent.x > 60; text: Settings.time(clock.date) }
            }
        }
    }
}
