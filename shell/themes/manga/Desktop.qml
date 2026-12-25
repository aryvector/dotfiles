import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "gfx.js" as Gfx
import "pages.js" as Pages
import "skin.js" as Skin

// A page of manga. Without windows its panels are the widgets; with windows it is the paper they are printed on, with a
// caption tab over each tiled one. The tabs stand in the gutter, below the windows, so they cover nothing.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var s: Skin.of(t, Look.light)
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: hero.status !== Image.Loading

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === modelData?.name) ?? null
    readonly property var space: monitor?.activeWorkspace ?? null
    readonly property int page: Windows.teams.findIndex(team => team.id === Windows.idOf(space))
    readonly property var letters: Pages.slots(Windows.teams, Windows.current, Windows.front)
    readonly property int panels: Windows.teams[page]?.windows.length ?? 0

    readonly property var today: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    readonly property var english: Qt.locale("en_US")
    function day(date) { return new Date(date.getFullYear(), date.getMonth(), date.getDate()) }
    function daysTo(date) { return Math.round((day(date) - today) / 86400000) }
    // ISO 8601: the week belongs to the year of its Thursday.
    readonly property int week: {
        const thursday = new Date(today);
        thursday.setDate(today.getDate() + 3 - (today.getDay() + 6) % 7);
        return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
    }

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: s.bg

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }
    // For the checks.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: outside.text, next: said.text, todo: jobs.shown.map(task => task.what), song: song.text, time: Media.time,
                games: Games.counts, cpu: Stats.cpu, peak: Math.max(...Media.peaks), tabs: tabs.model.values.map(w => [Pages.LETTERS[root.letters.indexOf(w)] ?? "", w.lastIpcObject.class]) });
        }
    }

    // hypr.lua says when a window has another size or place.
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "custom" && event.data === "aryshell panels") Hyprland.refreshToplevels() }
    }
    Component.onCompleted: Hyprland.refreshToplevels()

    Dots {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 0.6
        visible: !root.shown
        grow: true
        most: 3.4
        ink: root.s.line
    }
    Repeater {
        id: tabs
        model: ScriptModel {
            values: {
                if (root.shown) return [];
                const all = (Windows.teams[root.page]?.windows ?? []).filter(w => w.lastIpcObject.at), big = all.filter(w => w.lastIpcObject.fullscreen);
                // A maximised window hides the others; 2 is fullscreen, over this too.
                return (big.length ? big.filter(w => w.lastIpcObject.fullscreen === 1) : all).filter(w => !w.lastIpcObject.floating);
            }
        }
        CaptionTab {
            required property var modelData
            readonly property var box: modelData.lastIpcObject
            s: root.s
            w: modelData
            front: modelData === Windows.front
            letter: Pages.LETTERS[root.letters.indexOf(modelData)] ?? ""
            x: box.at[0] - root.modelData.x + 18
            y: box.at[1] - root.modelData.y - 4 - 27
            most: box.size[0] - 44
        }
    }

    Item {
        id: sheet
        x: (root.width - width * scale) / 2
        width: 2560
        height: 1440
        scale: Math.min(root.width / 2560, root.height / 1440)
        transformOrigin: Item.TopLeft

        Mono {
            x: 40; y: 1409; height: 22
            s: root.s
            color: root.s.muted
            font { pixelSize: 16; letterSpacing: 0.96 }
            text: `${Quickshell.env("USER")}/index_ · issue ${Settings.date(clock.date, "d MMM").toLowerCase()} · ${system.name} · ` + (Windows.teams.length === 1 ? "1 page" : `${Windows.teams.length} pages`)
                + (Updates.list.length ? ` · ${Updates.list.length} ${Updates.list.length === 1 ? "update" : "updates"} waiting` : "")
                + (root.panels ? ` · ${root.panels} ${root.panels === 1 ? "panel" : "panels"} on this one` : "")
        }
        Mono {
            anchors { right: parent.right; rightMargin: 40 }
            y: 1409; height: 22
            s: root.s
            color: root.s.muted
            font { pixelSize: 16; letterSpacing: 0.96 }
            text: "page " + (Windows.teams[root.page]?.mark ?? "")
        }
        FileView {
            id: system
            path: "/etc/os-release"
            blockLoading: true
            readonly property string name: (/^ID="?([^"\n]*)/m.exec(text())?.[1] ?? "linux")
        }

        Item {
            visible: root.shown
            anchors.fill: parent

            // ---- the clock. First its lines, then the gutter and the picture over what sticks out on the left.
            Rectangle { x: 1724; y: 88; width: 796; height: 312; color: root.s.card }
            Item {
                x: 1724; y: 88
                width: 796; height: 312
                clip: true
                Lines { anchors.fill: parent; path: Gfx.focus; box: Qt.size(1000, 400); ink: root.s.fg; opacity: 0.9 }
            }
            Poly { fill: root.s.bg; points: [[1700, 84], [1778, 84], [1778, 88], [1724, 400], [1700, 404]] }
            Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 1800; y: 146; width: 664; height: 210 }
            Tag { x: 1784; y: 88; s: root.s; text: Settings.date(clock.date, "ddd d MMM").toLowerCase() + " · week " + root.week }

            // ---- the picture
            Poly { fill: root.s.print; points: [[40, 88], [1760, 88], [1600, 1010], [40, 1010]] }
            Item {
                x: 40; y: 88
                width: 1330; height: 922
                clip: true
                // The figure is somebody's picture, see wallpapers/others/README.md.
                Image {
                    id: hero
                    width: 1720; height: 922
                    source: Look.picture("manga")
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 1720
                    // Printed: its white is the paper's.
                    layer { enabled: status === Image.Ready; effect: MultiEffect { colorization: 1; colorizationColor: root.s.print } }
                }
                // Without one the page prints the day.
                Item {
                    visible: hero.status !== Image.Ready
                    anchors.fill: parent
                    Rectangle { anchors.fill: parent; color: root.s.black }
                    Lines { x: -160; y: -60; width: 1700; height: 1100; path: Gfx.focus; box: Qt.size(1000, 400); ink: root.s.print; opacity: 0.85 }
                    Dots { width: parent.width; anchors.bottom: parent.bottom; height: 420; grow: true; most: 5; ink: root.s.print; opacity: 0.35 }
                    Inked {
                        x: 330; y: 400
                        s: root.s
                        size: 300
                        edge: 18
                        drop: 18
                        fill: root.s.print
                        ink: root.s.black
                        text: "日月火水木金土"[clock.date.getDay()] + "曜日"
                    }
                }
            }
            Poly { fill: root.s.spot; points: [[1370, 88], [1760, 88], [1600, 1010], [1210, 1010]] }
            Column {
                x: 1500; y: 148
                width: 100
                Repeater {
                    model: [clock.date.getMonth() + 1, "月", clock.date.getDate(), "日", "号"]
                    Dela {
                        required property var modelData
                        s: root.s
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData
                        color: root.s.black
                        font.pixelSize: 76
                        height: 80
                        transform: Scale { origin.x: width / 2; xScale: Math.min(1, 84 / width) }
                    }
                }
            }
            Rectangle {
                x: 84; y: 966 - height
                visible: Look.shows("weather")
                width: outside.implicitWidth + 54; height: 102
                color: root.s.black
                border { width: 3; color: root.s.white }
                Mono { x: 27; y: 17; s: root.s; color: "#a9a79f"; font { pixelSize: 16; letterSpacing: 0.96 } text: !Weather.now ? "// today" : "// outside" + (Weather.now.current.time ? ", " + Settings.time(new Date(Weather.now.current.time)) : "") }
                Serif {
                    id: outside
                    x: 27; y: 44
                    s: root.s
                    color: root.s.white
                    textFormat: Text.StyledText
                    text: {
                        const now = Weather.now?.current, left = Math.round((new Date(root.today.getFullYear() + 1, 0, 1) - root.today) / 86400000);
                        const spot = text => `<font color="${root.s.acc}">${text}</font>`;
                        if (!now) return `${clock.date.toLocaleDateString(root.english, "dddd")}. ` + spot(left === 1 ? "The last day" : left + " days") + (left === 1 ? " of the year." : " left in the year.");
                        const said = `${Math.round(now.temperature_2m)}° and ${Weather.name(now.weather_code)}.`, wet = Weather.hours.find(hour => hour.code > 50);
                        if (wet && now.weather_code < 51) return `${said} ${spot(wet.name[0].toUpperCase() + wet.name.slice(1))} by ${wet.at}${/m$/.test(wet.at) ? "" : ":00"}.`;
                        const sun = Weather.text.match(/(sunrise|sunset) (.+)$/);
                        return `${said} Wind ${Math.round(now.wind_speed_10m)} km/h` + (sun ? `, ${sun[1]} at ${spot(sun[2])}.` : ".");
                    }
                }
            }
            // The song's words, cut out and stuck into the panel. While only the music plays a note stands there.
            Item {
                id: words
                readonly property string line: Lyrics.line
                visible: Lyrics.here && Look.shows("music")
                x: 84; y: 826 - height
                width: line ? 548 : 92; height: line ? sung.height + 48 + (after.visible ? 46 : 0) : 92
                onLineChanged: if (visible && root.shown && Look.motion !== "none") stick.restart()
                NumberAnimation { id: stick; target: words; property: "scale"; from: 0.94; to: 1; duration: 120; easing.type: Easing.OutQuad }
                Rectangle { x: 12; y: 12; width: parent.width; height: parent.height; color: root.s.acc }
                Rectangle { anchors.fill: parent; color: root.s.paper; border { width: 5; color: root.s.black } }
                Dela { visible: !words.line; anchors.centerIn: parent; s: root.s; color: root.s.black; font.pixelSize: 52; text: "♪" }
                Dela {
                    id: sung
                    visible: words.line
                    x: 26; y: 24
                    width: parent.width - 52
                    s: root.s
                    color: root.s.black
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    lineHeight: 0.84
                    // As large as the lines allow; a short Japanese line has no gaps to break at, so it stays on one.
                    font.pixelSize: /[\u3040-\u9fff]/.test(text) && text.length < 16 ? Math.min(46, 490 / text.length) : Math.max(25, Math.min(46, 1500 / text.length))
                    text: words.line
                }
                Serif { id: after; visible: words.line && Lyrics.next; x: 26; y: parent.height - 50; width: parent.width - 52; s: root.s; color: root.t.light.muted; font.pixelSize: 24; text: Lyrics.next }
            }
            Balloon {
                x: 120; y: 176
                width: 540; height: 250
                visible: Look.shows("todo") && !Busy.beside     // then she asks what to open
                s: root.s
                tip: Qt.point(624, 254)
                from: Qt.point(518, 165)
                Column {
                    anchors.centerIn: parent
                    width: 420
                    Mono { width: parent.width; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.black; font { pixelSize: 16; bold: true; letterSpacing: 0.96 } text: "// next up" }
                    Serif {
                        id: said
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        s: root.s
                        color: root.s.black
                        font.pixelSize: 30
                        text: Todo.next ? Todo.next.what[0].toUpperCase() + Todo.next.what.slice(1) + "," : "Nothing has a date."
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8
                        readonly property var due: Todo.next ? Pages.due(Todo.next, root.daysTo(Todo.next.when), Todo.next.time ? Settings.time(Todo.next.when) : "") : ["", "The page is yours."]
                        Rectangle {
                            visible: !!Todo.next
                            width: date.implicitWidth + 12; height: 37
                            color: root.s.acc
                            Serif { id: date; x: 6; s: root.s; color: root.s.black; font.pixelSize: 30; text: parent.parent.due[0] }
                        }
                        Serif { s: root.s; color: root.s.black; font.pixelSize: 30; visible: text; text: parent.due[1] }
                    }
                }
            }

            // ---- now playing
            Poly { fill: root.s.card; points: [[1721, 416], [2520, 416], [2520, 700], [1672, 700]] }
            Item {
                x: 1672; y: 416
                width: 848; height: 284
                visible: Look.shows("music")
                Dela {
                    anchors { right: parent.right; rightMargin: 44 }
                    y: 30
                    visible: !!Media.player
                    s: root.s
                    rotation: 12
                    color: root.s.accText
                    font.pixelSize: 76
                    text: "♪"
                }
                Dela {
                    id: song
                    x: 96; y: 54
                    width: 610
                    s: root.s
                    font.pixelSize: 46
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 34
                    elide: Text.ElideRight
                    text: Media.title.toLowerCase() || "nothing playing"
                }
                Mono {
                    x: 96; y: 114
                    width: 600
                    s: root.s
                    color: root.s.muted
                    text: Media.player ? [Media.player.trackArtist, Media.player.trackAlbum, Media.time].filter(part => part).join(" · ").replace(/\s+/g, " ").replace(/\b0(?=\d:)/g, "").toLowerCase() : "play a song and it shows up here"
                }
                Row {
                    x: 90; y: 218
                    spacing: 14
                    visible: !!Media.player
                    Repeater {
                        model: [["previous", Media.player?.canGoPrevious], [Media.playing ? "pause" : "play", Media.player?.canTogglePlaying], ["next", Media.player?.canGoNext]]
                        MouseArea {
                            id: press
                            required property var modelData
                            width: 38; height: 38
                            enabled: !!modelData[1]
                            hoverEnabled: true
                            onClicked: modelData[0] === "previous" ? Media.player.previous() : modelData[0] === "next" ? Media.player.next() : Media.player.togglePlaying()
                            Glyph { anchors.centerIn: parent; name: press.modelData[0]; full: true; ink: !press.enabled ? root.s.muted : press.containsMouse ? root.s.accText : root.s.fg; width: 28; height: 28 }
                        }
                    }
                }
                // Silence has a sound of its own in manga.
                Inked {
                    visible: !Media.player
                    anchors { right: parent.right; rightMargin: 44; bottom: parent.bottom; bottomMargin: 34 }
                    s: root.s
                    size: 84
                    edge: 3
                    ink: root.s.card
                    text: "シーン"
                }
                Row {
                    visible: !!Media.player
                    x: 425; y: 158
                    height: 96
                    spacing: 5
                    readonly property real loudest: Math.max(...Media.peaks)
                    Repeater {
                        model: 28     // out of 24
                        Rectangle {
                            required property int index
                            readonly property real place: index * 23 / 27
                            readonly property real level: Media.peaks[Math.floor(place)] * (1 - place % 1) + Media.peaks[Math.ceil(place)] * (place % 1)
                            readonly property bool loud: level > 0.1 && level >= 0.97 * parent.loudest
                            anchors.bottom: parent.bottom
                            width: 9
                            height: 6 + 90 * level
                            color: loud ? root.s.acc : root.s.fg
                            border { width: loud && Look.light ? 2 : 0; color: root.s.fg }
                        }
                    }
                }
            }
            Tag { visible: Look.shows("music"); x: 1727; y: 416; s: root.s; text: !Media.player || Media.playing ? "now playing" : "paused" }

            // ---- the machine
            Poly { fill: root.s.card; points: [[1669, 716], [2520, 716], [2520, 1010], [1618, 1010]] }
            Column {
                x: 1722; y: 774
                visible: Look.shows("system")
                Gauge { s: root.s; label: "cpu"; level: Stats.cpu / 100; value: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%"; unit: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°" }
                Gauge { s: root.s; label: "gpu"; level: Stats.gpu / 100; value: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%"; unit: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°" }
                Gauge { s: root.s; label: "mem"; spot: true; level: Stats.memory / Stats.memoryAll; value: `${Stats.memory.toFixed(1)} / ${Math.floor(Stats.memoryAll)}`; unit: "gb" }
                // Full is the fastest it has been since the shell started: nobody knows what the line can do.
                Gauge {
                    s: root.s
                    property real most: 1
                    readonly property real now: Net.online ? Number(Net.rate) : 0
                    onNowChanged: most = Math.max(most, now)
                    label: "net"; level: now / most; value: Net.online ? "↓ " + Net.rate : "off"; unit: Net.online ? "mb/s" : ""
                }
            }
            Tag { visible: Look.shows("system"); x: 1675; y: 716; s: root.s; text: "machine" }

            // ---- the week and what is to do
            Poly { fill: root.s.card; points: [[40, 1026], [1500, 1026], [1560, 1400], [40, 1400]] }
            Row {
                x: 74; y: 1080
                spacing: 10
                visible: Look.shows("week")
                Repeater {
                    model: 7
                    Rectangle {
                        id: box
                        required property int index
                        readonly property date when: { const d = new Date(root.today); d.setDate(d.getDate() - Settings.column(d) + index); return d }
                        readonly property int off: root.daysTo(when)
                        readonly property color ink: off === 0 ? root.s.black : off < 0 ? root.s.muted : root.s.fg
                        readonly property var jobs: Todo.tasks.filter(task => task.when && root.day(task.when).getTime() === when.getTime())
                        width: 112; height: 250
                        color: off === 0 ? root.s.acc : "transparent"
                        border { width: 3; color: off === 0 && !Look.light ? root.s.acc : ink }
                        Mono { x: 13; y: 15; s: root.s; color: box.ink; font { pixelSize: 16; bold: true } text: box.when.toLocaleDateString(root.english, "ddd").toLowerCase() }
                        Dela { x: 12; y: 46; s: root.s; color: box.ink; font.pixelSize: 44; text: box.when.getDate() }
                        Mono {
                            x: 13; y: 108
                            width: 90; height: 126
                            s: root.s
                            color: box.ink
                            font.pixelSize: 16
                            wrapMode: Text.Wrap
                            maximumLineCount: 6
                            text: box.jobs.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join("\n")
                        }
                    }
                }
            }
            Tag { visible: Look.shows("week"); x: 40; y: 1026; s: root.s; text: "this week" }
            MouseArea { visible: Look.shows("todo"); x: 960; y: 1056; width: 570; height: 330; onClicked: Busy.toggle("dashboard") }
            Column {
                id: jobs
                readonly property var done: Todo.done.slice(0, Math.max(0, Math.min(2, 4 - Todo.rest.length)))
                readonly property var shown: [...done.map(what => ({ what, done: true })), ...Todo.rest].slice(0, 4)
                x: 970; y: 1080
                visible: Look.shows("todo")
                Repeater {
                    model: jobs.shown
                    Item {
                        id: job
                        required property var modelData
                        width: 540; height: 58
                        Rectangle { y: 14; width: 30; height: 30; color: job.modelData.done ? root.s.acc : "transparent"; border { width: 3; color: root.s.fg } }
                        Serif { x: 48; width: 480; height: 56; verticalAlignment: Text.AlignVCenter; s: root.s; font { pixelSize: 29; strikeout: !!job.modelData.done } color: job.modelData.done ? root.s.muted : root.s.fg; text: job.modelData.what }
                        Row { y: 56; spacing: 6; Repeater { model: 45; Rectangle { width: 6; height: 2; color: root.s.muted } } }
                    }
                }
                Serif { visible: !jobs.shown.length; height: 58; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 29; text: "Nothing to do." }
                Mono {
                    height: 50
                    verticalAlignment: Text.AlignVCenter
                    s: root.s
                    color: root.s.muted
                    font.pixelSize: 17
                    text: Todo.rest.length > 4 ? `and ${Todo.rest.length - 4} more, click for all of them` : "click to add, tick or change"
                }
            }
            Tag { visible: Look.shows("todo"); x: 970; y: 1026; s: root.s; text: "to do" + (Todo.done.length ? ` · ${Todo.done.length} of ${Todo.done.length + Todo.tasks.length}` : Todo.rest.length ? " · " + Todo.rest.length : "") }

            // ---- the shelf
            Poly { fill: root.s.card; points: [[1518, 1026], [2520, 1026], [2520, 1400], [1578, 1400]] }
            Shelf { visible: Look.shows("games"); x: 1618; y: 1061; width: 866; s: root.s; games: Games.list.slice(0, 7) }
            Serif { visible: Look.shows("games") && !Games.all; x: 1618; y: 1275; s: root.s; font.pixelSize: 29; text: "An empty shelf. No games installed." }
            Tag { visible: Look.shows("games"); x: 1530; y: 1026; s: root.s; text: Games.all ? "shelf · last played" : "shelf" }
            Mono { visible: Look.shows("games") && Games.all > 7; anchors.right: parent.right; anchors.rightMargin: 76; y: 1038; s: root.s; color: root.s.muted; font.pixelSize: 16; text: `7 of ${Games.all}` }

            // ---- the ink around all of it
            Repeater {
                model: [[[40, 88], [1760, 88], [1600, 1010], [40, 1010]], [[1778, 88], [2520, 88], [2520, 400], [1724, 400]], [[1721, 416], [2520, 416], [2520, 700], [1672, 700]],
                        [[1669, 716], [2520, 716], [2520, 1010], [1618, 1010]], [[40, 1026], [1500, 1026], [1560, 1400], [40, 1400]], [[1518, 1026], [2520, 1026], [2520, 1400], [1578, 1400]]]
                // Half a pixel aside: five units then end on whole pixels.
                Poly { required property var modelData; x: 0.5; y: 0.5; points: modelData; stroke: root.s.fg; thick: 5 }
            }
        }
    }
}
