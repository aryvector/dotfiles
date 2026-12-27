import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "words.js" as Words

// The breakfast table, seen from above. The time is written in jam on the toast, the week in icing along its crust, and what the
// computer knows lies around it on cards. With windows there it is the table under them: a frame with checked cloth is drawn
// around each tiled one, in the gap Hyprland leaves for it. hypr.lua says where the windows are.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool shown: Windows.bare.includes(modelData?.name) && !(Busy.sheet === "dashboard" && Busy.sheetScreen === modelData?.name)
    readonly property string picture: Look.picture("jam")
    readonly property bool hers: picture.endsWith("/table.jpg")          // the picture the places are made for
    readonly property bool lost: !picture || view.status === Image.Error || other.status === Image.Error     // without it: a table drawn for this theme
    readonly property real aspect: height > 0 ? width / height : 1.78
    // The time lies on the toast of the picture where the screen has about its shape. Everywhere else it brings its own toast.
    readonly property bool laid: (hers || lost) && aspect > 1.49 && aspect < 1.9
    readonly property bool upright: aspect < 1.2
    readonly property bool ready: view.status === Image.Ready || mine.status === Image.Ready || other.status === Image.Ready
    readonly property real unit: Math.min(height / 1440, width / 2000)
    property var frames: ({})               // address: { n, x, y, w, h }

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: light ? "#e09661" : "#4a2113"

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell frames " + root.modelData.name + " ")) return;
            const all = {};
            // Hyprland cuts an event after 1024 letters: the last one may be incomplete.
            for (const part of event.data.slice(17 + root.modelData.name.length).split(";")) {
                const [n, address, x, y, w, h] = part.split(",");
                if (h) all[address] = { n, x: x - root.modelData.x, y: y - root.modelData.y, w: +w, h: +h };
            }
            root.frames = all;
        }
    }
    // For the check scripts.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: Weather.text, cpu: Stats.cpu, title: Media.title, time: Media.time, playing: Media.playing, todo: Todo.rest.length, plan: Todo.next?.what ?? "", peak: Math.max(...Media.peaks), peaks: Media.peaks, frames: root.frames });
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    // ---- the table. Everything in here is in pixels of a screen of 2560 by 1440.
    Item {
        id: stage
        visible: root.hers || root.lost
        width: 2560; height: 1707
        scale: root.laid ? root.width / 2560 : Math.max(root.width / 2560, root.height / 1693)
        transformOrigin: Item.TopLeft
        x: root.laid ? 0 : (root.width - 2560 * scale) / 2
        // A picture that lies beside table.jpg in the folder of the owner.
        function beside(day, night) { return root.picture.replace(/table\.jpg$/, root.light ? day : night) }
        Image {
            id: view
            visible: root.hers && status === Image.Ready
            y: root.laid ? 14 : 0; width: 2560; height: 1707
            source: root.hers ? stage.beside("table.jpg", "night/table.jpg") : ""
            asynchronous: true
            retainWhileLoading: true
        }
        Image {
            id: mine
            visible: root.lost
            y: view.y; width: 2560; height: 1707
            source: root.lost ? root.t.dir + "art/table-" + (root.light ? "day" : "night") + ".jpg" : ""
            asynchronous: true
            retainWhileLoading: true
        }
        // The big one at the top right goes when a note comes: it would lie on her face.
        Image {
            visible: view.visible && root.laid && opacity > 0
            opacity: Notifs.now.length && root.shown && Hyprland.focusedMonitor?.name === root.modelData?.name ? 1 : 0
            Behavior on opacity { enabled: Look.motion !== "none"; NumberAnimation { duration: 160 } }
            x: 1920; y: 14; width: 640; height: 640
            source: view.visible && Notifs.all.length ? stage.beside("bits/cloth.png", "bits/cloth-night.png") : ""
            asynchronous: true
        }
        Item {
            anchors.fill: parent
            visible: root.shown && root.laid
            // The box is as long as "10:24": a wider time is written a little smaller and stays off the bar.
            Part {
                id: jam
                name: "Clock"; fit: true
                visible: Look.shows("clock")
                Binding { target: jam.object; property: "iced"; value: root.lost; when: jam.theme === "jam" }
                x: 672; y: 532; width: 1160; height: 404
                transformOrigin: Item.BottomLeft
                rotation: -30
            }
            Image {
                visible: view.visible
                x: 254 * 2560 / 3000; y: 154 * 2560 / 3000 + 14; width: 421; height: 751
                source: view.visible ? stage.beside("bits/girl.png", "bits/girl-night.png") : ""
                asynchronous: true
            }
            Week { onPlate: root.lost; visible: Look.shows("week"); x: 505; y: 985; width: 1200; height: 120; rotation: -33.5; transformOrigin: Item.Left }
        }
    }
    // Another picture fills the screen as it is.
    Image {
        id: other
        anchors.fill: parent
        source: root.hers ? "" : root.picture
        sourceSize.width: root.width
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
    }

    // The days of this week, the past ones struck out.
    component Week: Row {
        id: week
        property int size: 34
        property bool onPlate: false      // the plate of the drawn table is as light as cream, the crust is dark
        readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate() - Settings.column(clock.date))
        Repeater {
            model: 7
            Item {
                id: day
                required property int index
                readonly property date date: new Date(week.first.getFullYear(), week.first.getMonth(), week.first.getDate() + index)
                readonly property int from: Words.daysTo(date, clock.date)
                width: week.width / 7; height: week.height
                Big { id: number; t: root.t; anchors.centerIn: parent; text: day.date.getDate(); color: week.onPlate ? day.from ? "#3a1a14" : "#7d120e" : day.from ? "#fff6e6" : "#ffd9a0"; style: week.onPlate ? Text.Normal : Text.Outline; styleColor: "#4a1d10"; font.pixelSize: day.from ? week.size : week.size * 1.55 }
                Rectangle { visible: day.from < 0; anchors.centerIn: parent; width: number.implicitWidth + 12; height: 4; radius: 2; color: week.onPlate ? "#a81f1a" : "#ffb08a"; antialiasing: true }
            }
        }
    }

    // ---- the cards
    component Jam: JamBar { t: root.t; c: root.c }
    Item {
        id: cards
        visible: root.shown
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        // The time on its own slice, where the picture has no toast for it.
        Toast {
            visible: !root.laid && (Look.shows("clock") || Look.shows("week"))
            t: root.t; c: root.c; light: root.light
            x: root.upright ? (cards.width - width) / 2 : root.hers || root.lost ? cards.width * .34 : 60; y: root.upright ? 170 : 130       // on her table beside her, not over her
            width: 900; height: 520
            Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 111; y: 78; width: 678; height: 250 }
            Column {
                visible: Look.shows("week")
                x: 90; y: 336; width: 720
                Big { t: root.t; width: parent.width; height: 54; horizontalAlignment: Text.AlignHCenter; text: Settings.date(clock.date, "dddd d MMMM").toLowerCase(); color: root.c.onToast; font.pixelSize: 34 }
                Rectangle { width: parent.width; height: 80; radius: 30; color: "#7c3f1e"; border { width: 4; color: root.c.line } Week { anchors { fill: parent; leftMargin: 20; rightMargin: 20 } size: 30 } }
            }
        }

        Paper {
            id: sky
            visible: Look.shows("weather")
            readonly property var now: Weather.now?.current ?? null
            readonly property var turns: now ? Weather.hours.find(hour => Words.sky(hour.code) !== Words.sky(now.weather_code)) ?? null : null
            c: root.c; seed: 11
            x: root.upright ? cards.width - 400 : root.laid ? cards.width - 812 + Math.max(0, (2560 - cards.width) / 3) : cards.width - 322; y: root.upright ? cards.height - 790 : 128
            width: 262; height: 420
            rotation: 3
            Art { t: root.t; night: !root.light; name: "daisy"; x: -30; y: -28; width: 66; rotation: 40 }
            Column {
                width: parent.width
                topPadding: 24
                Big { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : "–°"; color: root.c.fg; height: 108; font.pixelSize: 84 }
                Word {
                    t: root.t; width: parent.width - 36; x: 18; horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 25; lineHeightMode: Text.FixedHeight; bottomPadding: 10
                    text: !sky.now ? Weather.place ? "no word from\nthe sky yet" : "no town set.\nclick for one" : Weather.name(sky.now.weather_code) + (sky.turns ? `,\n${sky.turns.name} at ${sky.turns.at}` : "\nall day")
                    color: root.c.fg
                }
                Repeater {
                    model: Weather.hours.slice(0, 4)
                    Item {
                        id: hour
                        required property var modelData
                        required property int index
                        width: 262; height: 44
                        Big { t: root.t; x: 30; width: 62; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: hour.modelData.at; color: root.c.fg; font.pixelSize: 23 }
                        Sign { x: 112; anchors.verticalCenter: parent.verticalCenter; name: Words.sky(hour.modelData.code, Words.dark(Weather.now?.daily, clock.date, hour.index)); size: 32; color: root.c.fg }
                        Word { t: root.t; x: 162; anchors.verticalCenter: parent.verticalCenter; text: hour.modelData.warm; color: root.c.fg; font.pixelSize: 22 }
                    }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
        }

        Paper {
            id: list
            visible: Look.shows("todo")
            readonly property var open: [Todo.next, ...Todo.rest].filter(task => task)
            readonly property var done: Todo.all.filter(task => task.done).slice(0, Math.max(0, Math.min(2, 4 - open.length)))
            readonly property var lines: [...done, ...open].slice(0, 4)
            c: root.c; seed: 21
            x: root.upright ? 340 : Math.max(630, cards.width - (root.aspect > 1.9 ? 1024 : 1188)); y: cards.height - (root.upright ? 560 : 234)
            width: 520; height: 218
            MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
            Column {
                x: 34; y: 26
                Repeater {
                    model: list.lines
                    Item {
                        id: task
                        required property var modelData
                        width: 452; height: 41
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 25; height: 25; radius: 13
                            color: task.modelData.done ? root.c.acc : box.containsMouse ? root.c.raised : "transparent"
                            border { width: 3; color: task.modelData.done ? root.c.line : root.c.fg }
                            Sign { visible: !!task.modelData.done; anchors.centerIn: parent; name: "tick"; size: 19; thick: 3.6; color: root.c.onAcc }
                            MouseArea { id: box; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: task.modelData.done ? Todo.untick(task.modelData) : Todo.tick(task.modelData) }
                        }
                        Word { t: root.t; x: 39; anchors.verticalCenter: parent.verticalCenter; width: 452 - x - (when.text ? when.implicitWidth + 14 : 0); text: task.modelData.what; color: task.modelData.done ? root.c.muted : root.c.fg; font { pixelSize: 23; strikeout: !!task.modelData.done } }
                        Big { id: when; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: task.modelData.done ? "" : Words.mark(task.modelData, clock.date, Settings); color: text === "late" ? root.c.accText : root.c.fg; font.pixelSize: 21 }
                    }
                }
            }
            Big { t: root.t; visible: !list.lines.length; x: 34; y: 56; text: "nothing left to do"; color: root.c.fg; font.pixelSize: 32 }
            Word { t: root.t; visible: !list.lines.length; x: 34; y: 110; text: "click here to write something down"; color: root.c.muted }
            Art { t: root.t; night: !root.light; name: "daisy"; x: -42; y: -34; width: 76 }
        }

        Paper {
            id: machine
            visible: Look.shows("machine")
            c: root.c; seed: 31
            x: root.upright ? 60 : 30; y: cards.height - 244
            width: 560; height: 226
            rotation: -2
            readonly property var facts: [["cpu", Stats.cpu], ["gpu", Stats.gpu], ["memory", 100 * Stats.memory / Stats.memoryAll], ["disk", 100 * Stats.disk / Stats.diskAll]].filter(row => !isNaN(row[1]))
            Column {
                x: 34; anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: machine.facts.length      // a number: a line stays while its words change
                    Item {
                        id: fact
                        required property int index
                        readonly property var row: machine.facts[index] ?? ["", 0]
                        width: 492; height: 44
                        Word { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: fact.row[0]; color: root.c.fg; font.pixelSize: 22 }
                        Jam { x: 120; anchors.verticalCenter: parent.verticalCenter; width: 280; height: 28; value: fact.row[1] / 100 }
                        Big { t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(fact.row[1]) + " %"; color: root.c.fg; font.pixelSize: 24 }
                    }
                }
            }
            Art { t: root.t; night: !root.light; name: "hop"; x: own ? 30 : -28; y: own ? -196 : -162; width: own ? 104 : 230; rotation: 2 }
            MouseArea { anchors.fill: parent; onClicked: Busy.toggle("config") }
        }

        Paper {
            id: song
            visible: Look.shows("music")
            c: root.c; seed: 41
            x: cards.width - 484 - (root.upright ? 40 : 0); y: cards.height - 254
            width: 456; height: 236
            rotation: 2
            readonly property var times: Media.time.split(" / ")
            readonly property real part: { const s = text => (text ?? "").split(":").reduce((all, n) => 60 * all + +n, 0); return times.length > 1 && s(times[1]) ? s(times[0]) / s(times[1]) : 0 }
            component Knob: Item {
                id: knob
                property string sign
                property bool can: true
                signal clicked
                width: 52; height: 44
                opacity: can ? 1 : .35
                Rectangle { visible: press.containsMouse && knob.can; anchors { fill: parent; margins: -2 } radius: 16; color: root.c.raised }
                Sign { anchors.centerIn: parent; name: knob.sign; size: 34; thick: 3; color: root.c.fg }
                MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; enabled: knob.can; onClicked: knob.clicked() }
            }
            Big { t: root.t; x: 34; y: 26; width: 388; height: 46; text: Media.title.toLowerCase() || "it is quiet"; color: root.c.fg; font.pixelSize: 35; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 25; verticalAlignment: Text.AlignVCenter }
            Word { t: root.t; x: 34; y: 74; width: 380; text: !Media.player ? "play a song, its buttons come here" : (Media.artist || Media.player.identity || "").toLowerCase(); color: root.c.fg }
            Jam { visible: !!Media.player; x: 34; y: 116; width: 388; value: song.part }
            Row {
                visible: !!Media.player
                x: 26; y: 166
                Knob { sign: "prev"; can: Media.canPrevious; onClicked: Media.previous() }
                Knob { sign: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                Knob { sign: "next"; can: Media.canNext; onClicked: Media.next() }
            }
            Word { t: root.t; visible: !!Media.player; anchors { right: parent.right; rightMargin: 34 } y: 175; text: song.times.map(time => time.replace(/^0/, "")).join(" of "); color: root.c.fg }
            Art { t: root.t; night: !root.light; name: "bun"; x: 324; y: own ? -130 : -118; width: own ? 74 : 118; mirror: true }
        }

        // The words of the song on a strip of paper.
        Paper {
            visible: Lyrics.here && Look.shows("music")
            c: root.c; seed: 51; r: 18
            width: Math.max(420, Math.min(690, line.implicitWidth + 68)); height: Lyrics.next ? 104 : 76
            x: root.upright ? 640 : 645 + (Math.max(0, list.x - 700) - width) / 2; y: cards.height - (root.upright ? 660 : 20) - height
            Big { id: line; t: root.t; x: 34; y: 20; width: parent.width - 68; height: 36; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; text: Lyrics.line || "♪"; color: root.c.fg; font.pixelSize: 26 }
            Word { t: root.t; visible: text; x: 34; y: 60; width: parent.width - 68; horizontalAlignment: Text.AlignHCenter; text: Lyrics.next; color: root.c.muted; font.pixelSize: 18 }
        }
    }

    // ---- with windows: a frame around each tiled one, in the same pixels as Hyprland's gaps
    Repeater {
        model: ScriptModel { values: Object.keys(root.frames) }
        Frame {
            id: frame
            required property string modelData
            readonly property var at: root.frames[modelData] ?? { n: "", x: 0, y: 0, w: 0, h: 0 }
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData) ?? null
            t: root.t; c: root.c; light: root.light
            visible: !!w && !Windows.bare.includes(root.modelData?.name)
            x: at.x - 16; y: at.y - 48
            width: at.w + 32; height: at.h + 64
            on: w === Windows.front
            name: w ? Apps.of(w).name.toLowerCase() : ""
            title: w ? Apps.title(w) : ""
            onClicked: event => event.button === Qt.LeftButton ? Windows.go(w) : event.button === Qt.MiddleButton ? Windows.close(w) : offers.ask(w, pill)
        }
    }
    Offers { id: offers; t: root.t; bar: root }
}
