import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// The tape. On an empty screen the bands of the picture lie apart, and where one was the desktop says what it knows. With
// windows there is only the flat wound behind them, and this window lays a plate above every tiled one: it is under every
// window, so a plate only shows in the gap that Hyprland leaves for it, and takes no click. hypr.lua says where they are.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: wall.there
    readonly property real unit: height > 0 ? Math.min(width / 2560, height / 1440) : 1

    property var frames: ({})               // address: { x, y, w, h }
    readonly property bool tiled: Object.keys(frames).length > 0

    readonly property var spaces: Array.from({ length: 9 }, (_, i) => Windows.teams.find(s => s.id === i + 1) ?? { id: i + 1, windows: [] })
    readonly property int here: Windows.idOf(Hyprland.monitors.values.find(m => m.name === modelData?.name)?.activeWorkspace)
    readonly property int opened: Windows.teams.reduce((n, s) => n + s.windows.length, 0)

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.void

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell frames " + root.modelData.name + " ")) return;
            const all = {};
            // Hyprland cuts an event after 1024 letters: the last one may be incomplete.
            for (const part of event.data.slice(17 + root.modelData.name.length).split(";")) {
                const [address, x, y, w, h] = part.split(",");
                if (h) all[address] = { x: x - root.modelData.x, y: y - root.modelData.y, w: +w, h: +h };
            }
            root.frames = all;
        }
    }

    // For tools/check-desktop.py.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string { return JSON.stringify({ shown: root.shown, chosen: 0, weather: Weather.text, live: [root.opened, Games.all, [Media.title, Media.time], Todo.rest.map(task => task.what), Stats.cpu], peak: Math.max(...Media.peaks), frames: root.frames, plate: root.plate }) }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown || !root.tiled }

    // She is as near as in the picture all day, and comes nearer still in the last hours before the sun, unless the motion
    // is less than full. This only moves on while the screen is empty. 4 is the picture itself.
    readonly property var sunrise: { const sun = Weather.now?.daily.sunrise[0]; return sun ? new Date(sun).getHours() + new Date(sun).getMinutes() / 60 : 7 }
    function late(date) { const h = date.getHours() + date.getMinutes() / 60; return h < 3 || h >= sunrise || Look.motion !== "full" ? 4 : h < 4 ? 5 : 6 }
    property int plate: late(new Date())
    Binding { target: root; property: "plate"; when: root.shown; value: root.late(clock.date); restoreMode: Binding.RestoreNone }

    // "7 h 46"
    function until(date) {
        const m = Math.round((date - clock.date) / 60000), h = Math.floor(m / 60);
        return h < 1 ? `${m} min` : h < 48 ? `${h} h ${String(m % 60).padStart(2, "0")}` : `${Math.round(h / 24)} days`;
    }

    // Words on the wound. Pink ones only name what stands beside them.
    component Burnt: Dot { t: root.t; color: root.c.ink; cast: root.light ? 0 : 3; font.pixelSize: 32; height: 44 }
    component Dim: Burnt { color: root.c.dim }

    Item {
        id: page
        visible: root.shown || !root.tiled
        x: Math.round((root.width - width * root.unit) / 2); y: Math.round((root.height - height * root.unit) / 2)
        width: 2560; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        Picture {
            id: wall
            anchors.fill: parent
            sourceSize: Qt.size(2560, 1440)
            retainWhileLoading: true
            readonly property string own: Look.picture("torn")
            from: {
                const all = [root.t.dir + (root.light ? "art/wall-light.jpg" : "art/wall.jpg")];
                if (!own) return all;
                // The light look has pictures of its own in the folder "light", under the same name.
                if (root.light) return [own.replace(/([^/]+)$/, "light/$1"), ...all];
                return own.endsWith("/wall.jpg") && root.plate > 4 ? [own.replace("wall.jpg", `night/plate-${root.plate}.jpg`), own, ...all] : [own, ...all];
            }
        }

        // ---- the counter, and the day under it
        Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 72; y: 131; width: 868; height: 284 }
        Row {
            readonly property var now: Weather.now
            readonly property var sun: now ? [["sun", now.daily.sunrise[0]], ["dusk", now.daily.sunset[0]], ["sun", now.daily.sunrise[1]]].find(s => new Date(s[1]) > clock.date) : null
            x: (1012 - width) / 2; y: Look.shows("clock") ? 432 : 290
            Burnt { text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM") + " " + "日月火水木金土"[clock.date.getDay()] + "曜日" }
            Dim { visible: outside.visible; text: " · " }
            Burnt { id: outside; visible: Look.shows("weather"); text: parent.now ? Weather.name(parent.now.current.weather_code) + " " + Math.round(parent.now.current.temperature_2m) + "°" : Weather.place ? "no weather yet" : "no town set" }
            Dim { visible: outside.visible && !!parent.sun; text: parent.sun ? " · " + parent.sun[0] + " " : "" }
            Burnt { visible: outside.visible && !!parent.sun; text: parent.sun?.[1].slice(11) ?? "" }
        }

        Item {
            visible: root.shown
            anchors.fill: parent

            // ---- the workspaces: a tick for every window, and yours turned over
            Row {
                x: 1516; y: 4
                Row {
                    Burnt { height: 64; font.pixelSize: 48; text: Quickshell.env("USER") + "/index"; width: Math.min(implicitWidth, 380) }
                    Burnt { height: 64; font.pixelSize: 48; text: "_"; color: root.c.acid }
                    TapHandler { onTapped: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
                }
                Item { width: 44; height: 1 }
                Repeater {
                    model: Look.shows("workspaces") ? root.spaces : []
                    Item {
                        id: space
                        required property var modelData
                        readonly property bool on: modelData.id === root.here
                        width: 62; height: 80
                        Rectangle { visible: space.on; x: 4; y: 4; width: 62; height: 64; color: root.c.cast }
                        Rectangle { visible: space.on; width: 62; height: 64; color: root.c.ink }
                        Burnt { width: 62; height: 64; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 48; text: space.modelData.id; cast: space.on || root.light ? 0 : 3; color: space.on ? root.c.void : space.modelData.windows.length ? root.c.ink : root.c.dim }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 66
                            spacing: 4
                            Repeater { model: Math.min(5, space.modelData.windows.length); Rectangle { width: 8; height: 12; color: root.c.ink; Rectangle { z: -1; x: 2; y: 2; width: 8; height: 12; color: root.c.cast } } }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${space.modelData.id} })`) }
                    }
                }
            }
            Row {
                x: 1516; y: 80
                Dim { text: `${Windows.label(root.here)} is empty · ` }
                Burnt {
                    text: Notifs.quiet ? "quiet" : Notifs.unread ? Notifs.unread + " waiting" : "nothing new"
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell notices")') }
                }
                Dim { visible: Updates.list.length > 0; text: " · " }
                Burnt { visible: Updates.list.length > 0; text: `${Updates.list.length} update${Updates.list.length > 1 ? "s" : ""}` }
            }

            // ---- what plays
            Item {
                visible: Look.shows("music")
                x: 1836; y: 1020
                width: 680; height: 138
                Burnt { visible: !!Media.player; height: 56; x: Media.playing ? 4 : 0; font.pixelSize: Media.playing ? 28 : 48; text: Media.playing ? "▸" : "▯" }
                Burnt { id: song; x: Media.player ? 48 : 0; height: 56; width: 680 - x; font.pixelSize: 48; text: Media.player ? Media.title : "silence" }
                Row {
                    y: 56
                    readonly property var time: Media.time.replace(/\b0(\d:)/g, "$1").split(" / ")
                    Burnt { width: Math.min(implicitWidth, Media.player ? 260 : 600); text: Media.player ? Media.player.trackArtist || "unknown artist" : "nothing is playing" }
                    Dim { visible: !!Media.time; text: " · " }
                    Burnt { text: parent.time[0] }
                    Dim { visible: parent.time.length > 1; text: " / " + (parent.time[1] ?? "") }
                }
                // Beside the title, or one row lower beside a long one.
                Vu { readonly property bool long: song.x + song.implicitWidth > 456; x: long ? 520 : 470; y: long ? 58 : 8; height: 40; visible: Media.playing; c: root.c; count: long ? 13 : 16; ink: root.c.ink; cast: true; shade: root.c.cast; wide: 8; spacing: 4 }
                Cells { y: 110; c: root.c; shade: root.c.cast; count: 28; wide: 20; tall: 16; spacing: 4; value: Media.player?.lengthSupported && Media.player.length > 0 ? Math.min(1, Media.player.position / Media.player.length) : 0 }
                MouseArea { anchors.fill: parent; enabled: !!Media.player; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: Media.player.togglePlaying() }
            }

            // ---- the machine
            Grid {
                visible: Look.shows("system")
                x: 1836; y: 1162
                columns: 2
                Repeater {
                    id: machine
                    readonly property var rows: [
                        ["cpu", isNaN(Stats.cpu) ? "–" : `${Math.round(Stats.cpu)}%` + (isNaN(Stats.cpuHeat) ? "" : ` ${Math.round(Stats.cpuHeat)}°`)],
                        ["gpu", isNaN(Stats.gpu) ? "–" : `${Math.round(Stats.gpu)}%` + (isNaN(Stats.gpuHeat) ? "" : ` ${Math.round(Stats.gpuHeat)}°`)],
                        ["mem", isNaN(Stats.memory) ? "–" : `${Stats.memory.toFixed(1)} / ${Math.floor(Stats.memoryAll)} gb`],
                        ["net", Net.online ? `↓ ${Net.rate} mb/s` : "off"],
                        ["vpn", ({ "": "none", connected: Vpn.place || "on", error: "blocked" })[Vpn.state] ?? Vpn.state],
                        ["vol", Audio.speaker ? Audio.muted ? "muted" : Audio.volume : "no speaker"]
                    ]
                    model: rows.length      // a number: a meter stays while its words change
                    Row {
                        required property int index
                        readonly property var modelData: machine.rows[index] ?? machine.rows[0]
                        width: 340
                        Dim { width: 64; text: modelData[0] }
                        Burnt { width: 266; text: modelData[1] }
                    }
                }
            }

            // ---- the words of the song, on a strip of tape torn off below her
            Loader {
                active: root.shown && Look.shows("music") && Lyrics.here
                x: 1050; y: 1316
                sourceComponent: Item {
                    id: strip
                    // A line that is too long for the large letters gets two rows of small ones. Japanese letters are twice as wide.
                    readonly property bool long: [...Lyrics.line].reduce((n, letter) => n + (letter > "\u2e80" ? 2 : 1), 0) > 58
                    width: 1510; height: 112
                    Connections { target: Lyrics; function onLineChanged() { if (Look.motion !== "none") slide.restart() } }
                    NumberAnimation { id: slide; target: line; property: "x"; from: 160; to: 96; duration: 120; easing.type: Easing.OutQuad }
                    Rectangle { x: -14; y: 10; width: parent.width + 14; height: parent.height; color: root.light ? root.c.hot : "#010101" }
                    Slab { t: root.t; c: root.c; anchors.fill: parent }
                    Rip { t: root.t; dark: root.light; y: -3; width: parent.width; from: 900; row: 3 }
                    Rip { t: root.t; dark: root.light; y: parent.height - 3; width: parent.width; from: 1500; row: 6 }
                    Rectangle { width: 72; height: parent.height; color: root.c.plate; Dot { t: root.t; anchors.centerIn: parent; text: "♪"; color: root.c.onPlate; font.pixelSize: 64 } }
                    Dot {
                        id: line
                        t: root.t
                        x: 96; y: 2
                        width: 1390; height: 76
                        text: Lyrics.line || "only music"
                        color: Lyrics.line ? root.c.onTape : root.c.grey
                        wrapMode: Text.Wrap; maximumLineCount: strip.long ? 2 : 1
                        lineHeight: strip.long ? 36 : 56; lineHeightMode: Text.FixedHeight
                        font.pixelSize: strip.long ? 32 : 48
                    }
                    Dot { t: root.t; x: 96; y: 76; width: 1390; height: 30; text: Lyrics.next; color: root.c.grey }
                }
            }

            // ---- to do, and what comes next
            Item {
                visible: Look.shows("todo")
                x: 56; y: 1328
                Column {
                    Burnt { visible: !Todo.rest.length; text: Todo.next ? "nothing else to do" : "nothing to do" }
                    // The one done last, where there is room under the open ones.
                    Repeater {
                        model: Todo.rest.length < 2 ? Todo.done.slice(0, 1) : []
                        Dim { required property var modelData; width: 480; text: "■ " + modelData.what; font.strikeout: true }
                    }
                    Repeater {
                        model: Todo.rest.slice(0, 2)
                        Burnt { required property var modelData; width: 480; text: "□ " + modelData.what }
                    }
                }
                Column {
                    x: 500
                    visible: !!Todo.next
                    Row { Dim { text: "next " } Burnt { width: Math.min(implicitWidth, 370); text: Todo.next ? (Todo.next.time + " " + Todo.next.what).trim() : "" } }
                    Row { Dim { text: "in " } Burnt { text: Todo.next ? root.until(Todo.next.when) : "" } }
                }
            }
        }
    }

    // ---- with windows: a plate for each tiled one, in the same pixels as Hyprland's gaps
    Rectangle { visible: !root.shown && root.tiled; anchors.fill: parent; color: root.c.void }
    Repeater {
        model: ScriptModel { values: Object.keys(root.frames) }
        Plate {
            required property string modelData
            readonly property var at: root.frames[modelData] ?? { x: 0, y: 0, w: 0, h: 0 }
            t: root.t; c: root.c; light: root.light
            w: Hyprland.toplevels.values.find(w => w.address === modelData) ?? null
            visible: !!w && !root.shown
            x: at.x + 11; y: at.y - 39
            width: at.w + 6
            on: !!w && w === Windows.front
            seed: Math.abs(at.x * 3 + at.y * 7) + 120
        }
    }
    // The torn edge of the ground, above the bar.
    Rip { visible: !root.shown && root.tiled; t: root.t; dark: root.light; y: root.height - Math.round(56 * root.unit) - 16; width: root.width; height: 12; from: 60; row: 5 }
}
