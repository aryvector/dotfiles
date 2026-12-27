import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "words.js" as Words

// The room. She holds her shark in front of the time; the list lies on the shark, the weather on a cloud, the song is a shark
// that swims along its thread, and four garden eels say how the machine is. With windows only she stays, and this window
// draws the collar above each tiled one and what looks out from behind a floating one: it is below every window, so nothing
// of it covers any. hypr.lua says where they are.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property string wish: Look.picture("plush")
    property string lost: ""                // a picture that is not there: the pictures of other people need not be installed
    readonly property string picture: wish === lost ? "" : wish
    function lose() { const gone = wish; Qt.callLater(() => lost = gone) }
    // She is cut out, and there is a second one of her for the night. Without a picture the toys sit there alone.
    readonly property bool cut: !picture || picture.endsWith("/hug.png")
    readonly property bool ready: figure.status !== Image.Loading
    readonly property bool upright: height > width
    readonly property real unit: height <= 0 ? 1 : upright ? width / 1440 : Math.min(width / 2560, height / 1440)

    property var frames: ({})               // address: { x, y, w, h } of the tiled ones
    property var floats: ({})               // and of the floating ones

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.bg

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            const [, kind, screen, ...rest] = event.data.split(" ");
            if (screen !== root.modelData.name || kind !== "frames" && kind !== "floats") return;
            const all = {};
            // Hyprland cuts an event after 1024 letters: the last one may be incomplete.
            for (const part of rest.join(" ").split(";")) {
                const [address, x, y, w, h] = part.split(",");
                if (h) all[address] = { x: x - root.modelData.x, y: y - root.modelData.y, w: +w, h: +h };
            }
            root[kind] = all;
        }
    }

    // For tools/check-desktop.py.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: Weather.text, cpu: Stats.cpu, title: Media.title, time: Media.time, playing: Media.playing, todo: Todo.rest.length, plan: Todo.next?.what ?? "", peak: Math.max(...Media.peaks), peaks: Media.peaks, frames: root.frames, floats: root.floats });
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    Wall { anchors.fill: parent; visible: root.cut; c: root.c; light: root.light || !root.cut; unit: root.unit }
    // Any other picture covers the wall.
    Image {
        visible: !root.cut
        anchors.fill: parent
        source: root.cut ? "" : root.picture
        sourceSize: Qt.size(root.width, root.height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        onStatusChanged: if (status === Image.Error) root.lose()
    }

    Item {
        id: page
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property bool upright: root.upright

        // On a picture of somebody else it keeps to the corner: nobody knows where a face is.
        Part { id: time; name: "Clock"; fit: true; visible: root.shown && Look.shows("clock"); x: (page.upright ? 60 : page.width - 35 - width) + Math.max(0, width - (object?.implicitWidth ?? 0) * (object?.scale ?? 1)) / 2; y: page.upright ? 120 : 134 + (page.height - 1440) / 3; width: page.upright ? 1320 : root.cut ? 1390 : 860; height: 432; MouseArea { anchors.fill: parent; z: 9; onClicked: Busy.toggle("dashboard") } }

        // ---- four garden eels: the more there is to do, the further they come out
        Item {
            id: eels
            Repeater {
                model: root.shown && Look.shows("machine") ? 4 : 0
                Item {
                    id: eel
                    required property int index
                    readonly property var facts: [["cpu", Stats.cpu], ["gpu", Stats.gpu], ["memory", 100 * Stats.memory / Stats.memoryAll], ["disk", 100 * Stats.disk / Stats.diskAll]][index]
                    readonly property real value: Math.max(0, Math.min(100, facts[1] || 0))
                    visible: !isNaN(facts[1])
                    x: (page.upright ? 850 : page.width - 566) + 138 * index
                    y: (page.upright ? page.height - 860 : page.height) - high
                    readonly property real goal: 132 + 1.15 * value
                    property real high: goal
                    // It glides only when the reading leaps. Each glide is thirty frames of the whole screen, and a new reading comes every two seconds.
                    onGoalChanged: { glide.stop(); if (root.shown && Look.motion === "full" && Math.abs(goal - high) > 12) glide.start(); else high = goal }
                    NumberAnimation { id: glide; target: eel; property: "high"; to: eel.goal; duration: 500; easing.type: Easing.OutCubic }
                    width: 130; height: high
                    Sewn { t: root.t; light: root.light; name: "eel-" + eel.facts[0]; width: 119; height: 378 }
                    MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
                    // The names lie over all of them: the longest reaches the next one.
                    Item {
                        parent: eels
                        visible: eel.visible
                        x: eel.x; y: eel.y
                        Rectangle { visible: !root.cut; x: 76; y: eel.high - 72; width: Math.max(62, whose.implicitWidth + 14); height: 62; radius: 20; color: root.c.card; opacity: 0.9 }
                        Big { t: root.t; x: 82; y: eel.high - 70; text: Math.round(eel.value); color: root.c.fg; font.pixelSize: 30 }
                        Txt { id: whose; t: root.t; x: 82; y: eel.high - 35; text: eel.facts[0]; color: root.c.fg; font.pixelSize: 18 }
                    }
                }
            }
        }

        // ---- she and the shark
        Item {
            id: stage
            visible: root.cut
            y: page.height - 1440 * scale
            width: 2560; height: 1440
            scale: page.upright ? 0.75 : 1
            transformOrigin: Item.TopLeft
            Image {
                id: figure
                y: 6; width: 1981; height: root.picture ? 1600 : 1434
                source: !root.cut ? "" : !root.picture ? root.t.dir + (root.light ? "art/toys.png" : "art/toys-night.png") : root.light ? root.picture : root.picture.replace(/hug\.png$/, "night/hug.png")
                sourceSize.width: Math.min(2064, 1981 * root.unit * stage.scale)
                asynchronous: true
                retainWhileLoading: true
                mipmap: true
                onStatusChanged: if (status === Image.Error && root.picture) root.lose()
            }
            // The words of the song: the shark hums them.
            Txt {
                visible: root.shown && Look.shows("music") && Lyrics.here
                t: root.t
                x: 1660; y: 800; width: 236; height: 200
                rotation: -12
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                wrapMode: Text.Wrap; maximumLineCount: 4
                text: Lyrics.line || "♪"
                color: root.light ? root.c.fg : root.c.onFur
                font { pixelSize: 27; weight: Font.DemiBold }
            }
        }

        // ---- the list, on the shark's side
        component List: Column {
            id: list
            property color ink: root.c.listText
            readonly property var open: [Todo.next, ...Todo.rest].filter(task => task)
            readonly property var done: Todo.done.slice(0, Math.max(open.length ? 0 : 1, Math.min(1, 4 - open.length))).map(what => ({ what, done: true }))
            readonly property var lines: [...done, ...open].slice(0, open.length + done.length > 4 ? 3 : 4)
            Repeater {
                model: list.lines
                Item {
                    id: task
                    required property var modelData
                    readonly property string due: Words.due(modelData, clock.date, Settings.date, Settings.time)
                    width: list.width; height: 58
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34; height: 34; radius: 12
                        color: task.modelData.done ? root.c.acc : root.light ? "#b0ffffff" : "#40ffffff"
                        border { width: 4; color: root.c.line }
                        Sign { visible: !!task.modelData.done; anchors.centerIn: parent; size: 24; weight: 4; name: "check"; color: root.c.line }
                        MouseArea { anchors { fill: parent; margins: -11 } onClicked: { const one = task.modelData.done ? Todo.all.find(one => one.done && one.what === task.modelData.what) : task.modelData; if (one) task.modelData.done ? Todo.untick(one) : Todo.tick(one) } }
                    }
                    Txt { t: root.t; x: 50; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (day.text ? day.width + 18 : 0); text: task.modelData.what; color: list.ink; font { pixelSize: 30; strikeout: !!task.modelData.done } MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") } }
                    Big { id: day; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: task.due; color: list.ink; font.pixelSize: 27 }
                }
            }
            Txt { t: root.t; visible: !list.open.length; width: list.width; height: 58; verticalAlignment: Text.AlignVCenter; text: "nothing to do but this"; color: list.ink; font.pixelSize: 30; MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") } }
            Txt { t: root.t; visible: list.open.length + list.done.length > 4; x: 50; height: 44; verticalAlignment: Text.AlignVCenter; text: `and ${list.open.length + list.done.length - 3} more`; color: list.ink; font.pixelSize: 26; MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") } }
        }
        Item {
            visible: root.shown && Look.shows("todo") && root.cut
            y: stage.y
            scale: stage.scale
            transformOrigin: Item.TopLeft
            List { x: 1050; y: 996; width: 560; rotation: -7; transformOrigin: Item.Center }
        }
        Cushion {
            visible: root.shown && Look.shows("todo") && !root.cut
            x: 60; y: page.height - height - 60; width: 660; height: notes.height + 76
            c: root.c
            List { id: notes; x: 50; y: 38; width: 560; ink: root.c.fg }
        }

        // ---- the day, the sky and the song
        Cushion { visible: root.shown && !root.cut; x: side.x - 44; y: side.y - 30; width: 612; height: 646; c: root.c }
        Item {
            id: side
            visible: root.shown
            x: page.upright ? 70 : page.width - (root.cut ? 554 : 598); y: page.upright ? 600 : 596 + (page.height - 1440) / 2
            width: 524
            Row {
                visible: Look.shows("date")
                x: 4; spacing: 16
                Big { id: weekday; t: root.t; text: Settings.date(clock.date, "dddd").toLowerCase(); color: root.c.fg; font.pixelSize: 52 }
                Txt { t: root.t; anchors { baseline: weekday.baseline } text: Settings.date(clock.date, "d MMMM").toLowerCase(); color: root.c.fg; font.pixelSize: 28 }
            }
            Item {
                id: sky
                visible: Look.shows("weather")
                readonly property var now: Weather.now
                readonly property bool night: now ? !now.current.is_day : false
                x: -14; y: 64; width: 550; height: 267
                Sewn { t: root.t; light: root.light; name: "cloud"; anchors.fill: parent }
                Big { t: root.t; visible: !!sky.now; x: 66; y: 78; text: sky.now ? Math.round(sky.now.current.temperature_2m) + "°" : ""; color: root.c.fg; font.pixelSize: 100; transformOrigin: Item.Left; scale: implicitWidth > 160 ? 144 / implicitWidth : 1 }      // -13° ends before the first hour
                Txt { t: root.t; visible: !!sky.now; x: 70; y: 194; width: 190; text: sky.now ? Weather.name(sky.now.current.weather_code) : ""; color: root.c.fg; font.pixelSize: 22 }
                Row {
                    x: 206; y: 84
                    Repeater {
                        model: Weather.hours.slice(0, 4)
                        Column {
                            required property var modelData
                            width: 64; spacing: 5
                            Txt { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.at; color: root.c.fg; font { pixelSize: 23; weight: Font.DemiBold } }
                            Sign { anchors.horizontalCenter: parent.horizontalCenter; size: 36; name: Words.sky(modelData.code, Words.dark(modelData.at)); color: root.c.fg }
                            Txt { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.warm; color: root.c.fg; font.pixelSize: 23 }
                        }
                    }
                }
                Column {
                    visible: !sky.now
                    x: 90; y: 98
                    Big { t: root.t; text: Weather.place ? "no weather yet" : "set a town"; color: root.c.fg; font.pixelSize: 44 }
                    Txt { t: root.t; text: Weather.place ? "it comes with the network" : "and the cloud tells the weather"; color: root.c.fg }
                }
                MouseArea { anchors { fill: parent; margins: 30 } onClicked: if (Weather.place) Busy.toggle("dashboard"); else Settings.show("weather") }
            }
            // The week. What is over is crossed out, today has the heart.
            Row {
                visible: Look.shows("week")
                x: -8; y: 350
                Repeater {
                    model: 7
                    Item {
                        id: day
                        required property int index
                        readonly property date date: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate() - Settings.column(clock.date) + index)
                        readonly property bool today: index === Settings.column(clock.date)
                        width: 76; height: 72
                        Shape {
                            visible: day.today
                            x: 1; y: 1
                            width: 72; height: 72
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath { strokeColor: root.c.line; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; fillColor: root.light ? "#fdfbff" : root.c.acc; PathSvg { path: "M36 64C8 45 4 28 10 18S31 7 36 20C41 7 55 8 62 18S64 45 36 64z" } }
                        }
                        Big { t: root.t; anchors.centerIn: parent; text: day.date.getDate(); color: day.today && !root.light ? root.c.onAcc : root.c.fg; font { pixelSize: day.today ? 34 : 28; strikeout: day.index < Settings.column(clock.date) } }
                    }
                }
                TapHandler { onTapped: Busy.toggle("dashboard") }
            }
            Item {
                visible: Look.shows("music")
                y: 448; width: 524; height: 150
                Big { t: root.t; x: 4; y: -8; width: parent.width - 150; text: Media.title.toLowerCase() || "nobody sings"; color: root.c.fg; font.pixelSize: 38 }
                Row {
                    visible: !!Media.player
                    anchors.right: parent.right
                    y: -6
                    spacing: 6
                    component Knob: MouseArea { property alias name: sign.name; width: 40; height: 44; opacity: enabled ? 1 : 0.45; Sign { id: sign; anchors.centerIn: parent; size: 32; weight: 3.2; color: root.c.fg } }
                    Knob { name: "prev"; enabled: Media.canPrevious; onClicked: Media.previous() }
                    Knob { name: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                    Knob { name: "next"; enabled: Media.canNext; onClicked: Media.next() }
                }
                Shark { t: root.t; c: root.c; light: root.light; y: 68; width: 526; height: 66; value: Words.part(Media.time); asleep: !Media.playing }
            }
        }
    }

    // ---- with windows, in the same pixels as Hyprland's gaps
    Repeater {
        model: ScriptModel { values: Object.keys(root.frames) }
        Frame {
            required property string modelData
            readonly property var at: root.frames[modelData] ?? { x: 0, y: 0, w: 0, h: 0 }
            t: root.t; c: root.c
            w: Hyprland.toplevels.values.find(w => w.address === modelData) ?? null
            visible: !!w
            x: at.x - 6; y: at.y - 44
            width: at.w + 12; height: at.h + 50
            on: !!w && w === Windows.front
        }
    }
    // The tail and the fins of the sharks that float. In front of the picture, behind every window.
    Repeater {
        model: ScriptModel { values: Object.keys(root.floats) }
        Item {
            id: shark
            required property string modelData
            readonly property var at: root.floats[modelData] ?? { x: 0, y: 0, w: 0, h: 0 }
            x: at.x - 22; y: at.y - 84
            width: at.w + 44; height: at.h + 106
            Sewn { t: root.t; light: root.light; name: "win-tail"; x: parent.width - 14; y: 0.42 * parent.height - 40; width: 100; height: 146 }
            Sewn { t: root.t; light: root.light; name: "win-back"; x: 0.52 * parent.width; y: -56; width: 150; height: 71 }
            Sewn { t: root.t; light: root.light; name: "win-side"; x: -50; y: parent.height - 150; width: 76; height: 103 }
        }
    }
}
