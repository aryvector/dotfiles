import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "hair.js" as Red
import "words.js" as Words

// Her hair over the whole screen, a strip of paper it has not covered, and eyes in it. All of it is only there while the
// screen has no window: with one, only the plain ground is left.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    // On the paper it is always day, in the hair always night.
    readonly property var day: Object.assign({}, t, { c: Object.assign({}, t.dark, t.light) })
    readonly property var night: Object.assign({}, t, { c: t.dark })
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: hers.status !== Image.Loading && (!own.visible || own.status !== Image.Loading)

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    // Not the background: a wallpaper program may be there, in front of us.
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: k.c.bg

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    // ---------- the night
    // Minutes since noon, so that a night is one stretch.
    function noon(date) { return ((date.getHours() + 12) % 24) * 60 + date.getMinutes() }
    readonly property int now: noon(clock.date)
    readonly property var sun: {
        const daily = Weather.now?.daily;
        if (!daily?.sunset?.[0] || !daily.sunrise?.[1]) return null;
        const early = clock.date.getHours() < 12, rise = new Date(daily.sunrise[early ? 0 : 1]);
        return { set: new Date(daily.sunset[0]), rise, down: noon(new Date(daily.sunset[0])), up: noon(rise) };
    }
    readonly property bool dark: sun ? now >= sun.down && now < sun.up : now >= 6 * 60 && now < 18 * 60
    readonly property int dusk: 30 + (sun ? 1440 - sun.up : 6 * 60)        // the last half hour is dusk again
    readonly property bool late: dark && Look.motion !== "none" && now >= 9 * 60 && now < 1440 - dusk
    readonly property bool grown: late && Look.motion === "full"
    // The picture that hangs now. It changes only here, while no window is there: with one the clock stands still.
    readonly property string stage: Look.light ? "-day" : !dark ? "" : !late ? "-dusk" : grown && now >= 13 * 60 ? "" : "-21"
    // Across the paper. By day the first one still hangs there.
    readonly property int locks: Look.light || Look.motion === "none" ? 0 : !dark ? 1 : !late ? 0 : grown && now >= 14 * 60 ? 2 : now >= 12 * 60 ? 1 : 0

    // The eyes in the hair: x, y, width, tilt, and since when it is open.
    readonly property var eyes: {
        if (!Look.shows("eyes") || Look.motion === "less" || Look.motion === "none") return [];
        const all = [[1500, 600, 330, -5.7, 0], [1845, 965, 150, 12.6, 1], [486, 172, 170, 5.7, 2], [1675, 1285, 120, -17, 3], [1915, 395, 76, 25.8, 4], [150, 1345, 128, -10.3, 5], [1880, 1420, 64, 5.7, 6]];
        const since = [660, 700, 740, 840, 780, 800, 820];      // 23:00, then one about every half hour; the green one at 02:00
        const own = page.foreign ? [1, 4, 5, 6] : hers.there ? [0, 1, 2, 3, 4, 5, 6] : [1, 3, 4, 5, 6];
        if (Look.light) return page.foreign ? [all[5]] : [...hers.there ? [[1410, 640, 250, -5.7, 0]] : [], all[5]];
        if (!dark) return own.filter(i => i !== 3).map(i => all[i]);       // what the night left open. The green one is only for it
        const asleep = 16 * 60, steps = (1440 - dusk - asleep) / 8;
        return grown ? own.filter(i => now >= since[i]).map(i => [...all[i].slice(0, 5), i === 3, now >= asleep + steps * (7 - i)]) : [];
    }
    readonly property bool alive: shown && Look.motion === "full" && !Busy.on
    property int blinking: -1
    property string lid: "open"
    Timer {
        id: rest
        interval: 20000 + 20000 * Math.random()
        repeat: true
        running: root.alive && root.eyes.length > 0
        onTriggered: { root.blinking = Math.floor(Math.random() * root.eyes.length); blink.restart(); interval = 20000 + 20000 * Math.random() }
    }
    SequentialAnimation {
        id: blink
        PropertyAction { target: root; property: "lid"; value: "half" }
        PauseAnimation { duration: 55 }
        PropertyAction { target: root; property: "lid"; value: "shut" }
        PauseAnimation { duration: 90 }
        PropertyAction { target: root; property: "lid"; value: "half" }
        PauseAnimation { duration: 55 }
        ScriptAction { script: { root.lid = "open"; root.blinking = -1 } }
    }
    // The largest eye looks where the pointer was two seconds ago.
    property point seen: Qt.point(1280, 720)
    HoverHandler {
        id: hover
        enabled: root.alive
        property point last
        onPointChanged: if (!slow.running) { last = point.position; slow.start() }
    }
    Timer {
        id: slow
        interval: 2000
        onTriggered: {
            root.seen = Qt.point(hover.last.x / page.scale - page.x / page.scale, hover.last.y / page.scale);
            if (hover.hovered && hover.point.position !== hover.last) { hover.last = hover.point.position; start() }
        }
    }

    // ---------- what the paper says
    readonly property string said: {
        if (!sun) return Weather.place ? "The weather is not here yet. It tries again every minute." : "No town is set. Click here to set one, and this says when the sun comes up.";
        const early = now >= sun.up || now < sun.down, to = early ? sun.set : sun.rise;
        const ms = dark ? ((sun.up - now + 1440) % 1440) * 60000 : ((sun.down - now + 1440) % 1440) * 60000;
        return (dark ? "The sun comes up at " : "The sun goes down at ") + Settings.time(to) + ". " + Words.left(ms, dark ? "night" : "day");
    }
    readonly property string trouble: Stats.cpuHeat >= 90 ? "cpu is hot" : Stats.gpuHeat >= 90 ? "gpu is hot" : Stats.memory > 0.93 * Stats.memoryAll ? "memory is full" : ""
    function enter(id) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`) }
    // The apps of a workspace, each once.
    function apps(id) {
        const team = Windows.teams.find(team => team.id === id);
        return team ? [...new Set(team.windows.map(w => Apps.of(w).name.toLowerCase()))].join(" · ") : "";
    }
    readonly property string picture: Look.picture("ink")

    // For the check scripts.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, chosen: 0, weather: Weather.text, peak: Math.max(...Media.peaks), stage: root.stage, eyes: root.eyes.length, live: [
                [Media.title || "nothing playing", Media.time], [String(Todo.tasks.length), Todo.tasks.map(task => task.what).join(" · ")],
                [Stats.cpu, Stats.memory, Net.rate], [root.said] ] });
        }
    }

    component M: Mono { k: root.day; font.pixelSize: 14 }
    component Dim: M { color: root.day.c.muted }

    // ---------- the empty desktop. The sheet is 2560x1440 and fills the height; a wider or higher screen gets its mirror
    Item {
        id: page
        readonly property bool foreign: root.picture !== "" && !/\/her(-\w+)?\.png$/.test(root.picture)
        visible: root.shown
        width: 2560; height: 1440
        // On a screen that stands upright its right part: the paper is there, and the workspaces come beside it.
        readonly property bool tall: root.height > root.width
        scale: tall ? root.height / 1440 : Math.min(root.width / 2560, root.height / 1440)
        transformOrigin: Item.TopLeft
        x: root.width - 2560 * scale

        Image {
            id: own
            visible: page.foreign && status !== Image.Error
            x: page.width - width
            width: root.width / page.scale; height: root.height / page.scale
            fillMode: Image.PreserveAspectCrop
            sourceSize: visible ? Qt.size(root.modelData.width, root.modelData.height) : undefined
            asynchronous: true
            source: page.foreign ? root.picture : ""
        }
        // Without her there is one large eye in the hair instead. A stage that is missing is the whole night, or the day.
        Image {
            id: hers
            property var lost: []
            readonly property string wanted: page.foreign ? "" : root.picture.replace(/her(-\w+)?\.png$/, `her${root.stage}.png`)
            readonly property bool there: status === Image.Ready && !String(source).includes("/art/")
            readonly property string art: root.k.dir + (page.foreign && own.status !== Image.Error ? "art/veil.png" : Look.light ? "art/day.png" : "art/night.png")
            source: wanted && !lost.includes(wanted) ? wanted : art
            onStatusChanged: if (status === Image.Error && source != art) lost = [...lost, String(source)]
            asynchronous: true
            retainWhileLoading: true
        }
        component Mirror: Image { source: hers.status === Image.Ready ? hers.source : ""; asynchronous: true }
        Loader { active: page.x > 0; x: -2560; sourceComponent: Mirror { mirror: true } }
        Loader { active: root.height > page.scale * 1440 + 1; y: 1440; sourceComponent: Mirror { mirrorVertically: true } }

        Image { visible: root.locks > 0; x: 2070; y: 590; source: root.k.dir + "art/across-1.png" }
        Image { visible: root.locks > 1; x: 2060; y: 930; source: root.k.dir + "art/across-2.png" }

        Repeater {
            model: root.eyes
            Eye {
                required property var modelData
                required property int index
                k: root.k
                x: modelData[0]; y: modelData[1]; w: modelData[2]; rotation: modelData[3]
                sick: modelData[5] ?? false
                lid: modelData[6] ? "shut" : root.blinking === index ? root.lid : "open"
                gaze: {
                    if (index || w < 200) return Qt.point(0, 0);
                    const dx = root.seen.x - x, dy = root.seen.y - y, far = Math.hypot(dx, dy) + 200;
                    return Qt.point(0.19 * dx / far, 0.06 * dy / far);
                }
            }
        }

        // ---------- the words of the song, on her black shirt. On another picture they bring that black with them
        Loader {
            active: root.shown && Look.shows("music") && Lyrics.here
            x: 730; y: 868
            sourceComponent: Item {
                id: words
                width: 480; height: 420
                component Line: Brush { k: root.night; width: 480; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; elide: Text.ElideRight
                    Rectangle { z: -1; visible: page.foreign && parent.text; anchors.centerIn: parent; width: parent.contentWidth + 28; height: parent.contentHeight + 12; color: root.night.c.bg } }
                Connections { target: Lyrics; function onLineChanged() { if (Look.motion === "full") come.restart() } }
                NumberAnimation { id: come; target: line; property: "opacity"; from: 0; to: 1; duration: 120 }
                Line { visible: !page.foreign; anchors { bottom: line.top; bottomMargin: 26 } text: Lyrics.before; color: root.night.c.muted; maximumLineCount: 1; font.pixelSize: 22 }
                Line { id: line; anchors.verticalCenter: parent.verticalCenter; text: Lyrics.line || "♪"; color: Lyrics.line ? root.night.c.fg : root.night.c.muted; maximumLineCount: 3; lineHeight: 56; lineHeightMode: Text.FixedHeight; font.pixelSize: 44 }
                Line { anchors { top: line.bottom; topMargin: 26 } text: Lyrics.next; color: root.night.c.muted; maximumLineCount: 2; font.pixelSize: 22 }
            }
        }

        // ---------- the workspaces
        Repeater {
            model: Look.shows("workspaces") ? 9 : 0
            MouseArea {
                id: space
                required property int index
                readonly property var team: Windows.teams.find(team => team.id === index + 1) ?? null
                readonly property bool here: Windows.teams[Windows.currentOn(root.modelData?.name)]?.id === index + 1
                readonly property bool open: !!team?.windows.length
                readonly property bool day: Look.light && !page.foreign
                readonly property var on: day ? root.day : root.night
                y: 150 + 82 * index - 36
                x: page.tall ? 2560 - root.width / page.scale + 10 : 70
                width: 270; height: 72
                Rectangle { visible: page.tall; anchors { fill: parent; topMargin: -5; bottomMargin: -5 } color: space.on.c.bg }
                hoverEnabled: true
                onClicked: root.enter(index + 1)
                Image {
                    x: 62 - width / 2; y: 36 - height / 2
                    source: root.k.dir + `art/eye-${space.here ? "here" : space.open || space.containsMouse ? "open" : "shut"}.png`
                }
                Mono { id: number; k: space.on; x: space.day ? 156 : 130; anchors.verticalCenter: parent.verticalCenter; text: space.index + 1; color: space.here || space.open ? space.on.c.fg : space.on.c.muted; font { pixelSize: 18; bold: space.here || space.open } }
                Mono {
                    k: space.on
                    anchors { left: number.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    width: Math.min(implicitWidth, 262 - x)
                    text: root.apps(space.index + 1)
                    color: space.here || space.containsMouse ? space.on.c.fg : space.on.c.muted
                    font.pixelSize: 14
                }
            }
        }

        // ---------- the red hair: from sunset at the top to sunrise at the bottom
        Item {
            visible: Look.shows("night") && !!root.sun && root.dark
            readonly property real past: root.sun ? (root.now - root.sun.down) / (root.sun.up - root.sun.down) : 0
            Hair { width: 2100; height: 1440; path: root.sun && root.dark ? Red.hang(2046, -20, 40 + parent.past * 1360) : [] }
            Repeater {
                model: root.sun ? [0, 3, 6, 9, 12, 15, 18, 21].map(hour => [hour, ((hour + 12) % 24) * 60]).filter(mark => mark[1] > root.sun.down && mark[1] < root.sun.up) : []
                M {
                    required property var modelData
                    x: 2060
                    y: 40 + 1360 * (modelData[1] - root.sun.down) / (root.sun.up - root.sun.down) - height / 2
                    text: Settings.twelve ? (modelData[0] % 12 || 12) + (modelData[0] < 12 ? "am" : "pm") : String(modelData[0]).padStart(2, "0")
                    color: modelData[1] <= root.now ? root.day.c.fg : root.day.c.muted
                }
            }
        }

        // ---------- the paper
        Item {
            id: paper
            x: 2084
            width: 380; height: 1440

            Row {
                y: 62
                M { text: Quickshell.env("USER") + "/index"; font.pixelSize: 16 }
                Rectangle { width: 10; height: 21; color: root.day.c.acc; M { anchors.centerIn: parent; text: "_"; font.pixelSize: 16 } }
            }
            Item {
                visible: Look.shows("clock")
                width: parent.width
                MouseArea { width: 380; height: 580; onClicked: Busy.toggle("dashboard") }
                M { visible: written.theme === "ink"; x: 38; y: 93; text: Settings.time(clock.date); font { pixelSize: 42; bold: true; letterSpacing: -1 } }
                // A clock from another theme stands where the digits are. By night it is drawn for a dark ground.
                Rectangle { visible: written.theme !== "ink" && !Look.light; x: -8; y: 90; width: 250; height: 58; color: root.night.c.bg }
                Part { id: written; readonly property bool mine: theme === "ink"; name: "Clock"; fit: true; x: mine ? 282 : 38; y: mine ? 74 : 94; width: mine ? 100 : 196; height: mine ? 508 : 50 }
                // The way to config, before the time as in the bar, which is not there on an empty screen.
                Emblem {
                    y: 106
                    width: 26; height: 26
                    k: root.day
                    paper: written.mine || Look.light
                    app: ({ emblem: "settings", name: "config" })
                    MouseArea { anchors { fill: parent; margins: -10 } cursorShape: Qt.PointingHandCursor; onClicked: Busy.toggle("config") }
                }
                Written {
                    x: 248; y: 98
                    k: root.day
                    color: root.day.c.muted
                    words: Words.day(clock.date) + (Weather.now ? "　" + Words.sky(Weather.now.current.weather_code) : "")
                    pitch: 24
                    font.pixelSize: 21
                }
                Dim { y: 152; width: 238; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; font.pixelSize: 16; text: Settings.date(clock.date, "ddd d MMM").toLowerCase() + (Weather.now ? ` · ${Weather.name(Weather.now.current.weather_code)} ${Math.round(Weather.now.current.temperature_2m)}°` : "") }
            }
            Brush {
                visible: Look.shows("night")
                y: 214
                width: 236
                k: root.day
                text: root.said
                wrapMode: Text.Wrap
                maximumLineCount: 5
                elide: Text.ElideRight
                lineHeight: 29; lineHeightMode: Text.FixedHeight
                font.pixelSize: 20
                MouseArea { visible: !Weather.place; anchors.fill: parent; onClicked: Settings.show("weather") }
            }

            Item {
                id: tasks
                // The next one with a time has its own line.
                readonly property var list: Todo.next?.time ? Todo.rest : Todo.tasks
                readonly property var over: Todo.done.slice(0, Math.max(0, Math.min(2, 4 - list.length)))      // where there is room
                visible: Look.shows("tasks")
                y: 362
                width: 236
                Dim { text: root.dark ? "// tonight" : "// today" }
                Dim { anchors.right: parent.right; text: Todo.tasks.length ? Todo.tasks.length + " left" : "" }
                Column {
                    y: 32
                    Repeater {
                        model: tasks.over
                        Item {
                            id: past
                            required property string modelData
                            width: 236; height: 31
                            Rectangle { y: 7; width: 17; height: 17; color: root.day.c.fg }
                            Dim { id: gone; x: 28; width: Math.min(implicitWidth, 208); anchors.verticalCenter: parent.verticalCenter; text: past.modelData; font.pixelSize: 16 }
                            Rectangle { x: 28; y: 15; width: gone.width; height: 2; color: root.day.c.fg }
                        }
                    }
                    Repeater {
                        model: tasks.list.slice(0, tasks.list.length > 4 ? 3 : 4)
                        Item {
                            id: task
                            required property var modelData
                            readonly property bool late: !!modelData.when && Todo.late(modelData)
                            width: 236; height: 31
                            Rectangle { y: 7; width: 17; height: 17; color: "transparent"; border { width: 2; color: root.day.c.fg } }
                            MouseArea { x: -8; width: 32; height: 31; onClicked: Todo.tick(task.modelData) }
                            M { x: 28; width: 236 - x - (over.visible ? over.width + 8 : 0); anchors.verticalCenter: parent.verticalCenter; text: task.modelData.what; font.pixelSize: 16 }
                            Wait { id: over; visible: task.late; k: root.day; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "late" }
                        }
                    }
                    Dim { visible: tasks.list.length > 4; height: 31; verticalAlignment: Text.AlignVCenter; leftPadding: 28; text: `and ${tasks.list.length - 3} more` }
                    Brush { visible: !Todo.tasks.length; height: 40; verticalAlignment: Text.AlignVCenter; k: root.day; text: "Nothing is left to do." }
                    Dim { visible: !Todo.tasks.length; text: "the dashboard takes a new one" }
                }
                Row {
                    visible: !!Todo.next?.time
                    y: 178
                    spacing: 10
                    M {
                        readonly property string full: Todo.next ? Todo.next.what + " at " + Settings.time(Todo.next.when) : ""
                        width: Math.min(implicitWidth, 226 - soon.width)
                        anchors.verticalCenter: parent.verticalCenter
                        // Too long for the line: the tag says when.
                        text: full.length * 9.7 > 226 - soon.width ? Todo.next?.what ?? "" : full
                        font.pixelSize: 16
                    }
                    Wait { id: soon; k: root.day; text: Todo.next ? Words.until(Todo.next, clock.date, Settings) : "" }
                }
            }

            Item {
                visible: Look.shows("machine")
                y: 736
                width: 380
                Dim { text: "// machine" }
                Dim { visible: !root.trouble; anchors.right: parent.right; text: { const h = Math.floor((clock.date - up.since) / 3600000); return "up " + (h > 23 ? `${Math.floor(h / 24)} d ${h % 24} h` : h > 0 ? h + " h" : "less than 1 h") } }
                FileView { id: up; readonly property real since: Date.now() - 1000 * parseFloat(text()); path: "/proc/uptime"; blockLoading: true; printErrors: false }
                Wait { visible: root.trouble; k: root.day; anchors.right: parent.right; text: root.trouble }
                Repeater {
                    id: machine
                    readonly property var rows: [
                        ["cpu", Stats.cpu / 100, Math.round(Stats.cpu) + "%", isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°"],
                        ["gpu", Stats.gpu / 100, Math.round(Stats.gpu) + "%", isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°"],
                        ["mem", Stats.memory / Stats.memoryAll, Math.round(100 * Stats.memory / Stats.memoryAll) + "%", `${Stats.memory.toFixed(1)} / ${Math.floor(Stats.memoryAll)} gb`]
                    ].filter(gauge => !isNaN(gauge[1]))
                    model: rows.length      // a number: a meter stays while its words change
                    Item {
                        id: gauge
                        readonly property var modelData: machine.rows[index] ?? machine.rows[0]
                        required property int index
                        x: 134 * index - 11; y: 42
                        width: 134; height: 150
                        Hair { width: 134; height: 100; ink: root.day.c.fg; thick: 1; path: Red.spiral(67, 48, 48, 5.2, 2.1 * (gauge.index + 1), 1) }
                        Hair { width: 134; height: 100; ink: root.day.c.fg; thick: 3.6; path: Red.spiral(67, 48, 48, 5.2, 2.1 * (gauge.index + 1), gauge.modelData[1]) }
                        M { y: 106; anchors.horizontalCenter: parent.horizontalCenter; text: gauge.modelData[0] + " " + gauge.modelData[2]; font { pixelSize: 16; bold: true } }
                        Dim { y: 128; anchors.horizontalCenter: parent.horizontalCenter; text: gauge.modelData[3] }
                    }
                }
            }

            Item {
                id: music
                visible: Look.shows("music")
                y: 1066
                width: 380
                readonly property var player: Media.player
                readonly property var times: Media.time.split(" / ")
                Dim { text: Media.playing ? "// playing" : music.player ? "// paused" : "// music" }
                Dim { anchors.right: parent.right; text: music.player ? music.player.identity.toLowerCase() : "" }
                Brush { y: 24; width: 380; k: root.day; text: Media.title.toLowerCase() || "Nothing is playing."; elide: Text.ElideRight; maximumLineCount: 1; font.pixelSize: 31 }
                Dim { y: 68; width: 380; text: music.player ? [music.player.trackArtist, music.player.trackAlbum].filter(Boolean).join(" · ").toLowerCase() || "unknown artist" : "play something and it shows here"; font.pixelSize: 16 }
                Repeater {
                    model: 24
                    Rectangle {
                        id: hole
                        required property int index
                        readonly property real r: 2.2 + 10.5 * (Media.peaks[index] ?? 0)
                        x: 10 + 15.7 * index - r; y: 140 + 5 * Math.sin(index * 0.9) - r
                        width: 2 * r; height: width; radius: r
                        color: root.day.c.fg
                        Rectangle { visible: hole.r > 7; x: hole.r * 0.92; y: hole.r * 0.4; width: hole.r * 0.5; height: hole.r * 0.42; radius: height / 2; color: root.day.c.bg }
                    }
                }
                M { y: 176; text: music.player ? music.times[0] || "--:--" : "" }
                M { y: 176; anchors.right: parent.right; text: music.times[1] || "" }
                Row {
                    y: 176
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 16
                    component Do: Dim {
                        id: act
                        property bool can: false
                        signal go
                        visible: can
                        color: over.containsMouse ? root.day.c.fg : root.day.c.muted
                        font.underline: over.containsMouse
                        MouseArea { id: over; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: act.go() }
                    }
                    Do { text: "before"; can: music.player?.canGoPrevious ?? false; onGo: music.player.previous() }
                    Do { text: Media.playing ? "pause" : "play"; can: music.player?.canTogglePlaying ?? false; onGo: music.player.togglePlaying() }
                    Do { text: "after"; can: music.player?.canGoNext ?? false; onGo: music.player.next() }
                }
            }

            // What runs, and is not to be forgotten.
            M { y: 1260; width: 380; font.bold: true; text: [Pomodoro.begun ? Pomodoro.name + " " + Pomodoro.time + (Pomodoro.running ? "" : " stopped") : "", Idle.awake ? "stays awake" : "", Battery.here ? "battery " + Battery.level + "%" + (Battery.charging ? ", charging" : "") : ""].filter(Boolean).join(" · ") }
            M { y: 1286; text: (Audio.muted ? "muted" : "vol " + Audio.volume) + " · " + (Net.online ? `${Net.kind === "wifi" ? "wi-fi" : "wired"} ↓${Net.rate} mb/s` : "offline") + (Audio.deaf ? " · mic off" : "") }
            M { y: 1312; text: (Vpn.state === "connected" ? "vpn " + Vpn.place : Vpn.state === "error" ? "vpn failed" : Vpn.state ? "vpn " + (Vpn.state === "disconnected" ? "off" : Vpn.state) : "no vpn") + (Updates.list.length ? ` · ${Updates.list.length} updates` : "") }
            Wait {
                visible: Notifs.unread > 0
                k: root.day
                anchors.right: parent.right
                y: 1310
                text: Notifs.unread + " waiting"
                MouseArea { anchors { fill: parent; margins: -8 } onClicked: Hyprland.dispatch(`hl.dsp.event("aryshell notices")`) }
            }

            Row {
                id: dock
                visible: Look.shows("dock")
                y: 1354
                readonly property var list: DesktopEntries.applications.values.length < 0 ? [] : [["kitty"], ["brave-browser"], ["code", "code-oss"], ["org.kde.dolphin"], ["mpv"], ["claude-desktop", "com.anthropic.Claude"]].map(ids => ids.map(id => DesktopEntries.heuristicLookup(id)).find(Boolean)).filter(Boolean)
                spacing: list.length > 1 ? (380 - 44 * list.length) / (list.length - 1) : 0
                Repeater {
                    model: dock.list
                    MouseArea {
                        id: app
                        required property var modelData
                        width: 44; height: 44
                        hoverEnabled: true
                        onClicked: modelData.execute()
                        Emblem { k: root.k; paper: true; app: Apps.ofEntry(app.modelData); width: 44; height: 44 }
                        Rectangle { visible: app.containsMouse; y: 50; width: 44; height: 3; color: root.day.c.deep }
                    }
                }
            }
        }
    }
}
