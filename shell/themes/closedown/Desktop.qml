import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "layout.js" as Layout

// The test card. On an empty screen every block of it is a widget. With windows there it lies still behind them, and this
// window draws the strips above the tiled ones: it is under every window, so a strip only shows in the gap that Hyprland
// leaves for it, and takes no click. hypr.lua says where the windows are.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: card.ready
    readonly property real unit: height > 0 ? height / 1440 : 1

    property var frames: ({})               // address: { n, x, y, w, h }
    readonly property bool tiled: Object.keys(frames).length > 0

    readonly property var spaces: Array.from({ length: 9 }, (_, i) => Windows.teams.find(s => s.id === i + 1) ?? { id: i + 1, windows: [] })
    readonly property int here: Windows.idOf(Hyprland.monitors.values.find(m => m.name === modelData?.name)?.activeWorkspace)
    readonly property int opened: Windows.teams.reduce((n, s) => n + s.windows.length, 0)

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.bg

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

    // For tools/check-desktop.py.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string { return JSON.stringify({ shown: root.shown, chosen: 0, weather: Weather.text, live: [root.opened, Games.all, [Media.title, Media.time], Todo.rest.map(task => task.what), Stats.cpu], peak: Math.max(...Media.peaks), frames: root.frames }) }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown || !root.tiled }

    // "in 7 h 46"
    function until(date) {
        const m = Math.round((date - clock.date) / 60000), h = Math.floor(m / 60);
        return h < 1 ? `${m} min` : h < 48 ? `${h} h ${String(m % 60).padStart(2, "0")}` : `${Math.round(h / 24)} days`;
    }

    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 18; height: 26 }
    component Said: Mono { t: root.t; color: root.c.fg; font.pixelSize: 26; height: 44 }
    component Block: Box { t: root.t; c: root.c }

    Item {
        id: page
        width: root.width / root.unit
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real column: width - 592

        Card {
            id: card
            t: root.t; c: root.c; light: root.light
            width: parent.width
            // The light look has pictures of its own in the folder "light", under the same name.
            picture: { const p = Look.picture("closedown"); return root.light ? p.replace(/([^/]+)$/, "light/$1") : p }
        }

        // The cross of the card. It sits on whatever is in the middle.
        Repeater {
            model: [[-150, -1, 110, 2], [40, -1, 110, 2], [-1, -150, 2, 110], [-1, 40, 2, 110]]
            Rectangle {
                required property var modelData
                x: card.middle + modelData[0]; y: 720 + modelData[1]; width: modelData[2]; height: modelData[3]
                color: "#e9eddc"
                Rectangle { z: -1; anchors { fill: parent; margins: -2 } color: root.light ? "transparent" : "#000000" }
            }
        }

        // What still makes sense behind a floating window.
        Item {
            visible: root.shown || !root.tiled
            anchors.fill: parent
            Month { visible: Look.shows("month"); t: root.t; c: root.c; width: parent.width }
            Rectangle {
                x: card.middle - 240; y: 44
                width: 480; height: 64
                color: root.light ? "#0d0f0b" : "#000000"
                Row {
                    anchors.centerIn: parent
                    Mono { id: date; t: root.t; text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toLowerCase() + " · "; color: "#e9eddc"; font { pixelSize: 30; bold: true } }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "日月火水木金土"[clock.date.getDay()] + "曜日"; color: "#e9eddc"; font { family: "Noto Sans CJK JP"; weight: Font.Medium; pixelSize: 28 } }
                }
            }
            Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 48; y: 476; width: page.width - 80; height: 500 }
        }

        Item {
            visible: root.shown
            anchors.fill: parent

            Rectangle {
                x: card.middle - 240; y: 1300
                width: 480; height: 96
                color: root.light ? "#0d0f0b" : "#000000"
                Mono { id: brand; t: root.t; x: (parent.width - width - 26) / 2; y: 4; height: 56; text: Quickshell.env("USER") + "/index"; color: "#e9eddc"; font { pixelSize: 44; bold: true } }
                Mono { t: root.t; anchors { left: brand.right; top: brand.top } height: 56; text: "_"; color: root.t.dark.acc; font { pixelSize: 44; bold: true } }
                Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 60; height: 28; text: Windows.label(root.here) + " · nothing open"; color: "#e9eddc"; font.pixelSize: 20 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
            }

            // The words of the song as a set shows them to whoever cannot hear: black boxes at the lower rim.
            Loader {
                active: root.shown && Look.shows("music") && Lyrics.here
                x: card.middle; y: 1284
                sourceComponent: Item {
                    component Caption: Rectangle {
                        property alias text: words.text
                        property alias font: words.font
                        property alias ink: words.color
                        property alias rows: words.maximumLineCount
                        visible: text
                        x: -width / 2
                        width: words.contentWidth + 36; height: words.contentHeight + 14
                        color: root.light ? "#0d0f0b" : "#000000"
                        Mono { id: words; t: root.t; anchors.centerIn: parent; width: Math.min(implicitWidth, 860); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: "#e9eddc" }
                    }
                    Caption { y: -106 - height; text: Lyrics.line || "[music]"; ink: Lyrics.line ? "#e9eddc" : root.t.dark.muted; rows: 2; font { pixelSize: 38; bold: true } }
                    Caption { y: -98; text: Lyrics.next; ink: root.t.dark.muted; rows: 1; font.pixelSize: 22 }
                }
            }

            Block {
                id: outside
                visible: Look.shows("weather") || Look.shows("todo")
                readonly property var now: Weather.now
                readonly property var sun: now ? [["sunrise", now.daily.sunrise[0]], ["sunset", now.daily.sunset[0]], ["sunrise", now.daily.sunrise[1]]].find(s => new Date(s[1]) > clock.date) : null
                x: 56; y: 52
                head: Look.shows("weather") ? "outside" : "to do"
                note: !Look.shows("weather") ? Todo.tasks.length ? Todo.tasks.length + " open" : ""
                    : sun ? `${sun[0]} ${sun[1].slice(11)} · ${root.until(new Date(sun[1]))} of ${sun[0] === "sunrise" ? "night" : "day"} left` : now ? "" : Weather.place ? "no answer yet" : "aryshell weather <town>"
                Anton {
                    id: sky
                    visible: Look.shows("weather")
                    t: root.t
                    y: 30
                    width: 520; height: 150
                    verticalAlignment: Text.AlignVCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 60
                    text: outside.now ? Weather.name(outside.now.current.weather_code) + "  " + Math.round(outside.now.current.temperature_2m) + "°" : "no signal"
                    color: root.c.fg
                    font { pixelSize: 150; letterSpacing: 2 }
                }
                Item {
                    visible: Look.shows("todo")
                    y: Look.shows("weather") ? 200 : 0
                    width: 520
                    Small { visible: Look.shows("weather"); text: "// to do" }
                    Small { visible: Look.shows("weather") && Todo.tasks.length > 0; anchors.right: parent.right; text: Todo.tasks.length + " open" }
                    Column {
                        y: 26
                        Said { visible: !Todo.tasks.length; text: "nothing to do" }
                        Repeater {
                            model: Todo.rest.slice(0, Todo.next ? 2 : 3)
                            Item {
                                required property var modelData
                                width: 520; height: 44
                                Rectangle { x: 2; y: 9; width: 26; height: 26; color: "transparent"; border { width: 3; color: root.c.fg } }
                                Said { x: 40; width: 480; text: modelData.what }
                            }
                        }
                        Row {
                            visible: !!Todo.next
                            spacing: 14
                            Said { width: Math.min(implicitWidth, 506 - soon.width); text: Todo.next ? (Todo.next.time + " " + Todo.next.what).trim() : "" }
                            Rectangle {
                                id: soon
                                anchors.verticalCenter: parent.verticalCenter
                                width: when.implicitWidth + 20; height: 38
                                color: root.c.acc
                                Mono { id: when; t: root.t; anchors.centerIn: parent; text: Todo.next ? "in " + root.until(Todo.next.when) : ""; color: "#111111"; font { pixelSize: 26; bold: true } }
                            }
                        }
                    }
                }
            }

            Block {
                visible: Look.shows("workspaces")
                x: 56; y: 1000
                readonly property int used: Windows.teams.filter(s => s.windows.length).length
                head: "workspaces"
                note: root.opened ? `${root.opened} window${root.opened > 1 ? "s" : ""} on ${used} · ${Windows.label(root.here)} is empty` : "all of them are empty"
                Row {
                    y: 34
                    Repeater {
                        model: root.spaces
                        Item {
                            id: space
                            required property var modelData
                            required property int index
                            readonly property bool now: modelData.id === root.here
                            width: 520 / 9; height: 314
                            Rectangle {
                                width: Math.ceil(parent.width); height: 230
                                color: Layout.bars(root.t.wedge[root.light ? "light" : "dark"], root.c.wound)[space.index]
                            }
                            Rectangle { y: 230; width: parent.width; height: 64; color: space.now ? root.c.acc : "transparent" }
                            Anton { t: root.t; x: (parent.width - width) / 2; y: 238; text: space.modelData.id; color: space.now ? "#111111" : space.modelData.windows.length ? root.c.fg : root.c.dim; font.pixelSize: 48 }
                            Row {
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 296 }
                                spacing: space.modelData.windows.length > 5 ? 2 : 4
                                Repeater { model: Math.min(9, space.modelData.windows.length); Rectangle { width: space.modelData.windows.length > 5 ? 4 : 7; height: 16; color: root.c.fg } }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${space.modelData.id} })`) }
                        }
                    }
                }
            }

            Block {
                visible: Look.shows("music")
                x: page.column - 16; y: 52
                head: Media.player ? Media.playing ? "playing" : "paused" : "sound"
                note: [Media.player ? (Media.player.identity ?? "").toLowerCase() : "", Audio.speaker ? Audio.muted ? "muted" : "vol " + Audio.volume : ""].filter(x => x).join(" · ")
                Anton {
                    t: root.t
                    y: 34
                    width: 520; height: 84
                    verticalAlignment: Text.AlignVCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 44
                    text: Media.player ? Media.title.toLowerCase() : "silence"
                    color: root.c.fg
                    font { pixelSize: 76; letterSpacing: 1 }
                }
                Said { id: length; anchors.right: parent.right; y: 124; height: 36; text: Media.time.replace(/\b0(\d:)/g, "$1") }
                Said { y: 124; height: 36; width: 500 - length.width; text: Media.player ? (Media.player.trackArtist || "unknown artist").toLowerCase() : "nothing is playing" }
                Rectangle {
                    y: 168; width: 520; height: 8; color: root.c.fade
                    Rectangle { height: 8; color: root.c.fg; width: Media.player?.lengthSupported && Media.player.length > 0 ? 520 * Math.min(1, Media.player.position / Media.player.length) : 0 }
                }
                // The gratings of the card, finer to the right. Each is as high as the loudest of a third of a second.
                Row {
                    y: 188
                    spacing: 8
                    Repeater {
                        model: [11, 8, 6, 4, 3, 2]
                        Item {
                            id: grating
                            required property int modelData
                            required property int index
                            width: 80; height: 140
                            Repeater {
                                model: Math.floor(80 / (2 * grating.modelData)) + 1
                                Rectangle {
                                    required property int index
                                    x: 2 * grating.modelData * index
                                    visible: x + width <= 80
                                    anchors.bottom: parent.bottom
                                    width: grating.modelData
                                    height: Media.playing ? 4 + 136 * Math.max(...Media.peaks.slice(4 * grating.index, 4 * grating.index + 4)) : 4
                                    color: root.c.fg
                                }
                            }
                        }
                    }
                }
                Small { y: 332; height: 24; font.pixelSize: 16; text: Media.playing ? "loudness, 2 seconds ago" : "" }
                Small { y: 332; height: 24; font.pixelSize: 16; anchors.right: parent.right; text: Media.playing ? "now" : "" }
                MouseArea { anchors.fill: parent; enabled: !!Media.player; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: Media.player.togglePlaying() }
            }

            Block {
                visible: Look.shows("system")
                x: page.column - 16; y: 1000
                head: "machine"
                note: Vpn.state === "" ? "" : "vpn " + (Vpn.state === "connected" ? Vpn.place || "on" : Vpn.state === "error" ? "blocked" : Vpn.state)
                Column {
                    y: 26
                    Repeater {
                        id: machine
                        readonly property var rows: [
                            ["cpu", Stats.cpu / 100, `${Math.round(Stats.cpu)}%` + (isNaN(Stats.cpuHeat) ? "" : ` · ${Math.round(Stats.cpuHeat)}°`)],
                            ["gpu", Stats.gpu / 100, `${Math.round(Stats.gpu)}%` + (isNaN(Stats.gpuHeat) ? "" : ` · ${Math.round(Stats.gpuHeat)}°`)],
                            ["mem", Stats.memory / Stats.memoryAll, `${Stats.memory.toFixed(1)} / ${Math.floor(Stats.memoryAll)} gb`],
                            ["net", Net.rate / 12.5, Net.online ? `↓ ${Net.rate} mb/s` : "off"]     // the whole wedge is 100 mbit
                        ].map(m => isNaN(m[1]) ? [m[0], 0, "–"] : m)
                        model: rows.length      // a number: a meter stays while its words change
                        Item {
                            required property int index
                            readonly property var modelData: machine.rows[index] ?? machine.rows[0]
                            width: 520; height: 62
                            Said { height: 62; text: modelData[0]; font.bold: true }
                            Steps { t: root.t; light: root.light; x: 80; y: 13; width: 234; value: modelData[1] }
                            Said { anchors.right: parent.right; height: 62; text: modelData[2] }
                        }
                    }
                    Item {
                        width: 520; height: 64
                        Rectangle {
                            id: news
                            y: 13
                            width: count.implicitWidth + 20; height: 38
                            color: Notifs.unread && !Notifs.quiet ? root.c.acc : "transparent"
                            border { width: Notifs.unread && !Notifs.quiet ? 0 : 2; color: root.c.muted }
                            Mono { id: count; t: root.t; anchors.centerIn: parent; text: `${Notifs.unread || "no"} notification${Notifs.unread === 1 ? "" : "s"}`; color: Notifs.unread && !Notifs.quiet ? "#111111" : root.c.fg; font { pixelSize: 26; bold: Notifs.unread > 0 } }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell notices")') }
                        }
                        Said { anchors { left: news.right; leftMargin: 16; verticalCenter: news.verticalCenter } text: (Notifs.quiet ? "· quiet " : "") + (Updates.list.length ? `· ${Updates.list.length} updates` : "") }
                    }
                }
            }
        }
    }

    // ---- with windows: a strip for each tiled one, in the same pixels as Hyprland's gaps
    Repeater {
        model: ScriptModel { values: Object.keys(root.frames) }
        Strip {
            required property string modelData
            readonly property var at: root.frames[modelData] ?? { n: "", x: 0, y: 0, w: 0, h: 0 }
            readonly property var w: Hyprland.toplevels.values.find(w => w.address === modelData) ?? null
            t: root.t; c: root.c; light: root.light
            visible: !!w && !root.shown
            x: at.x - 3; y: at.y - 35
            width: at.w + 6
            on: w === Windows.front
            mark: at.n
            seed: at.x + 137 * at.n
            name: w ? Apps.of(w).name : ""
            title: Apps.title(w)
            note: at.w > 420 ? `${at.w} × ${at.h}` : ""
        }
    }
    // Where the tape switches heads: the last lines of the picture, in the gap above the bar.
    Image {
        visible: !root.shown && root.tiled
        x: 0; y: root.height - Math.round(40 * root.unit) - 9
        width: root.width; height: 9
        source: root.t.dir + "art/switch.png"
        fillMode: Image.Tile
        verticalAlignment: Image.AlignTop
    }
}
