import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The cutting mat. On a screen without windows it lies full of stickers and paper. With windows there it is the sheet they
// are cut from: a dashed line runs around each one, and the one in front has the edge of a sticker. Nothing moves then.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    // The dashboard lies on the same mat, so what is on this one goes away for it.
    readonly property bool shown: Windows.bare.includes(modelData?.name) && !(Busy.sheet === "dashboard" && Busy.sheetScreen === modelData?.name)
    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === modelData?.name) ?? null
    readonly property var here: Windows.teams.find(s => s.id === Windows.idOf(monitor?.activeWorkspace)) ?? null
    readonly property bool ready: figure.ready
    // The launcher lays its own mat over everything between the bar and the dock. Behind those two this one goes on.
    readonly property bool launched: Busy.beside === modelData?.name && Themes.sourceOf("Launcher", Themes.now) === "sticker"

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    // Not the background: a wallpaper program may be there, in front of us.
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.bg

    // For the check scripts.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: Weather.text, cpu: Stats.cpu, title: Media.title, time: Media.time, playing: Media.playing, todo: Todo.rest.length, plan: Todo.next?.what ?? "", peak: Math.max(...Media.peaks), peaks: Media.peaks });
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 15 }

    Item {
        id: sheet
        width: root.width / scale
        height: root.height / scale
        // On a screen that stands upright the figure lies under the papers.
        readonly property bool upright: root.height > root.width
        scale: upright ? root.width / 1256 : root.height / 1440
        transformOrigin: Item.TopLeft
        readonly property real extra: width - 2560     // the figure stands at the right edge

        // ---- the mat full of stickers
        Item {
            anchors.fill: parent
            visible: root.shown
            Mat { anchors.fill: parent; c: root.c; from: sheet.upright ? [660, 1660, 560] : [1840 + sheet.extra, 700, 560] }

            Item {
                id: stage
                x: sheet.upright ? -990 : sheet.extra; y: sheet.upright ? 1020 : 0
                scale: sheet.upright ? 0.9 : 1
                transformOrigin: Item.TopLeft
                Figure {
                    id: figure
                    t: root.t
                    light: Look.light
                    picture: Look.picture("sticker")
                    x: 1236; y: 232
                }
                // With a song whose words are known the figure sings them.
                Bubble { id: song; visible: Lyrics.here && Look.shows("music"); sings: true; fades: Look.motion !== "none"; x: 1150 - (wide - 342); y: 206; rotation: -3; t: root.t; text: Lyrics.line || "♪"; says: Lyrics.next || (Lyrics.line ? "" : "only the music") }
                Bubble { visible: !song.visible; x: 1150; y: 206; rotation: -5; t: root.t; text: "おかえり"; says: "welcome back, " + Quickshell.env("USER") }
                Spark { x: 2330; y: 250; t: root.t; color: root.c.pink }
                Spark { x: 1270; y: 1130; width: 84; t: root.t; color: root.c.blue }
            }

            Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 72; y: 74; width: 960; height: 236 }
            Tape {
                visible: Look.shows("date")
                x: 86; y: 372; width: Math.max(470, date.implicitWidth + 120); height: 48
                rotation: -2
                color: root.c.pink
                Mono { id: date; t: root.t; anchors.centerIn: parent; text: Settings.date(clock.date, "dddd d MMM").toLowerCase() + " · week " + Words.week(clock.date); color: root.c.ink; font { pixelSize: 20; bold: true } }
            }

            Paper { visible: Look.shows("todo"); x: 84; y: 478; t: root.t; c: root.c; now: clock.date }

            Sky { visible: Look.shows("weather"); x: 548; y: 470; t: root.t; c: root.c; time: clock.date }

            // The month, with a pink line under the days that have a task.
            Card {
                id: month
                visible: Look.shows("month")
                x: 860; y: 470; width: 316; height: 340
                pad: 27
                t: root.t; c: root.c
                shadow: root.t.dark.acc
                readonly property var dates: Todo.tasks.filter(task => task.when)
                readonly property int coming: dates.filter(task => task.when >= clock.date && task.when.getMonth() === clock.date.getMonth() && task.when.getFullYear() === clock.date.getFullYear()).length
                head: Settings.date(clock.date, "MMMM").toLowerCase()
                fact: coming ? `<font color="${root.c.accText}"><b>${coming}</b></font> ${coming === 1 ? "event" : "events"} left` : ""
                Days { width: 262; t: root.t; c: root.c; today: clock.date; dates: month.dates }
                Mono {
                    t: root.t
                    y: 230; width: parent.width
                    textFormat: Text.StyledText
                    readonly property var next: Todo.next
                    text: next ? `<font color="${root.c.pinkText}"><b>${Words.daysTo(next.when, clock.date) ? Words.due(next, clock.date, Settings.date) : next.time && Settings.time(next.when) || "today"}</b></font> ` + next.what.replace(/[&<]/g, "") : "no plans with a date"
                    color: next ? root.c.fg : root.c.muted
                    font.pixelSize: 15
                }
            }

            // What plays. Blink stands on the card.
            Card {
                id: play
                visible: Look.shows("music")
                x: 84; y: 912; width: 690; height: 262
                pad: 27
                t: root.t; c: root.c
                shadow: root.t.dark.pink
                head: !Media.player || Media.playing ? "now playing" : "paused"
                fact: Audio.speaker ? `<font color="${root.c.accText}"><b>${Audio.muted ? "muted" : "sound"}</b></font>` + (Audio.muted ? "" : " · " + Audio.volume + "%") : ""
                readonly property var times: Media.time.split(" / ")
                readonly property real part: { const s = text => (text ?? "").split(":").reduce((all, n) => 60 * all + +n, 0); return times.length > 1 && s(times[1]) ? s(times[0]) / s(times[1]) : 0 }
                Mono { t: root.t; y: 4; width: 330; height: 34; text: Media.title.toLowerCase() || "nothing plays"; color: root.c.fg; font { pixelSize: 26; bold: true } }
                Mono { t: root.t; y: 40; width: 330; text: Media.player ? [Media.player.trackArtist, Media.player.trackAlbum].filter(s => s).join(" · ").replace(/\s+/g, " ").toLowerCase() || Media.player.identity.toLowerCase() : "blink is waiting for a song"; color: root.c.muted }
                Row {
                    visible: !!Media.player
                    y: 80
                    spacing: 15
                    component Knob: Item {
                        id: knob
                        property string sign
                        property bool on: false
                        property bool can: true
                        signal clicked
                        width: 46; height: 46
                        opacity: can ? 1 : 0.4
                        Rectangle { visible: knob.on; anchors { fill: parent; margins: -3 } radius: 26; color: root.c.edge }
                        Rectangle { anchors.fill: parent; radius: 23; color: knob.on ? root.t.dark.acc : press.containsMouse ? root.c.raised : root.c.card; border { width: 3; color: knob.on ? root.c.ink : root.c.edge } }
                        Picto { visible: knob.on; anchors.centerIn: parent; width: 20; height: 20; field: 20; solid: true; path: knob.on ? knob.sign : ""; color: root.c.ink }
                        Mono { t: root.t; visible: !knob.on; anchors.centerIn: parent; text: knob.sign; color: root.c.fg; font { pixelSize: 14; bold: true } }
                        MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; enabled: knob.can; onClicked: knob.clicked() }
                    }
                    Knob { sign: "prev"; can: Media.canPrevious; onClicked: Media.previous() }
                    Knob { on: true; sign: Media.playing ? "M5 4h3.5v12H5zM11.500 4H15v12h-3.5z" : "M6 3.500v13l10.500-6.500z"; onClicked: Media.toggle() }
                    Knob { sign: "next"; can: Media.canNext; onClicked: Media.next() }
                }
                Row {
                    id: wave
                    opacity: Media.playing ? 1 : 0.35
                    anchors.right: parent.right
                    y: 24
                    height: 102
                    spacing: 5
                    Repeater {
                        model: 20
                        Rectangle {
                            required property int index
                            anchors.bottom: parent.bottom
                            width: 14; height: Media.playing ? Math.max(8, Math.round(100 * (Media.peaks[index + 4] ?? 0))) : 8
                            topLeftRadius: 5; topRightRadius: 5
                            color: index % 5 === 2 ? root.t.dark.pink : root.t.dark.acc
                            border { width: 2; color: root.c.ink }
                        }
                    }
                }
                Row {
                    visible: play.times.length > 1
                    y: 146
                    spacing: 14
                    Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: play.times[0]; color: root.c.fg; font { pixelSize: 15; bold: true } }
                    Track { c: root.c; anchors.verticalCenter: parent.verticalCenter; width: 636 - 2 * 14 - 2 * 45; value: play.part; tone: root.t.dark.acc }
                    Small { anchors.verticalCenter: parent.verticalCenter; text: play.times[1] ?? "" }
                }
                Small { visible: play.times.length < 2; y: 148; text: !Media.player ? "play a song and its buttons show up here" : Media.time || "this player shows no time" }
            }
            Blink {
                id: blink
                visible: Look.shows("blink")
                t: root.t; light: Look.light
                x: play.visible ? 622 : 110; y: 808 + (play.visible ? 0 : 60); width: 118
                property bool shut: false
                mood: Notifs.now.length ? "alert" : Stats.cpu > 60 ? "busy" : Media.playing ? "music" : shut ? "shut" : "idle"
                // It blinks. Only on an empty screen, and for two frames.
                Timer { interval: 5200; repeat: true; running: blink.visible && root.shown && Look.motion === "full" && ["idle", "shut"].includes(blink.mood); onTriggered: { blink.shut = true; open.restart() } }
                Timer { id: open; interval: 140; onTriggered: blink.shut = false }
            }

            // The machine.
            Card {
                visible: Look.shows("machine")
                x: 818; y: 912; width: 358; height: 262
                pad: 27
                t: root.t; c: root.c
                shadow: root.t.dark.blue
                head: "machine"
                readonly property bool warm: Stats.cpu > 60 || Stats.gpu > 60
                fact: isNaN(Stats.cpu) ? "" : `<font color="${warm ? root.c.pinkText : root.c.accText}"><b>${warm ? "busy" : "calm"}</b></font>` + (system.up ? " · up " + system.up : "")
                Repeater {
                    id: rows
                    readonly property real step: count > 3 ? 35 : 43
                    readonly property var facts: {
                        const heat = n => isNaN(n) ? "" : " · " + Math.round(n) + "°";
                        return [
                            ["cpu", Stats.cpu / 100, Math.round(Stats.cpu) + "%" + heat(Stats.cpuHeat), root.t.dark.acc],
                            ["gpu", Stats.gpu / 100, Math.round(Stats.gpu) + "%" + heat(Stats.gpuHeat), root.t.dark.blue],
                            ["mem", Stats.memory / Stats.memoryAll, Stats.memory.toFixed(1) + " / " + Math.round(Stats.memoryAll), root.t.dark.pink],
                            ["disk", Stats.disk / Stats.diskAll, Math.round(Stats.disk) + " / " + Math.round(Stats.diskAll), root.t.dark.cream]
                        ].filter(row => !isNaN(row[1]));
                    }
                    model: rows.facts.length      // a number: a meter stays while its words change
                    Item {
                        id: line
                        readonly property var modelData: rows.facts[index] ?? rows.facts[0]
                        required property int index
                        y: rows.step * index; width: 304; height: 22
                        Small { anchors.verticalCenter: parent.verticalCenter; text: line.modelData[0] }
                        Track { c: root.c; x: 52; anchors.verticalCenter: parent.verticalCenter; width: 134; value: line.modelData[1]; tone: line.modelData[3] }
                        Mono { t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: line.modelData[2]; color: root.c.fg; font.bold: true }
                    }
                }
                Mono {
                    t: root.t
                    visible: Net.cards.length > 0
                    y: rows.step * rows.count + 1
                    textFormat: Text.StyledText
                    text: `<font color="${root.c.muted}">net</font> <b>` + (Net.online ? `↓ ${Net.rate} ↑ ${Net.up}</b> <font color="${root.c.muted}">mb/s</font>` : "off</b>") + (Updates.list.length ? `<font color="${root.c.muted}"> · ${Updates.list.length} updates</font>` : "")
                    color: root.c.fg
                    font.pixelSize: 15
                }
            }
        }
        QtObject {
            id: system
            property string up
            function read() {
                uptime.reload();
                const minutes = Math.floor(parseFloat(uptime.text()) / 60), d = Math.floor(minutes / 1440), h = Math.floor(minutes / 60);
                up = minutes >= 0 ? d ? d + " d" : h ? h + " h" : minutes + " min" : "";
            }
        }
        FileView { id: uptime; path: "/proc/uptime"; blockAllReads: true }
        Connections { target: clock; enabled: root.shown; function onDateChanged() { system.read() } }
        Component.onCompleted: system.read()

        // ---- the sheet the windows are cut from
        Loader { z: 1; anchors.fill: parent; active: root.launched; sourceComponent: Mat { c: root.c; from: [Math.max(40, sheet.width - 2000) + 580, 700, 760] } }
        Item {
            anchors.fill: parent
            visible: !root.shown
            Mat { anchors.fill: parent; c: root.c }
            // Where to cut: a dashed line in the gap around each window, and the sticker's edge around the one in front.
            Repeater {
                model: root.shown ? [] : root.here?.windows ?? []
                Item {
                    id: cut
                    required property var modelData
                    readonly property var w: modelData?.lastIpcObject ?? null
                    readonly property bool front: modelData === Windows.front
                    readonly property real edge: 3 / sheet.scale          // the border Hyprland draws
                    visible: !!w?.at && !w.floating && !w.fullscreen
                    x: ((w?.at?.[0] ?? 0) - (root.monitor?.x ?? 0)) / sheet.scale - edge
                    y: ((w?.at?.[1] ?? 0) - (root.monitor?.y ?? 0)) / sheet.scale - edge
                    width: (w?.size?.[0] ?? 0) / sheet.scale + 2 * edge
                    height: (w?.size?.[1] ?? 0) / sheet.scale + 2 * edge
                    Shape {
                        x: -8; y: -8
                        width: cut.width + 16; height: cut.height + 16
                        ShapePath {
                            strokeColor: root.c.faint
                            strokeWidth: 1.5
                            strokeStyle: ShapePath.DashLine
                            dashPattern: [5, 4]
                            fillColor: "transparent"
                            PathRectangle { width: cut.width + 16; height: cut.height + 16; radius: 25 }
                        }
                    }
                    Rectangle { visible: cut.front; anchors { fill: parent; margins: -4 } radius: 21; color: root.c.edge }
                    Rectangle { visible: cut.front; anchors { fill: parent; margins: -1.5 } radius: 18; color: root.c.ink }
                }
            }
            // Where the windows are is only known when somebody asks.
            Connections {
                target: Hyprland
                enabled: !root.shown
                function onRawEvent(event) {
                    if (["activewindowv2", "openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen", "workspacev2", "configreloaded"].includes(event.name)) refresh.restart();
                }
            }
            Connections { target: Themes; function onNowChanged() { settled.restart() } }     // the dock went or came: the windows have another size
            Timer { id: settled; interval: 400; onTriggered: refresh.restart() }
            Timer { id: refresh; interval: 30; onTriggered: Hyprland.refreshToplevels() }
        }
    }
}
