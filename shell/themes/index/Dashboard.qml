import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "pages.js" as Pages
import "plate.js" as Plate
import "skin.js" as Skin
import "words.js" as Words

// The dashboard: the day told in one paragraph as large as a headline, with the facts in ink and the words between them in
// grey. Around it what a paragraph cannot say: the song as a figure, the month, the plans, the machine in halftone and every
// workspace with the tag that brings you there.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: screen.height / 1440
    readonly property var english: Qt.locale("en_US")
    readonly property var player: Media.player
    readonly property int open: Windows.teams.reduce((n, team) => n + team.windows.length, 0)
    property bool full: false              // the halftones come a frame after the rest, so that it opens at once
    property real openedAt: Date.now()
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    function go(space, w) {
        leave();
        if (w) Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${w.address}" })`);
        else Windows.enter(space);
    }
    Component.onCompleted: { Hyprland.refreshToplevels(); Updates.look() }

    screen: bar.screen
    color: s.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: 52 * unit; bottom: 56 * unit }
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

    // ---- the paragraph
    function count(n, one, many) { return `${Words.number(n)} ${n === 1 ? one : many}` }
    function days(date) { const day = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()); return Math.round((day(date) - day(clock.date)) / 86400000) }
    function when(task) {
        const far = days(task.when);
        return (far === 0 ? "today" : far === 1 ? "tomorrow" : far < 7 ? "on " + task.when.toLocaleDateString(english, "dddd").toLowerCase() : "on " + task.when.toLocaleDateString(english, "d MMMM").toLowerCase()) + (task.time ? " at " + task.time : "");
    }
    readonly property string story: {
        const ink = text => `<font color="${s.fg}">${Words.escape(text)}</font>`, mark = text => `<font color="${s.accText}">${Words.escape(text)}</font>`, out = [];
        out.push(`it is ${ink(clock.date.toLocaleDateString(english, "dddd").toLowerCase() + ", the " + Words.ordinal(clock.date.getDate()) + " of " + clock.date.toLocaleDateString(english, "MMMM").toLowerCase())}.`);
        const now = Weather.now?.current, sun = Weather.text.match(/(sunrise|sunset) (\S+)$/);
        if (now) out.push(`${ink(Weather.name(now.weather_code) + " and " + Math.round(now.temperature_2m) + "°")} outside, the wind does ${Math.round(now.wind_speed_10m)} km/h` + (sun ? ` and the sun ${sun[1] === "sunrise" ? "comes up" : "goes down"} at ${ink(sun[2])}.` : "."));
        else out.push(Weather.place ? "the weather has not answered yet." : `the weather has no town yet: ${ink("aryshell weather <town>")} sets it.`);
        const next = Todo.next, n = Todo.tasks.length;
        if (!n) out.push(`${ink("nothing")} is left to do.`);
        else out.push(`${ink(count(n, "thing", "things"))} ${n === 1 ? "is" : "are"} left to do` + (next ? `; the next is ${mark(next.what.length > 48 ? next.what.slice(0, 47).trim() + "…" : next.what)} ${when(next)}.` : "."));
        const busy = Windows.teams.filter(team => team.windows.length).length;
        out.push(!open ? `${ink("no window")} is open.` : `${ink(count(open, "window", "windows"))} ${open === 1 ? "is" : "are"} open on ${count(busy, "workspace", "workspaces")}.`);
        const hours = Math.floor(minutes / 60), span = hours > 47 ? count(Math.floor(hours / 24), "day", "days") : hours ? count(hours, "hour", "hours") : count(minutes, "minute", "minutes");
        out.push(`the machine has been up for ${ink(span)}` + (Updates.state === "known" ? ` and ${Updates.list.length ? ink(count(Updates.list.length, "update", "updates")) + (Updates.list.length === 1 ? " waits." : " wait.") : "is up to date."}` : "."));
        return out.join(" ");
    }

    Item {
        id: sheet
        x: (root.width - width * scale) / 2
        y: -52 * root.unit
        width: 2560; height: 1440
        scale: Math.min(root.unit, root.width / 2560)
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            const team = event.text.trim() ? Windows.teams.find(team => team.mark === event.text) : null;
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space && root.player?.canTogglePlaying) root.player.togglePlaying();
            else if (event.key === Qt.Key_Left) month.turn--;
            else if (event.key === Qt.Key_Right) month.turn++;
            else if (event.key === Qt.Key_Home) month.turn = 0;
            else if (team) root.go(team);
            else event.accepted = false;
        }

        Mono {
            x: 88; y: 92
            s: root.s
            color: root.s.muted
            font { pixelSize: 15; letterSpacing: 1.2 }
            text: `// today · ${Qt.formatDate(clock.date, "yyyy-MM-dd")} · week ${month.now}`
        }
        Row {
            x: 1480 - width; y: 88
            spacing: 10
            Key { s: root.s; text: "esc" }
            Mono { height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 15; text: "closes" }
        }
        Serif {
            x: 88; y: 126
            width: 1400; height: 440
            verticalAlignment: Text.AlignVCenter
            s: root.s
            color: root.s.muted
            wrapMode: Text.Wrap
            textFormat: Text.StyledText
            elide: Text.ElideNone
            lineHeight: 1.02
            fontSizeMode: Text.VerticalFit
            minimumPixelSize: 34
            font.pixelSize: 58
            text: root.story
        }
        // the date from top to bottom
        Column {
            x: 1540; y: 96
            Repeater {
                model: [...`${Words.kanji(clock.date.getMonth() + 1)}月${Words.kanji(clock.date.getDate())}日 ${"日月火水木金土"[clock.date.getDay()]}曜日`]
                Text { required property string modelData; width: 24; height: 29; horizontalAlignment: Text.AlignHCenter; color: root.s.muted; font { family: root.s.kanji; pixelSize: 24 } text: modelData }
            }
        }

        // ---- the figure: what plays
        Frame {
            id: song
            // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
            readonly property string cover: /^(file:|data:image\/)/.test(root.player?.trackArtUrl ?? "") ? root.player.trackArtUrl : ""
            x: 1628; y: 92
            width: 844; height: 484
            s: root.s
            crumbs: ["fig. 01", !root.player ? "silence" : Media.playing ? "now playing" : "paused"]
            note: root.player ? Media.time : ""

            // Without a song the picture of the desktop looks at you, or the mark of the site when there is none.
            Item {
                visible: !root.player
                anchors.fill: parent
                clip: true
                Image {
                    id: eyes
                    visible: status === Image.Ready
                    width: parent.width; height: width * 1130 / 1486
                    y: -100
                    source: root.player ? "" : Look.picture("index")
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 1720
                    layer { enabled: eyes.visible; effect: MultiEffect { saturation: -1 } }
                }
                Image { visible: !root.player && eyes.status !== Image.Ready; source: visible ? Plate.mark(840, 442, 14, root.s.fg, root.s.acc, [{ x: 420, w: 70 }], { x: 560, y: 300, w: 180, h: 48 }) : "" }
                TitleBox { x: 28; y: 28; s: root.s; size: 54; text: "無音" }
                Rectangle {
                    x: 28; y: parent.height - height - 24
                    width: hush.implicitWidth + 40; height: 84
                    color: root.s.tile
                    border { width: 1; color: root.s.paper }
                    Serif { id: hush; x: 20; y: 11; s: root.s; color: root.s.paper; font.pixelSize: 27; text: "nothing is playing." }
                    Mono { x: 20; y: 49; s: root.s; color: "#a9a79f"; font.pixelSize: 15; text: "play a song to see it here" }
                }
            }

            Item {
                visible: !!root.player
                anchors.fill: parent
                Rectangle {
                    x: 26; y: 26
                    width: 262; height: 262
                    color: root.s.tile
                    border { width: 1; color: root.s.muted }
                    Image { visible: sleeve.status !== Image.Ready && !!root.player; anchors.centerIn: parent; source: visible ? Plate.mark(260, 260, 10, root.s.paper, root.s.lamp, [{ x: 104, w: 48 }], { x: 150, y: 190, w: 80, h: 22 }) : "" }
                    TitleBox { visible: sleeve.status !== Image.Ready; x: 18; y: 18; s: root.s; size: 34; text: "音楽" }
                    Image { id: sleeve; visible: status === Image.Ready; anchors { fill: parent; margins: 1 } source: song.cover; sourceSize: Qt.size(520, 520); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
                Column {
                    x: 316; y: 20
                    width: 498
                    Serif {
                        width: parent.width
                        s: root.s
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        lineHeight: 0.95
                        font.pixelSize: text.length > 44 ? 32 : 42
                        text: Notifs.clean(Media.title, 90)
                    }
                    Item { width: 1; height: 8 }
                    Serif { width: parent.width; s: root.s; font.pixelSize: 23; text: Notifs.clean(root.player?.trackArtist ?? "", 90) || "unknown artist" }
                    Mono { visible: text; width: parent.width; height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: Notifs.clean(root.player?.trackAlbum ?? "", 90) }
                }
                // who can play
                Row {
                    visible: Mpris.players.values.length > 1
                    x: 316; y: 206
                    spacing: 10
                    Repeater {
                        model: Mpris.players.values.slice(0, 4)
                        Pill { required property var modelData; s: root.s; on: modelData === root.player; text: Notifs.clean(modelData.identity, 12).toLowerCase(); onClicked: Media.chosen = modelData.dbusName }
                    }
                }
                Row {
                    x: 316; y: 256
                    spacing: 10
                    Pill { s: root.s; visible: root.player?.canGoPrevious ?? false; text: "back"; onClicked: root.player.previous() }
                    Pill { s: root.s; visible: root.player?.canTogglePlaying ?? false; on: true; text: Media.playing ? "pause" : "play"; onClicked: root.player.togglePlaying() }
                    Pill { s: root.s; visible: root.player?.canGoNext ?? false; text: "next"; onClicked: root.player.next() }
                    Item { width: 4; height: 1 }
                    Key { s: root.s; anchors.verticalCenter: parent.verticalCenter; visible: root.player?.canTogglePlaying ?? false; text: "space" }
                }
                // what came out of the speaker in the last five seconds
                Loader {
                    x: 36; y: 306
                    active: root.full && !!root.player
                    visible: !Lyrics.line        // the words take its place
                    sourceComponent: Tone { s: root.s; ground: root.s.card; grid: 12; rows: 7; levels: Media.playing ? Media.wave.map(v => Math.sqrt(v)) : Array(64).fill(0) }
                }
                Verse { visible: !!Lyrics.line; x: 26; y: 298; width: 788; s: root.s; large: 36; small: 29; after: 18 }
                Rectangle {
                    visible: root.player?.lengthSupported ?? false
                    x: 26; y: 410
                    width: 788; height: 8
                    color: root.s.ghost
                    Rectangle { height: 8; width: root.player?.length > 0 ? parent.width * Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0; color: root.s.acc }
                    MouseArea {
                        anchors { fill: parent; topMargin: -12; bottomMargin: -12 }
                        enabled: root.player?.canSeek ?? false
                        function go(x) { root.player.position = root.player.length * Math.max(0, Math.min(1, x / width)) }
                        onPressed: event => go(event.x)
                        onPositionChanged: event => go(event.x)
                    }
                }
            }
        }

        // ---- the month
        Section { x: 88; y: 610; width: 620; s: root.s; title: month.name; lit: month.turn !== 0; link: month.turn !== 0; count: month.turn ? "back to this month" : month.plan ? "" : "← → month"; onOpened: month.turn = 0 }
        Month { id: month; readonly property int now: { const d = clock.date, th = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7); return 1 + Math.floor(Math.round((th - new Date(th.getFullYear(), 0, 1)) / 86400000) / 7) } x: 88; y: 646; width: 620; s: root.s; row: 42; size: 18 }
        Mono { x: 88; y: 944; width: 620; s: root.s; font.pixelSize: 15; text: month.plan }

        // ---- what is planned, on six ruled lines
        Item {
            id: jobs
            readonly property var list: [...(Todo.next ? [Todo.next] : []), ...Todo.rest.filter(task => task.when).sort((a, b) => a.when - b.when), ...Todo.rest.filter(task => !task.when)]
            x: 772; y: 610
            width: 708
            Section { width: parent.width; s: root.s; title: "to do"; lit: jobs.list.length > 0; count: jobs.list.length ? jobs.list.length + " left" : "all done" }
            Repeater {
                model: 6
                Item {
                    id: job
                    required property int index
                    readonly property var task: jobs.list[index] ?? null
                    readonly property bool more: index === 5 && jobs.list.length > 6
                    readonly property bool next: !!task && task === Todo.next
                    y: 30 + 50 * index
                    width: 708; height: 50
                    Rectangle { anchors.fill: parent; visible: job.next; color: Qt.alpha(root.s.acc, 0.08) }
                    Mono { visible: !!job.task; height: 49; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: job.more ? " +" : "[ ]" }
                    Serif {
                        x: 52
                        width: 636 - due.implicitWidth; height: 49
                        verticalAlignment: Text.AlignVCenter
                        s: root.s
                        color: job.task ? root.s.fg : root.s.muted
                        font.pixelSize: 23
                        text: job.more ? `and ${Words.number(jobs.list.length - 5)} more in todo.txt` : job.task?.what ?? (job.index === 0 ? "nothing. add a line to todo.txt." : "")
                    }
                    Mono {
                        id: due
                        anchors { right: parent.right; rightMargin: job.next ? 8 : 0 }
                        height: 49
                        verticalAlignment: Text.AlignVCenter
                        s: root.s
                        color: job.next ? root.s.accText : root.s.muted
                        font.pixelSize: 15
                        text: !job.task?.when || job.more ? "" : job.task.when < clock.date ? "late" : root.when(job.task).replace("on ", "")
                    }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                }
            }
        }

        // ---- the machine
        Item {
            x: 1544; y: 610
            width: 928
            Section { width: parent.width; s: root.s; title: `machine · ${/^ID="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux"} · ${kernel.text().trim()}`; lit: Net.online; count: Net.online ? "net ↓ " + Net.rate + " mb/s" : "offline" }
            Repeater {
                id: machine
                readonly property var rows: [
                    { name: "cpu", big: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                    { name: "gpu", big: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                    { name: "memory", big: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory },
                    { name: "disk", big: Math.round(Stats.disk), note: "of " + Math.round(Stats.diskAll) + " gb", past: null }]
                model: rows.length      // a number: a meter stays while its words change
                Item {
                    id: meter
                    readonly property var modelData: machine.rows[index] ?? machine.rows[0]
                    required property int index
                    y: 42 + 86 * index
                    width: parent.width; height: meter.modelData.past ? 86 : 50
                    Serif { id: big; height: 52; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 46; text: meter.modelData.big }
                    Mono { x: 0; y: 54; s: root.s; color: root.s.muted; font.pixelSize: 15; text: [meter.modelData.name, meter.modelData.note].filter(part => part).join(" · ") }
                    Loader {
                        x: 208; y: 4
                        active: root.full
                        sourceComponent: meter.modelData.past ? curve : share
                        Component { id: curve; Tone { s: root.s; levels: meter.modelData.past.map(v => v / 100); grid: 12; rows: 6 } }
                        Component { id: share; Tone { s: root.s; ink: root.s.fg; grid: 12; rows: 3; levels: Array.from({ length: 60 }, (_, i) => Stats.diskAll > 0 && i < 60 * Stats.disk / Stats.diskAll ? 1 : 0) } }
                    }
                }
            }
        }

        // ---- every workspace, with the tag that brings you there
        Rectangle { y: 1006; x: -sheet.x / sheet.scale; width: root.width / sheet.scale; height: 2; color: root.s.fg }
        Item {
            id: shelf
            readonly property var teams: Windows.teams.slice(0, 9)
            readonly property real side: Math.min(470, (width - 24 * (teams.length - 1)) / teams.length)
            x: 88; y: 1016
            width: 2384
            Section { width: parent.width; s: root.s; title: "workspaces · " + (root.open ? root.count(root.open, "window", "windows") + " open" : "nothing open"); lit: false; count: "click a number to go there" }
            Row {
                y: 46
                spacing: 24
                Repeater {
                    model: shelf.teams
                    Item {
                        id: team
                        required property var modelData
                        required property int index
                        readonly property bool here: index === Windows.current
                        readonly property int count: modelData.windows.length
                        width: shelf.side; height: 26 + stage.height
                        Mono { width: parent.width - tally.width - 10; s: root.s; color: team.here ? root.s.accText : root.s.fg; text: Words.space(team.modelData) }
                        Mono { id: tally; anchors.right: parent.right; s: root.s; color: root.s.muted; font.pixelSize: 15; text: team.here ? "here" : team.count || "empty" }
                        Item {
                            id: stage
                            y: 28
                            width: parent.width; height: Math.round(width * 9 / 16)
                            Rectangle { anchors.fill: parent; color: over.containsMouse ? root.s.ghost : root.s.card; border { width: team.here ? 2 : 1; color: team.here ? root.s.acc : over.containsMouse ? root.s.fg : root.s.light ? root.s.muted : root.s.line } }
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.go(team.modelData) }
                            Serif { visible: !team.count && team.width > 250; anchors.centerIn: parent; s: root.s; color: root.s.muted; text: "nothing open" }
                            Repeater {
                                model: Pages.lay(team.modelData.windows, Hyprland.focusedMonitor, stage.width - 24, stage.height - 24, 10, root.unit)
                                Item {
                                    id: win
                                    required property var modelData
                                    readonly property var w: modelData.window
                                    readonly property bool front: w === Windows.front
                                    x: 12 + modelData.x; y: 12 + modelData.y
                                    width: modelData.w; height: modelData.h
                                    Rectangle { anchors { fill: parent; margins: -1 } color: near.containsMouse || win.front ? root.s.acc : root.s.muted }
                                    Rectangle { anchors { fill: parent; margins: near.containsMouse ? 1 : 0 } color: root.s.bg }
                                    // One still for each.
                                    WindowView { id: still; anchors { fill: parent; margins: near.containsMouse ? 1 : 0 } w: win.w; capture: root.open <= 16; layer { enabled: still.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) } }
                                    Tile { readonly property real most: Math.min(parent.width, parent.height); anchors { right: parent.right; bottom: parent.bottom; margins: still.hasContent ? 5 : (parent.height - height) / 2; rightMargin: still.hasContent ? 5 : (parent.width - width) / 2 } s: root.s; w: win.w; bare: !still.hasContent; width: Math.min(still.hasContent ? 34 : 200, 0.55 * most); height: width }
                                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: root.go(team.modelData, win.w) }
                                }
                            }
                            Rectangle {
                                x: -1; y: -1
                                width: 44; height: 44
                                color: root.s.tile
                                border { width: 1; color: team.here ? root.s.lamp : root.s.paper }
                                Text { anchors { centerIn: parent; verticalCenterOffset: -2 } color: root.s.lamp; font { family: root.s.mono; bold: true; pixelSize: 26 } text: team.modelData.mark }
                            }
                        }
                    }
                }
            }
        }
    }
}
