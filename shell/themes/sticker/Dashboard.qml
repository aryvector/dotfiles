import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The dashboard: the windows are cleared off the mat and what is known lies on it. The day at the left, as on the desktop,
// what plays as a record in the middle, at the right a photo of every workspace, and the machine measured with tape.
// Super+Shift+X or a click on the clock; Esc or a click on the bare mat closes it. The islands and the dock stay.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var d: t.dark
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // as the bar
    readonly property real wide: screen.width / unit
    readonly property real fits: Math.min(1, wide / 2560)     // a screen that is less wide gets all of it smaller
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: { Hyprland.refreshToplevels(); Updates.look() }

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: Math.round(83 * unit); bottom: Math.round(119 * unit) }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: os; path: "/etc/os-release"; blockLoading: true; printErrors: false }
    FileView { id: kernel; path: "/proc/sys/kernel/osrelease"; blockLoading: true; printErrors: false }
    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: clock; function onDateChanged() { uptime.reload() } }

    component Bold: Mono { t: root.t; color: root.c.fg; font { pixelSize: 17; bold: true } }
    component Small: Mono { t: root.t; color: root.c.muted }
    component Still: MouseArea { anchors.fill: parent }      // a click on a sticker is not a click on the mat

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    // As on the screen itself, so that the grid goes on under the islands and the dock.
    Item {
        y: -root.margins.top
        width: root.wide; height: root.screen.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space) Media.toggle();
            else if (event.key === Qt.Key_Left) days.turn--;
            else if (event.key === Qt.Key_Right) days.turn++;
            else if (event.key === Qt.Key_Home) days.turn = 0;
            else event.accepted = false;
        }
        Mat { anchors.fill: parent; c: root.c }
        // The ruler of the mat.
        Repeater {
            model: Math.ceil(root.wide / 32)
            Rectangle { required property int index; x: 32 * index; y: 86; width: 2; height: index % 5 ? 8 : 18; color: root.c.faint; opacity: 0.7 }
        }

        Item {
            id: all
            width: 2560; height: 1440
            scale: root.fits
            transformOrigin: Item.Top
            x: (root.wide - width) / 2; y: (parent.height - 1440 * root.fits) / 2

            // ---- the day, where the desktop has it
            Clock { t: root.t; x: 72; y: 96; size: 224 }
            Tape {
                x: 86; y: 366; width: Math.max(470, date.implicitWidth + 120); height: 48
                rotation: -2
                color: root.d.pink
                Mono { id: date; t: root.t; anchors.centerIn: parent; text: Settings.date(clock.date, "dddd d MMM").toLowerCase() + " · week " + Words.week(clock.date); color: root.d.ink; font { pixelSize: 20; bold: true } }
            }
            Todos { x: 84; y: 462; t: root.t; c: root.c }
            Sky { x: 548; y: 458; z: naming ? 1 : 0; rotation: 2; full: true; t: root.t; c: root.c; time: clock.date }
            Card {
                id: month
                x: 84; y: 882; width: 410; height: 400
                t: root.t; c: root.c
                stops: true
                shadow: root.d.acc
                head: Settings.date(days.first, "MMMM yyyy").toLowerCase()
                readonly property var hovered: isNaN(days.hovered) ? null : days.due(days.hovered)
                Turns { anchors { right: parent.right; rightMargin: -8 } y: -40; t: root.t; c: root.c; away: days.turn !== 0; onTurned: by => days.turn += by; onBack: days.turn = 0 }
                Days { id: days; turns: true; t: root.t; c: root.c; today: clock.date; dates: Todo.tasks.filter(task => task.when); width: 362; row: weeks > 5 ? 38 : 45 }
                Mono {
                    t: root.t
                    y: 278; width: parent.width
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    textFormat: Text.StyledText
                    readonly property var next: Todo.next
                    readonly property string says: {
                        const line = (day, what) => `<font color="${root.c.pinkText}"><b>${day}</b></font> ` + what.replace(/[&<]/g, "");
                        if (month.hovered) return line(Settings.date(days.hovered, "ddd d").toLowerCase(), month.hovered.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || "nothing planned");
                        return next ? line(Words.daysTo(next.when, clock.date) ? Words.due(next, clock.date, Settings.date) + (next.time ? " " + Settings.time(next.when) : "") : next.time ? Settings.time(next.when) : "today", next.what) : "no plans with a date";
                    }
                    text: says
                    color: next || month.hovered ? root.c.fg : root.c.muted
                }
            }
            // What this machine is: a sticker like the ones on a lid.
            Item {
                id: lid
                x: 548; y: 898; width: 270; height: 384
                rotation: -2
                readonly property int minutes: Math.floor(parseFloat(uptime.text()) / 60) || 0
                Rectangle { x: 11; y: 11; width: parent.width; height: parent.height; radius: 18; color: root.c.shade; antialiasing: true }
                Rectangle { anchors { fill: parent; margins: -3 } radius: 21; color: root.c.edge; antialiasing: true }
                Rectangle { anchors.fill: parent; radius: 18; color: root.d.acc; border { width: 3; color: root.d.ink } antialiasing: true }
                Still {}
                Mono { t: root.t; x: 24; y: 20; width: 222; height: 40; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; text: (/^NAME="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux").toLowerCase(); color: root.d.ink; font { pixelSize: 28; bold: true } }
                Column {
                    x: 24; y: 68
                    Repeater {
                        model: [
                            ["kernel", kernel.text().trim()],
                            ["up", (lid.minutes >= 1440 ? Math.floor(lid.minutes / 1440) + " d " : "") + (lid.minutes >= 60 ? Math.floor(lid.minutes / 60) % 24 + " h " : "") + lid.minutes % 60 + " min"],
                            ["net", Net.online ? "↓ " + Net.rate + " mb/s" : "off"],
                            ["updates", Updates.state === "known" ? Updates.list.length ? Updates.list.length + " waiting" : "none" : Updates.busy ? "asking …" : Updates.state === "failed" ? "no answer" : ""]].filter(row => row[1])
                        Item {
                            id: fact
                            required property var modelData
                            required property int index
                            width: 222; height: 74
                            Dashes { width: parent.width; color: root.d.ink }
                            Mono { t: root.t; y: 12; text: fact.modelData[0]; color: "#2b3600"; font.pixelSize: 15 }
                            Mono { t: root.t; y: 34; width: 222; height: 26; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 15; text: fact.modelData[1]; color: root.d.ink; font { pixelSize: 20; bold: true } }
                        }
                    }
                }
            }

            // ---- the record
            Record {
                id: record
                x: 932; y: 178
                t: root.t; c: root.c
                // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
                cover: /^(file:|data:image\/)/.test(Media.player?.trackArtUrl ?? "") ? Media.player.trackArtUrl : ""
                Still { anchors { fill: undefined; centerIn: parent } width: 620; height: 620; onClicked: Media.toggle() }
            }
            Spark { x: 868; y: 150; width: 84; t: root.t; color: root.d.pink }
            Spark { visible: !Lyrics.here; x: 1586; y: 760; width: 64; t: root.t; color: root.d.blue }
            Blink { x: 900; y: 746; width: 128; t: root.t; light: Look.light; mood: Media.playing ? "music" : Media.player ? "idle" : "look" }
            Bubble { visible: Lyrics.here; west: true; sings: true; fades: Look.motion !== "none"; broad: 560; x: 1044; y: 676; rotation: -1.5; t: root.t; text: Lyrics.line || "♪"; says: Lyrics.next || (Lyrics.line ? "" : "only the music") }
            Item {
                id: song
                x: 884; y: 862; width: 736; height: 116
                rotation: -1.5
                Rectangle { x: 10; y: 10; width: parent.width; height: parent.height; radius: 16; color: root.c.shade; antialiasing: true }
                Rectangle { anchors { fill: parent; margins: -4 } radius: 20; color: root.d.white; antialiasing: true }
                Rectangle { anchors.fill: parent; radius: 16; color: root.d.cream; border { width: 4; color: root.d.ink } antialiasing: true }
                Still {}
                Mono { t: root.t; x: 28; y: 17; width: 680; height: 48; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; text: Media.player ? Notifs.clean(Media.title, 90).toLowerCase() : "nothing plays"; color: root.d.ink; font { pixelSize: 38; bold: true } }
                Mono { t: root.t; x: 28; y: 69; width: 680; text: Media.player ? [Media.player.trackArtist, Media.player.trackAlbum].map(s => Notifs.clean(s ?? "", 60)).filter(s => s).join(" · ").toLowerCase() || "unknown artist" : "start a song anywhere, blink puts it on"; color: "#3a382f"; font.pixelSize: 18 }
            }
            Item {
                id: deck
                x: 884; y: 1010; width: 736; height: 272
                readonly property var player: Media.player
                readonly property bool known: !!player?.lengthSupported && player.length > 0
                Still {}
                Row {
                    y: 2
                    spacing: 16
                    component Knob: Item {
                        id: knob
                        property string sign
                        property bool on: false
                        property bool can: true
                        signal clicked
                        width: 60; height: 60
                        opacity: can ? 1 : 0.4
                        Rectangle { visible: knob.on; anchors { fill: parent; margins: -3 } radius: 33; color: root.c.edge }
                        Rectangle { anchors.fill: parent; radius: 30; color: knob.on ? root.d.acc : press.containsMouse ? root.c.raised : root.c.card; border { width: 3; color: knob.on ? root.d.ink : root.c.edge } }
                        Picto { anchors.centerIn: parent; width: 26; height: 26; field: 20; solid: true; path: knob.sign; color: knob.on ? root.d.ink : root.c.fg }
                        MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; enabled: knob.can; onClicked: knob.clicked() }
                    }
                    Knob { sign: "M4 4h2.5v12H4zM16 4v12L7.500 10z"; can: Media.canPrevious; onClicked: Media.previous() }
                    Knob { on: can; sign: Media.playing ? "M5 4h3.5v12H5zM11.500 4H15v12h-3.5z" : "M6 3.500v13l10.500-6.500z"; can: !!deck.player?.canTogglePlaying; onClicked: Media.toggle() }
                    Knob { sign: "M13.500 4H16v12h-2.500zM4 4v12l8.5-6z"; can: Media.canNext; onClicked: Media.next() }
                }
                Track {
                    c: root.c
                    x: 246; y: 10; width: parent.width - x; height: 24
                    tone: root.d.acc
                    slides: deck.known && deck.player.canSeek
                    value: deck.known ? deck.player.position / deck.player.length : 0
                    onMoved: v => deck.player.position = v * deck.player.length
                }
                Bold { x: 246; y: 42; text: Media.time.split(" / ")[0]; font.pixelSize: 16 }
                Small { anchors.right: parent.right; y: 42; text: deck.player ? Media.time.split(" / ")[1] ?? "no length" : "" }
                Mixer { y: 86; width: parent.width; t: root.t; c: root.c; node: Audio.speaker; label: "sound"; tone: root.d.pink }
                Small { visible: !Audio.speaker; y: 96; text: "no speaker" }
                Small { y: 151; text: "from" }
                Row {
                    x: 100; y: 144
                    spacing: 14
                    Repeater {
                        model: Mpris.players.values.slice(0, 4)
                        Pill { required property var modelData; t: root.t; c: root.c; size: 15; most: 110; button: true; on: modelData === deck.player; text: Notifs.clean(modelData.identity, 14).toLowerCase(); onClicked: Media.chosen = modelData.dbusName }
                    }
                    Small { visible: !deck.player; height: 34; verticalAlignment: Text.AlignVCenter; text: "no player is open" }
                }
                Dashes { y: 204; width: parent.width; weight: 3; color: root.c.faint; opacity: 0.6 }
                Row {
                    y: 226
                    spacing: 12
                    component Cap: Key { t: root.t; size: 15 }
                    component Told: Small { height: 31; rightPadding: 14; verticalAlignment: Text.AlignVCenter }
                    Cap { text: "←" } Cap { text: "→" } Told { text: "month" }
                    Cap { visible: !!deck.player; text: "space" } Told { visible: !!deck.player; text: Media.playing ? "pause" : "play" }
                    Cap { text: "esc" } Told { text: "close" }
                }
            }

            // ---- a photo of every workspace
            Item {
                id: photos
                x: 1708; y: 128; width: 790
                readonly property var teams: Windows.teams.slice(0, 9)
                readonly property int columns: teams.length > 4 ? 3 : 2
                readonly property int count: Windows.teams.reduce((n, team) => n + team.windows.length, 0)
                Repeater {
                    model: photos.teams
                    Item {
                        id: photo
                        required property var modelData
                        required property int index
                        readonly property bool big: photos.columns === 2
                        readonly property bool here: index === Windows.current
                        readonly property var screen: Hyprland.workspaces.values.find(s => Windows.idOf(s) === modelData.id)?.monitor ?? Hyprland.focusedMonitor
                        // Of a screen that stands upright a narrow picture, whole.
                        readonly property real broad: (screen?.width ?? 2560) / (screen?.scale ?? 1)
                        readonly property real long: (screen?.height ?? 1440) / (screen?.scale ?? 1)
                        readonly property real k: Math.min((width - 24) / broad, 0.7 * width / long)
                        readonly property real tall: long * k
                        function depth(w) { return w.lastIpcObject.fullscreen ? 2 : w.lastIpcObject.floating ? 1 : 0 }
                        function area(w) { const [wide = 0, high = 0] = w.lastIpcObject.size ?? []; return wide * high }
                        width: big ? 376 : 246; height: tall + (big ? 70 : 58)
                        x: (index % photos.columns) * (big ? 414 : 272); y: Math.floor(index / photos.columns) * (big ? 336 : 232) + (index % 2 ? 14 : 0)
                        rotation: [-2, 1.6, 1.2, -1.4, 2, -1.8][index % 6]
                        Rectangle { x: 9; y: 9; width: parent.width; height: parent.height; radius: 6; color: photo.here ? root.d.acc : root.c.shade; antialiasing: true; border { width: photo.here && Look.light ? 3 : 0; color: root.d.ink } }
                        Rectangle { anchors.fill: parent; radius: 6; color: root.d.white; border { width: 3; color: root.d.ink } antialiasing: true }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const s = photo.modelData; root.leave(); Windows.enter(s) } }
                        Rectangle {
                            x: 12; y: 12; width: parent.width - 24; height: photo.tall
                            color: root.c.bg
                            clip: true
                            Mat { visible: !photo.modelData.windows.length; anchors.fill: parent; c: root.c }
                            Blink { visible: !photo.modelData.windows.length; anchors.centerIn: parent; width: 0.6 * photo.tall; t: root.t; light: Look.light; mood: "sleep" }
                            Repeater {
                                // What floats over what is tiled, the small over the large, so that each can be clicked. Fullscreen over all.
                                model: [...photo.modelData.windows].reverse().sort((a, b) => photo.depth(a) - photo.depth(b) || photo.area(b) - photo.area(a))
                                Rectangle {
                                    id: win
                                    required property var modelData
                                    readonly property var at: modelData.lastIpcObject
                                    visible: !!at.at
                                    x: ((at.at?.[0] ?? 0) - (photo.screen?.x ?? 0)) * photo.k + (photo.width - 24 - photo.broad * photo.k) / 2
                                    y: ((at.at?.[1] ?? 0) - (photo.screen?.y ?? 0)) * photo.k
                                    width: Math.max(40, (at.size?.[0] ?? 0) * photo.k); height: Math.max(32, (at.size?.[1] ?? 0) * photo.k)
                                    color: root.c.win
                                    // One still for each.
                                    WindowView { id: still; anchors.fill: parent; w: win.modelData; capture: photos.count <= 16 }
                                    Rectangle { anchors.fill: parent; antialiasing: true; color: "transparent"; border { width: near.containsMouse ? 4 : 2; color: near.containsMouse ? root.d.pink : win.modelData === Windows.front ? root.d.acc : root.d.faint } }
                                    Sticker {
                                        readonly property real side: Math.min(still.hasContent ? photo.big ? 46 : 34 : 72, 0.8 * win.height, 0.8 * win.width)
                                        x: still.hasContent ? win.width - side - 4 : (win.width - side) / 2; y: still.hasContent ? win.height - side - 4 : (win.height - side) / 2
                                        width: side; height: side
                                        t: root.t; w: win.modelData
                                    }
                                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Windows.go(win.modelData) } }
                                }
                            }
                        }
                        // A clipped picture that is turned has rough edges: the frame lies over them.
                        Rectangle { x: 10; y: 10; width: parent.width - 20; height: photo.tall + 4; radius: 4; antialiasing: true; color: "transparent"; border { width: 4; color: root.d.ink } }
                        Mono { t: root.t; x: 18; y: photo.tall + (photo.big ? 28 : 22); width: parent.width - 36 - many.width - 8; text: Windows.called(photo.modelData); color: root.d.ink; font { pixelSize: photo.big ? 21 : 17; bold: true; underline: over.containsMouse } }
                        Mono { id: many; t: root.t; anchors { right: parent.right; rightMargin: 18 } y: photo.tall + (photo.big ? 31 : 23); text: photo.modelData.windows.length ? photo.modelData.windows.length + (photo.modelData.windows.length === 1 ? " window" : photo.big ? " windows" : "") : "empty"; color: "#5c594f"; font.pixelSize: 15 }
                        Tape { visible: !photo.here; anchors.horizontalCenter: parent.horizontalCenter; y: -15; width: photo.big ? 120 : 84; height: 28; rotation: photo.index % 2 ? 4 : -3; color: [root.d.pink, root.d.blue][photo.index % 2] }
                        Pill { visible: photo.here; anchors.horizontalCenter: parent.horizontalCenter; y: -19; t: root.t; c: root.d; size: 15; on: true; tone: root.d.pink; text: photo.big ? "you are here" : "here" }
                    }
                }
            }

            // ---- the machine: how long is the tape
            Item {
                id: measure
                x: 1708; y: 850; width: 790; height: 432
                readonly property bool warm: Stats.cpu > 60 || Stats.gpu > 60
                readonly property real most: 480
                // Name, share, number, what goes with it, two colours. The strips stay and only what is new is drawn again.
                readonly property var rows: {
                    const heat = n => isNaN(n) ? "" : Math.round(n) + "°";
                    return [
                        ["cpu", Stats.cpu / 100, Math.round(Stats.cpu) + "%", heat(Stats.cpuHeat), root.d.acc, "#a8d900"],
                        ["gpu", Stats.gpu / 100, Math.round(Stats.gpu) + "%", heat(Stats.gpuHeat), root.d.blue, "#a6e4ff"],
                        ["memory", Stats.memory / Stats.memoryAll, Stats.memory.toFixed(1), "of " + Math.round(Stats.memoryAll) + " gb", root.d.pink, "#ff94ac"],
                        ["disk", Stats.disk / Stats.diskAll, String(Math.round(Stats.disk)), "of " + Math.round(Stats.diskAll) + " gb", Look.light ? "#c9bd96" : root.d.cream, Look.light ? "#ded4b3" : "#d9cfb2"]];
                }
                Still {}
                Blink { x: 0; y: 10; width: 116; t: root.t; light: Look.light; mood: measure.warm ? "busy" : "idle" }
                Mono { t: root.t; x: 136; y: 34; text: isNaN(Stats.cpu) ? "measuring" : measure.warm ? "hard at work" : "all calm"; color: root.c.fg; font { pixelSize: 34; bold: true } }
                Small { x: 136; y: 82; text: "the longer the tape, the more is in use"; font.pixelSize: 15 }
                Column {
                    y: 142
                    Repeater {
                        model: 4
                        Item {
                            id: strip
                            required property int index
                            readonly property var modelData: measure.rows[index]
                            visible: !isNaN(modelData[1])
                            width: 790; height: 56
                            Bold { anchors.verticalCenter: parent.verticalCenter; text: strip.modelData[0] }
                            Dashes { x: 90; y: 27; width: measure.most; color: root.c.line; opacity: 0.8 }
                            Tape {
                                x: 90; y: 10
                                width: Math.max(26, Math.round(measure.most * Math.min(1, strip.modelData[1] || 0))); height: 36
                                rotation: [-0.5, 0.4, -0.3, 0.5][strip.index]
                                color: strip.modelData[4]; stripe: strip.modelData[5]
                                opacity: 1
                            }
                            Row {
                                x: 590; height: parent.height
                                spacing: 10
                                Bold { anchors.baseline: note.baseline; text: strip.modelData[2]; font.pixelSize: 28 }
                                Small { id: note; y: 21; text: strip.modelData[3] }
                            }
                        }
                    }
                }
                // the ruler it is measured with
                Item {
                    x: 90; y: 374; width: measure.most
                    Rectangle { width: parent.width + 2; height: 2; color: root.c.fg }
                    Repeater { model: 21; Rectangle { required property int index; x: index * measure.most / 20; width: 2; height: index % 5 ? 8 : 16; color: root.c.fg } }
                    Repeater { model: [0, 25, 50, 75, 100]; Small { required property int modelData; x: modelData * measure.most / 100 - width / 2; y: 22; text: modelData; font.pixelSize: 15 } }
                    Small { x: 500; y: 22; text: "percent"; font.pixelSize: 15 }
                }
            }
        }
    }
}
