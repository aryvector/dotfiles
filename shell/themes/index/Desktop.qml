import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "pages.js" as Pages
import "plate.js" as Plate
import "skin.js" as Skin
import "sky.js" as Sky
import "words.js" as Words

// One more page of the site: the day in three signs, sections with dashed rows, and one picture on a plate. With windows
// it is the page behind them, with the title strip over each tiled one. The strips stand in the gutter, so they cover nothing.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var s: Skin.of(t, Look.light)
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: picture.status !== Image.Loading

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === modelData?.name) ?? null
    readonly property int page: Windows.teams.findIndex(team => team.id === Windows.idOf(monitor?.activeWorkspace))
    readonly property var letters: Pages.slots(Windows.teams, Windows.current, Windows.front)

    readonly property var today: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    function day(date) { return new Date(date.getFullYear(), date.getMonth(), date.getDate()) }
    function daysTo(date) { return Math.round((day(date) - today) / 86400000) }
    // ISO 8601: the week belongs to the year of its Thursday.
    readonly property int week: {
        const thursday = new Date(today);
        thursday.setDate(today.getDate() + 3 - (today.getDay() + 6) % 7);
        return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
    }
    // "in 13 min", "fri", "3 jan": how far a task is.
    function until(task) {
        const minutes = Math.round((task.when - clock.date) / 60000), days = daysTo(task.when);
        if (minutes < 0) return "late";
        if (days > 0) return "due " + (days === 1 ? "tomorrow" : Settings.date(task.when, days < 7 ? "ddd" : "d MMM")).toLowerCase();
        return !task.time ? "today" : minutes < 1 ? "now" : minutes < 60 ? `in ${minutes} min` : `in ${Math.floor(minutes / 60)} h` + (minutes % 60 ? ` ${minutes % 60} min` : "");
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
            return JSON.stringify({ shown: root.shown, weather: Look.shows("weather") ? Weather.text : "", next: Todo.next?.what ?? "", todo: Todo.rest.map(task => task.what), song: song.text, time: Media.time,
                games: Games.counts, cpu: Stats.cpu, peak: Math.max(...Media.peaks), tabs: strips.model.values.map(w => [Words.LETTERS[root.letters.indexOf(w)] ?? "", w.lastIpcObject.class]) });
        }
    }

    // hypr.lua says when a window has another size or place.
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "custom" && event.data === "aryshell panels") Hyprland.refreshToplevels() }
    }
    Component.onCompleted: Hyprland.refreshToplevels()

    Repeater {
        id: strips
        model: ScriptModel {
            values: {
                if (root.shown) return [];
                const all = (Windows.teams[root.page]?.windows ?? []).filter(w => w.lastIpcObject.at), big = all.filter(w => w.lastIpcObject.fullscreen);
                // A maximised window hides the others; 2 is fullscreen, over this too.
                return (big.length ? big.filter(w => w.lastIpcObject.fullscreen === 1) : all).filter(w => !w.lastIpcObject.floating);
            }
        }
        Rectangle {
            id: strip
            required property var modelData
            readonly property var box: modelData.lastIpcObject
            readonly property bool front: modelData === Windows.front
            readonly property string letter: Words.LETTERS[root.letters.indexOf(modelData)] ?? ""
            x: box.at[0] - (root.modelData?.x ?? 0) - 1
            y: box.at[1] - (root.modelData?.y ?? 0) - 1 - 28
            width: box.size[0] + 2; height: 29
            color: root.s.strip
            border { width: 1; color: front ? root.s.fg : root.s.line }
            Crumbs {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                s: root.s
                parts: Words.crumbs(Apps.of(strip.modelData), strip.modelData.title)
                strong: strip.front
                caret: strip.front
                most: strip.width - 64
            }
            Mono { anchors { right: parent.right; rightMargin: 13; verticalCenter: parent.verticalCenter } s: root.s; color: strip.front ? root.s.accText : root.s.muted; font.pixelSize: 16; text: strip.letter }
        }
    }

    Item {
        id: sheet
        visible: root.shown
        width: root.width / scale
        height: 1440
        scale: Math.min(root.width / 2560, root.height / 1440)
        transformOrigin: Item.TopLeft

        // ---- the column
        Mono {
            x: 88; y: 122
            s: root.s
            color: root.s.muted
            font { pixelSize: 16; letterSpacing: 1.2 }
            text: `// ${Settings.date(clock.date, "dddd").toLowerCase()} · ${Qt.formatDate(clock.date, "yyyy-MM-dd")} · week ${root.week}`
        }
        Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 88; y: 170; width: 786; height: 272 }
        // ---- the day in three signs: the weather, what is to do, the machine
        Row {
            id: lede
            readonly property var now: Look.shows("weather") ? Weather.now?.current ?? null : null
            readonly property int left_: Math.round((new Date(root.today.getFullYear() + 1, 0, 1) - root.today) / 86400000)
            readonly property bool night: { const day = Weather.now?.daily; return !!day && (clock.date < new Date(day.sunrise[0]) || clock.date > new Date(day.sunset[0])) }
            readonly property int load: Stats.cpu > 50 ? 2 : Stats.cpu > 15 ? 1 : 0       // so that it changes when something happens and not every two seconds
            readonly property var next: Todo.next ?? Todo.tasks[0] ?? null
            readonly property var signs: [
                !Look.shows("weather") ? null : now ? { rows: Sky.small(Sky.PICTURES[Sky.kind(now.weather_code, night)]), big: Math.round(now.temperature_2m) + "°", say: Weather.name(now.weather_code), wide: 236 }
                    : { rows: Sky.year(left_), big: left_ === 1 ? "1 day" : left_ + " days", say: "left in the year", wide: 276, town: true },
                !Look.shows("todo") ? null : { rows: Sky.tasks(Todo.tasks.length, !!Todo.next), big: Todo.tasks.length ? Todo.tasks.length + " to do" : "all done", say: !next ? "nothing is left" : [Todo.next?.time && Settings.time(next.when), next.what].filter(part => part).join(" "), wide: 0 },
                !Look.shows("system") || isNaN(Stats.cpu) ? null : { rows: Sky.load(load), big: ["quiet", "at work", "busy"][load], say: !Net.online ? "offline" : Number(Net.rate) > 1 ? "downloading" : "online", wide: 236 }].filter(sign => sign)
            x: 88; y: 498
            Repeater {
                model: lede.signs.length      // a number: a sign stays while its words change
                Item {
                    id: sign
                    required property int index
                    readonly property var one: lede.signs[index] ?? lede.signs[0]
                    width: one.wide || 800 - lede.signs.reduce((sum, other) => sum + other.wide, 0); height: 72
                    Sky { y: 6; s: root.s; rows: sign.one.rows }
                    Serif { x: 106; width: parent.width - x - 14; height: 44; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 34; text: sign.one.big }
                    Mono { x: 106; y: 46; width: parent.width - x - 14; s: root.s; color: root.s.muted; text: sign.one.say }
                    MouseArea { anchors.fill: parent; onClicked: if (sign.one.town && !Weather.place) Settings.show("weather"); else Busy.toggle("dashboard") }
                }
            }
        }

        // ---- the machine
        Item {
            x: 88; y: 628
            width: 800; height: 52
            visible: Look.shows("system")
            Rectangle { width: parent.width; height: 1; color: root.s.muted }
            Rectangle { y: 51; width: parent.width; height: 1; color: root.s.muted }
            Row {
                id: facts
                readonly property var list: [["cpu", isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%"], ["gpu", isNaN(Stats.gpu) ? "" : Math.round(Stats.gpu) + "%"],
                    ["mem", `${Stats.memory.toFixed(1)} of ${Math.round(Stats.memoryAll)} gb`], ["temp", isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°"],
                    ["net", Net.online ? "↓ " + Net.rate + " mb/s" : "off"]].filter(fact => fact[1])
                // As wide as it gets, so that nothing moves when a digit comes.
                function widest(fact) { return 9.6 * (fact[0].length + 3 + Math.max(fact[1].length, ({ cpu: 3, gpu: 3, net: Net.online ? 10 : 0 })[fact[0]] ?? 0)) }
                height: parent.height
                spacing: (800 - list.reduce((sum, fact) => sum + widest(fact), 0)) / Math.max(1, list.length - 1)
                Repeater {
                    model: 5
                    Mono {
                        required property int index
                        readonly property var fact: facts.list[index] ?? null
                        visible: !!fact
                        height: 52
                        width: fact ? facts.widest(fact) : 0
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideNone
                        s: root.s
                        textFormat: Text.StyledText
                        text: fact ? `<font color="${root.s.muted}">${fact[0]}</font> <font color="${root.s.accText}">·</font> ${fact[1]}` : ""
                    }
                }
            }
        }

        // ---- what is to do, on five ruled lines
        Item {
            id: jobs
            readonly property var list: Todo.all.filter(task => !task.done)
            // At most two that are done, and never in the place of an open one.
            readonly property var done: Todo.all.filter(task => task.done).slice(0, Math.max(0, Math.min(2, 5 - list.length)))
            readonly property var lines: [...done, ...list]
            x: 88; y: 711
            width: 800
            visible: Look.shows("todo")
            Section { width: parent.width; s: root.s; title: "today"; lit: jobs.list.length > 0; count: jobs.list.length ? jobs.list.length + " left" : "all done" }
            Repeater {
                model: 5
                Item {
                    id: job
                    required property int index
                    readonly property var task: jobs.lines[index] ?? null
                    readonly property bool done: !!task?.done
                    readonly property bool more: index === 4 && jobs.list.length > 5
                    readonly property bool next: !!task && task === Todo.next
                    y: 30 + 50 * index
                    width: 800; height: 50
                    Rectangle { anchors.fill: parent; visible: job.next; color: Qt.alpha(root.s.acc, 0.08) }
                    Mono { visible: !!job.task; height: 49; verticalAlignment: Text.AlignVCenter; s: root.s; color: job.done ? root.s.accText : root.s.muted; text: job.more ? " +" : job.done ? "[x]" : "[ ]" }
                    Mono { visible: !!job.task && !job.more; x: 62; height: 49; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: job.task?.time ? Settings.time(job.task.when) : "—" }
                    MouseArea { enabled: !!job.task && !job.more; width: 50; height: 50; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                    MouseArea { x: 50; width: 750; height: 50; onClicked: Busy.toggle("dashboard") }
                    Serif {
                        x: Settings.twelve ? 156 : 142           // after "11:55 pm"
                        width: 782 - x - far.implicitWidth; height: 49
                        verticalAlignment: Text.AlignVCenter
                        s: root.s
                        color: job.task && !job.done ? root.s.fg : root.s.muted
                        text: job.more ? `and ${Words.number(jobs.list.length - 4)} more` : job.task?.what ?? (job.index === 0 ? "nothing. click to write one." : "")
                    }
                    Mono {
                        id: far
                        anchors { right: parent.right; rightMargin: job.next ? 8 : 0 }
                        height: 49
                        verticalAlignment: Text.AlignVCenter
                        s: root.s
                        color: job.next ? root.s.accText : root.s.muted
                        font.pixelSize: 16
                        text: !job.task || job.more ? "" : job.done ? "done" : job.task.when ? root.until(job.task) : "todo"
                    }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                }
            }
        }

        // ---- now playing
        Item {
            x: 88; y: 1023
            width: 800
            visible: Look.shows("music")
            Section {
                width: parent.width
                s: root.s
                title: !Media.player || Media.playing ? "now playing" : "paused"
                lit: !!Media.player
                count: Media.player ? [(Media.player.identity ?? "").toLowerCase(), Media.time].filter(part => part).join(" · ") : "silence"
            }
            Serif { id: song; y: 46; width: 370; height: 38; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 27; text: Media.player ? Media.title : "nothing" }
            Mono { y: 84; width: 370; s: root.s; color: root.s.muted; text: Media.player ? [Media.player.trackArtist, Media.player.trackAlbum].filter(part => part).join(" · ").replace(/\s+/g, " ") : "play a song to see it here" }
            Row {
                y: 114
                spacing: 18
                visible: !!Media.player
                Repeater {
                    model: [["previous", Media.player?.canGoPrevious], [Media.playing ? "pause" : "play", Media.player?.canTogglePlaying], ["next", Media.player?.canGoNext]]
                    Mono {
                        id: press
                        required property var modelData
                        visible: !!modelData[1]
                        s: root.s
                        color: over.containsMouse ? root.s.accText : root.s.fg
                        font.pixelSize: 16
                        text: modelData[0]
                        MouseArea {
                            id: over
                            anchors { fill: parent; margins: -8 }
                            hoverEnabled: true
                            onClicked: press.modelData[0] === "previous" ? Media.player.previous() : press.modelData[0] === "next" ? Media.player.next() : Media.player.togglePlaying()
                        }
                    }
                }
            }
            Halftone { x: 380; y: 46; columns: 28; ink: Media.player ? root.s.fg : root.s.muted; levels: Media.player ? Media.peaks : [] }
            Rectangle {
                y: 150
                width: parent.width; height: 8
                color: root.s.ghost
                Rectangle { visible: !!Media.player?.lengthSupported; height: 8; width: Media.player?.length > 0 ? parent.width * Math.min(1, Media.player.position / Media.player.length) : 0; color: root.s.acc }
            }
        }

        // ---- the week
        Item {
            id: days
            readonly property var free: Todo.tasks.filter(task => task.when && root.daysTo(task.when) >= 0).sort((a, b) => a.when - b.when)[0] ?? null
            x: 88; y: 1211
            width: 800
            visible: Look.shows("week")
            Section {
                width: parent.width
                s: root.s
                title: "week " + root.week
                lit: !!days.free
                count: { const d = days.free ? root.daysTo(days.free.when) : 99; return d > 6 ? "nothing planned" : d === 0 ? "today is planned" : "free until " + (d === 1 ? "tomorrow" : Settings.date(days.free.when, "dddd").toLowerCase()) }
            }
            Repeater {
                model: 7
                Rectangle {
                    id: box
                    required property int index
                    readonly property date when: { const d = new Date(root.today); d.setDate(d.getDate() - Settings.column(d) + index); return d }
                    readonly property int off: root.daysTo(when)
                    readonly property var tasks: Todo.tasks.filter(task => task.when && root.day(task.when).getTime() === when.getTime())
                    // The days that the weather service tells about.
                    readonly property string warm: {
                        if (!Look.shows("weather")) return "";
                        const now = Weather.now?.current, day = off > 0 ? Weather.days[off - 1] : null;
                        return off === 0 && now ? Math.round(now.temperature_2m) + "°" : !day ? "" : day.warm + (day.code > 47 ? " " + day.name : "");
                    }
                    z: off === 0 ? 1 : 0
                    x: Math.round(index * 799 / 7); y: 44
                    width: Math.round((index + 1) * 799 / 7) - x + 1; height: 69
                    color: "transparent"
                    border { width: 1; color: off === 0 ? root.s.acc : root.s.line }
                    Mono { x: 12; y: 11; s: root.s; color: box.off < 0 ? root.s.muted : root.s.fg; text: Settings.date(box.when, "ddd").slice(0, 2).toLowerCase() + " " + box.when.getDate() }
                    Mono {
                        x: 12; y: 35
                        width: parent.width - 16
                        s: root.s
                        color: box.off === 0 ? root.s.accText : root.s.muted
                        font.pixelSize: 16
                        text: box.tasks.length > 1 ? box.tasks.length + " things" : box.tasks[0]?.what ?? (box.warm || (box.off === 0 ? "today" : "–"))
                    }
                }
            }
        }

        // ---- the date from top to bottom
        Column {
            x: 938; y: 112
            Repeater {
                model: [...`${Words.kanji(clock.date.getMonth() + 1)}月${Words.kanji(clock.date.getDate())}日 ${"日月火水木金土"[clock.date.getDay()]}曜日`]
                Text { required property string modelData; width: 20; height: 23.6; horizontalAlignment: Text.AlignHCenter; color: root.s.muted; font { family: root.s.kanji; pixelSize: 20 } text: modelData }
            }
        }

        // ---- the plate
        Rectangle {
            id: plate
            x: 1000; y: 112
            width: sheet.width - 72 - x; height: 1212
            color: root.s.card
            border { width: 1; color: root.s.line }
            readonly property string file: decodeURIComponent(picture.source.toString().split("/").pop())
            readonly property bool bare: picture.status !== Image.Ready
            Rectangle {
                x: 1; y: 1
                width: parent.width - 2; height: 34
                color: root.s.strip
                Crumbs { x: 12; anchors.verticalCenter: parent.verticalCenter; s: root.s; parts: ["plate 01", plate.bare ? "the mark" : plate.file.replace(/\.\w+$/, "")]; most: 900 }
                Mono { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } s: root.s; color: root.s.accText; font.pixelSize: 16; text: "wallpaper" }
            }
            Rectangle { x: 1; y: 35; width: parent.width - 2; height: 1; color: root.s.line }
            Item {
                x: 1; y: 36
                width: parent.width - 2; height: 1130
                clip: true
                // The picture is somebody's, see wallpapers/others/README.md.
                Image {
                    id: picture
                    anchors.fill: parent
                    source: Look.picture("index")
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 1720
                    // The page has one accent and no other colour.
                    layer { enabled: status === Image.Ready; effect: MultiEffect { saturation: -1 } }
                }
                Image {
                    visible: plate.bare
                    source: plate.bare ? Plate.mark(1486, 1130, 22, root.s.fg, root.s.acc, [{ x: 640, w: 150 }], { x: 924, y: 792, w: 330, h: 88 }) : ""
                }
                TitleBox { x: 40; y: 40; s: root.s; text: "索引" }
            }
            // The words of the song are the legend of the plate.
            Rectangle {
                visible: Lyrics.here && Look.shows("music")
                x: 1; y: 1166 - height
                width: parent.width - 2; height: 166
                color: root.s.card
                Rectangle { width: parent.width; height: 1; color: root.s.line }
                Verse { x: 28; y: 14; width: parent.width - 56; s: root.s }
            }
            Rectangle { x: 1; y: 1166; width: parent.width - 2; height: 1; color: root.s.line }
            Mono { x: 14; y: 1167; height: 44; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: "fig. 01 · " + (plate.bare ? "halftone" : plate.file) }
            Mono { anchors { right: parent.right; rightMargin: 14 } y: 1167; height: 44; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: plate.bare ? "a picture of yours: aryshell wallpaper" : "the only picture on this page" }
        }
    }
}
