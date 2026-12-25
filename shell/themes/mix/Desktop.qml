import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// The page of a manga, held on pause. Three lines leave her face and carry everything the desktop has to say: the night
// or the day from her eyes, the song from her mouth, the machine from her nose. Behind windows there is only ink.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool shown: Windows.bare.includes(modelData.name)
    readonly property bool ready: page.status !== Image.Loading

    // ---- the picture. page.py makes the pages: page.png as printed, and what each hour on tape made of it.
    readonly property string chosen: Look.picture("mix")
    readonly property bool hers: /\/page\.png$/.test(chosen)
    property bool worn: true               // the folder with the copies is there
    readonly property string wanted: !hers || !worn ? chosen : Look.light ? chosen.replace("page.png", "night/day.png") : copy ? chosen.replace("page.png", `night/${copy}.png`) : chosen
    onChosenChanged: worn = true
    readonly property bool drawn: page.status === Image.Ready
    readonly property bool face: hers && drawn && (worn || !Look.light)
    // Where the lines meet the picture: her face, or the panel that any other picture gets.
    readonly property int eye: 430
    readonly property int mouth: 1052
    readonly property int nose: 928
    readonly property int left: face ? 806 : 720
    readonly property int right: face ? 1988 : 2140
    readonly property string behind: face ? "her" : "the page"

    // ---- the hour, on one scale: 02:14 of the night is 26.23
    readonly property real hour: clock.date.getHours() + clock.date.getMinutes() / 60
    readonly property var sun: Weather.now?.daily ?? null
    function hours(stamp) { const [h, m] = stamp.slice(11).split(":"); return +h + m / 60 }
    readonly property real rise: sun ? hours(sun.sunrise[0]) : 6
    readonly property real dusk: sun ? hours(sun.sunset[0]) : 18
    readonly property bool day: hour >= rise && hour < dusk
    readonly property real from: day ? rise : dusk
    readonly property real to: day ? dusk : 24 + (hour < rise || !sun ? rise : hours(sun.sunrise[1]))
    readonly property real now: day || hour >= dusk ? hour : hour + 24
    readonly property string fromLabel: !sun ? hhmm(from) + (day ? " morning" : " evening") : day ? hhmm(from) + " sun" : now >= 24 ? "dusk" : hhmm(from) + " dusk"
    readonly property string toLabel: hhmm(to) + (!sun ? day ? " evening" : " morning" : day ? " dusk" : " sun")
    function place(h) { return (h - from) / (to - from) * 2560 }
    function hhmm(h) { const m = Math.round(h * 60) % 1440; return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0") }

    // The tape is copied while it is dark, and every copy is worse. Sunrise rewinds it, but not to the page as printed: the dark
    // page has her hair, the wear and a small comb all day.
    readonly property int copy: !Look.shows("night") || Look.light ? 0 : day || now < 20 ? 3 : now < 22 ? 4 : now < 24 ? 5 : now < 26 ? 6 : 8

    // ---- the plan. Tasks with an hour hang on the line where it shows, the others are listed where it comes out again.
    readonly property var hanging: Todo.tasks.filter(task => task.time).map(task => {
        const h = (task.when - new Date(clock.date).setHours(0, 0, 0, 0)) / 3600000 + (now >= 24 ? 24 : 0);
        return { h, task, x: place(h) };
    }).filter(mark => mark.x > 90 && mark.x < left - 40).sort((a, b) => a.x - b.x).slice(-3)
    readonly property var ahead: Todo.rest.filter(task => !hanging.some(mark => mark.task === task) && !(task.when - clock.date > (to - now) * 3600000))
    readonly property string after: {
        const next = Todo.next;
        if (next && !hanging.some(mark => mark.task === next)) {
            const days = Math.round((new Date(next.when).setHours(12, 0, 0, 0) - new Date(clock.date).setHours(12, 0, 0, 0)) / 86400000);
            const when = days ? next.when.toLocaleDateString(Qt.locale("en_US"), days < 7 ? "ddd" : "d MMM").toLowerCase() + " " : "";
            return `then <font color="${c.fg}">${when}${next.time}</font> ${next.what.replace(/&/g, "&amp;").replace(/</g, "&lt;")}`;
        }
        const left = Math.round((to - now) * 60);
        return sun ? `${day ? "dusk" : "sun"} in <font color="${c.fg}">${Math.floor(left / 60)} h ${left % 60}</font>` : "";
    }

    property var load: []                  // of the processor, newest first
    Timer {
        interval: 2000; repeat: true
        running: root.shown && Look.shows("machine")
        onRunningChanged: root.load = []
        onTriggered: if (!isNaN(Stats.cpu)) root.load = [Stats.cpu, ...root.load].slice(0, 30)
    }

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.bg

    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, face: root.face, drawn: root.drawn, copy: root.copy, weather: sky.text, song: song.text, time: Media.time, ahead: root.ahead.map(task => task.what), after: root.after,
                hanging: root.hanging.map(mark => mark.task.what), machine: root.machine, load: root.load.length, peak: Math.max(...Media.peaks) });
        }
    }
    readonly property var machine: [
        `cpu ${isNaN(Stats.cpu) ? "…" : Math.round(Stats.cpu) + "%"}` + (isNaN(Stats.cpuHeat) ? "" : ` · ${Math.round(Stats.cpuHeat)}°`),
        isNaN(Stats.gpu) ? "" : `gpu ${Math.round(Stats.gpu)}%` + (isNaN(Stats.gpuHeat) ? "" : ` · ${Math.round(Stats.gpuHeat)}°`),
        `mem ${Stats.memory.toFixed(1)} / ${Math.floor(Stats.memoryAll)} gb`,
        Net.online ? `net ↓ ${Net.rate} mb/s` : "net off"
    ]
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    component Label: Mono { t: root.t; color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
    component Rule: Rectangle { color: root.c.fg }
    // "cpu 12%": the first word is quiet.
    component Gauge: Mono {
        property string says
        t: root.t
        textFormat: Text.StyledText
        text: says.replace(/^(\w+) /, `<font color="${root.c.muted}">$1</font>&nbsp;`)
        color: root.c.fg
    }

    Item {
        id: sheet
        readonly property real extra: root.width / scale - 2560     // what the screen has beside the page
        visible: root.shown
        width: 2560; height: 1440
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        scale: Math.min(root.width / 2560, root.height / 1440)
        transformOrigin: Item.Bottom

        // ---- the page. Another picture than hers is one koma: a panel in the middle, so the words keep their ground.
        Item {
            x: root.face ? 0 : 720
            width: root.face ? 2560 : 1420
            height: root.face ? 1440 : 1376
            clip: true
            Image {
                id: page
                anchors.fill: parent
                source: root.wanted
                asynchronous: true
                cache: false
                retainWhileLoading: true
                fillMode: Image.PreserveAspectCrop
                onStatusChanged: if (status === Image.Error && root.wanted !== root.chosen) root.worn = false
            }
            Loader { anchors.fill: parent; active: !root.drawn && root.ready; sourceComponent: Title { t: root.t; c: root.c; tape: !Look.light } }
        }
        Repeater {
            model: root.face ? [] : [716, 2140]
            Rule { required property int modelData; x: modelData; width: 4; height: 1376 }
        }
        Comb { visible: !root.face && !Look.light; x: 2144; width: 30; height: 1376; ink: root.c.acc }
        Image {
            visible: root.face && root.copy >= 6
            x: 2204; y: 1194
            source: visible ? root.chosen.replace("page.png", "night/figure.png") : ""
        }

        // ---- her eyes: the night, from dusk at the left edge to the sun at the right one
        Rule { x: -sheet.extra / 2; y: root.eye - 2; width: root.left - x; height: 4; color: root.c.acc }
        Rule { x: root.right + (root.face || Look.light ? 0 : 34); y: root.eye - 2; width: 2560 + sheet.extra / 2 - x; height: 4; color: root.c.acc }
        Repeater {
            model: Array.from({ length: 24 }, (_, i) => Math.floor(root.from) + 1 + i).filter(h => h < root.to && (root.place(h) < root.left - 20 || root.place(h) > root.right + 40))
            Item {
                id: tick
                required property int modelData
                x: root.place(modelData)
                Rule { x: -1; y: root.eye - 16; width: 2; height: 14 }
                Label {
                    visible: (tick.x > 170 && tick.x < 380 || tick.x > 2190 && tick.x < 2390) && !root.hanging.some(mark => Math.abs(mark.x - tick.x) < 40)
                    anchors.horizontalCenter: parent.left
                    y: root.eye + 11
                    text: String(tick.modelData % 24).padStart(2, "0")
                }
            }
        }
        Label { x: 28; y: root.eye + 11; text: root.fromLabel }
        Label { anchors { right: parent.right; rightMargin: 28 } y: root.eye + 11; text: root.toLabel }

        Serif {
            visible: Look.shows("date")
            t: root.t
            x: 96; y: 339
            text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM").toLowerCase()
            color: root.c.fg
            font.pixelSize: 24
        }
        Label {
            id: sky
            visible: Look.shows("date")
            x: 96; y: root.eye - 39
            text: [root.sun ? `${Weather.name(Weather.now.current.weather_code)}, ${Math.round(Weather.now.current.temperature_2m)}°` : "",
                   !root.face ? "" : `copy <font color="${root.c.fg}">${root.copy}</font>` + (!root.copy ? ", the page as printed" : root.day ? "" : " of the night")].filter(part => part).join(" · ")
            textFormat: Text.StyledText
        }
        Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 378; y: 300; width: 312; height: 104 }
        // What was done last hangs there while no task needs the line. The list knows no hour for it.
        Repeater {
            model: Look.shows("plan") && !root.hanging.length ? Todo.done.slice(0, 2) : []
            Item {
                id: past
                required property string modelData
                required property int index
                readonly property int drop: 76 + 40 * index
                x: index ? 232 : 638; y: root.eye
                Rule { y: 2; width: 1; height: past.drop; color: root.c.muted }
                Rule { x: -4; y: -4; width: 8; height: 8 }
                Row {
                    x: past.index ? 10 : -10 - width
                    y: past.drop - 24
                    spacing: 10
                    Label { anchors.baseline: thing.baseline; text: "done" }
                    Serif { id: thing; t: root.t; width: Math.min(implicitWidth, past.index ? 360 : 440); text: past.modelData; color: root.c.muted }
                }
            }
        }
        Repeater {
            model: Look.shows("plan") ? root.hanging : []
            Item {
                id: mark
                required property var modelData
                required property int index
                readonly property int drop: 76 + 40 * (root.hanging.length - 1 - index)     // a later one hangs higher, so no thread crosses words
                readonly property bool over: modelData.h < root.now
                x: modelData.x; y: root.eye
                Rule { y: 2; width: 1; height: mark.drop; color: root.c.muted }
                Rule { x: -4; y: -4; width: 8; height: 8 }
                Row {
                    x: mark.x > 420 ? -10 - width : 10
                    y: mark.drop - 24
                    spacing: 10
                    Label { anchors.baseline: what.baseline; text: mark.modelData.task.time }
                    Serif { id: what; t: root.t; width: Math.min(implicitWidth, mark.x > 420 ? mark.x - 180 : 600 - mark.x); text: mark.modelData.task.what; color: mark.over ? root.c.muted : root.c.fg }
                }
            }
        }

        Item {
            readonly property real spot: root.place(root.now)
            readonly property bool hidden: spot > root.left && spot < root.right
            Rule { visible: !parent.hidden; x: parent.spot - 3; y: root.eye - 30; width: 6; height: 60; color: root.c.acc }
            // On ground of its own: the threads of the plan pass under it.
            Rectangle { x: 680 - until.width; y: root.eye + 8; width: until.width + 12; height: 26; color: root.c.bg }
            Label {
                id: until
                x: 690 - width; y: root.eye + 11
                textFormat: Text.StyledText
                text: parent.hidden ? `now is behind ${root.behind} until <font color="${root.c.fg}">${root.hhmm(root.from + root.right / 2560 * (root.to - root.from))}</font>` : "now"
            }
        }

        // ---- what is left before the line ends
        Label {
            visible: Look.shows("plan")
            anchors { right: parent.right; rightMargin: 28 }
            y: root.eye - 39
            text: `// ${!root.sun ? root.day ? "today" : "tonight" : root.day ? "before dusk" : "before the sun"} · ` + (root.ahead.length ? `<font color="${root.c.fg}">${root.ahead.length}</font> left` : "nothing left")
            textFormat: Text.StyledText
        }
        Column {
            visible: Look.shows("plan")
            x: 2176; y: 516
            width: 356
            Repeater {
                model: root.ahead.slice(0, 7)
                Item {
                    required property var modelData
                    width: 356; height: 38
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; color: "transparent"; border { width: 1.5; color: root.c.fg } }
                    Label { id: when; x: 30; anchors.baseline: task.baseline; text: parent.modelData.time && parent.modelData.when.toDateString() === clock.date.toDateString() ? parent.modelData.time : "" }
                    Serif { id: task; t: root.t; x: when.text ? when.x + when.width + 10 : 30; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.what; color: root.c.fg; font.pixelSize: 22 }
                }
            }
            Label { topPadding: root.ahead.length ? 14 : 2; width: 356; textFormat: Text.StyledText; text: root.after }
        }

        // ---- her mouth: the song. The line is the track, and near her jaw the sound of the last two seconds
        Item {
            id: music
            readonly property real length: Media.player?.lengthSupported ? Media.player.length : 0
            readonly property real played: length > 0 && Media.player.positionSupported ? 594 * Math.min(1, Media.player.position / length) : 0
            visible: Look.shows("music")
            y: root.mouth
            function safe(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;") }
            Rule { x: -sheet.extra / 2; y: -1; width: (root.face ? 1100 : 720) - x; height: 2 }
            Rule { x: 96; y: -4; width: music.played; height: 8 }
            Rule { visible: music.length > 0; x: 94 + music.played; y: -14; width: 4; height: 28 }
            Repeater {
                model: root.face && Media.playing ? 47 : 0
                Rule {
                    required property int index
                    // Between two of the 24 values stands their middle.
                    readonly property real loud: (Media.peaks[index >> 1] + Media.peaks[index + 1 >> 1]) / 2
                    x: 712 + 8 * index
                    width: 3
                    height: 4 + 88 * loud * Math.sin((index + 1) / 48 * Math.PI)
                    y: -height / 2
                }
            }
            Serif {
                id: song
                t: root.t
                x: 96; y: -62
                width: 594
                textFormat: Text.StyledText
                text: !Media.player ? "nothing is playing" : music.safe(Media.title.toLowerCase()) + (Media.player.trackArtist ? ` <font color="${root.c.muted}">· ${music.safe(Media.player.trackArtist.toLowerCase())}</font>` : "")
                color: Media.player ? root.c.fg : root.c.muted
                font.pixelSize: 30
            }
            // What is sung, over the line that leaves her mouth. While only the music plays, the word of the tape for it.
            Item {
                visible: Lyrics.here
                x: 96; y: -88
                width: root.face ? 630 : 594
                Serif { id: after; anchors.bottom: parent.bottom; t: root.t; width: parent.width; height: 32; text: Lyrics.next; color: root.c.muted; font.pixelSize: 24 }
                Kana { visible: !Lyrics.line; anchors { bottom: after.top; bottomMargin: 8 } text: "間奏"; color: root.c.muted; font.pixelSize: 30 }
                Serif {
                    anchors { bottom: after.top; bottomMargin: 8 }
                    t: root.t
                    width: parent.width
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    text: Lyrics.line
                    color: root.c.fg
                    font.pixelSize: 46
                    onTextChanged: if (root.shown && Look.motion !== "none") come.restart()
                    NumberAnimation on opacity { id: come; running: false; from: 0; to: 1; duration: 240 }
                }
            }
            Label { x: 96; y: 18; textFormat: Text.StyledText; text: !Media.player ? "" : [Media.time.split(" / ").map((time, i) => i ? time.replace(/^0/, "") : `<font color="${root.c.fg}">${time.replace(/^0/, "")}</font>`).join(" / "), Media.playing ? "" : "paused", music.safe(Media.player.identity.toLowerCase())].filter(part => part).join(" · ") }
            Label { visible: !!Audio.speaker; x: 690 - width; y: 18; textFormat: Text.StyledText; text: Audio.muted ? "sound off" : `vol <font color="${root.c.fg}">${Audio.volume}</font> · ${music.safe(Audio.name(Audio.speaker).toLowerCase().slice(0, 22))}` }
            MouseArea { x: 96; y: -70; width: 594; height: 110; enabled: Media.player?.canTogglePlaying ?? false; onClicked: Media.player.togglePlaying() }
        }

        // ---- her nose: the machine. The line is the load of the last minute, newest at her face
        Item {
            visible: Look.shows("machine")
            y: root.nose
            Rule { x: 2150; y: -1; width: 2560 + sheet.extra / 2 - x; height: 2 }
            Shape {
                visible: root.face && root.load.length > 1
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: root.c.fg; strokeWidth: 2; fillColor: "transparent"
                    PathPolyline { path: [...root.load.map((load, i) => Qt.point(1830 + 11 * i, -6 - 0.9 * load)), Qt.point(1830 + 11 * root.load.length, 0), Qt.point(2150, 0)] }
                }
            }
            Rule { visible: root.face && root.load.length < 2; x: 1830; y: -1; width: 320; height: 2 }
            Gauge { x: 2176; y: -36; says: root.machine[0] }
            Gauge { x: 2532 - width; y: -36; says: root.machine[1] }
            Gauge { x: 2176; y: 16; says: root.machine[2] }
            Gauge { x: 2532 - width; y: 16; says: root.machine[3] }
        }
    }
}
