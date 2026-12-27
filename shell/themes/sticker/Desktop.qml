import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "words.js" as Words

// The screen is a sheet of vinyl. The time and the day are printed on it, and on an empty desktop it is rolled up from the right: she
// looks out from underneath. With windows it lies flat, and this window draws the labels they lie on; it is below every
// window, so nothing of it covers any. hypr.lua says where they are.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property string wish: Look.picture("sticker")
    property string lost: ""                // a picture that is not there: the pictures of other people need not be installed
    readonly property string picture: wish === lost ? "" : wish
    function lose() { const gone = wish; Qt.callLater(() => lost = gone) }
    // She is cut out and stands under the sheet. Any other picture fills what the sheet leaves free, and without one our own stickers lie there.
    readonly property bool cut: picture.endsWith("/figure.png")
    readonly property bool ready: figure.status !== Image.Loading
    readonly property bool upright: height > width
    readonly property real unit: height <= 0 ? 1 : upright ? width / 1440 : Math.min(width / 2560, height / 1440)

    property var frames: ({})               // address: { x, y, w, h } of the tiled windows

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.sheet

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            const [, kind, screen, ...rest] = event.data.split(" ");
            if (screen !== root.modelData.name || kind !== "frames") return;
            const all = {};
            // Hyprland cuts an event after 1024 letters: the last one may be incomplete.
            for (const part of rest.join(" ").split(";")) {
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
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: Weather.text, cpu: Stats.cpu, title: Media.title, time: Media.time, playing: Media.playing, todo: Todo.rest.length, plan: Todo.next?.what ?? "", peak: Math.max(...Media.peaks), peaks: Media.peaks, frames: root.frames });
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    // It comes off when the last window goes. A new window covers it at once.
    property real pulled: 1
    NumberAnimation on pulled { id: pull; running: false; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }
    onShownChanged: { pull.stop(); pulled = 1; if (shown && Look.motion === "full") pull.restart() }
    // The print makes room for the launcher.
    readonly property bool printed: shown && !(Command.open && Hyprland.focusedMonitor?.name === modelData?.name)

    Item {
        id: page
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: root.shown
        readonly property bool upright: root.upright
        readonly property real more: Math.max(0, width - 2560)

        // ---- under the sheet
        Rectangle { anchors.fill: parent; color: root.c.under }
        Image {
            id: figure
            x: !root.cut ? page.upright ? 0 : 980 : page.upright ? 5 : 1130 + 0.6 * page.more
            y: !root.cut ? page.upright ? 1240 : 0 : page.upright ? 1400 : Math.max(-40, page.height - 1990)
            width: root.cut ? 1430 : page.width - x; height: root.cut ? 1950 : page.height - y
            source: root.picture
            sourceSize: root.cut ? Qt.size(1430 * Math.min(1, root.unit), 0) : Qt.size(width * root.unit, height * root.unit)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
            onStatusChanged: if (status === Image.Error && root.picture) root.lose()
        }
        Loader { active: !root.picture; sourceComponent: Own { t: root.t; upright: page.upright } }
        Sheet { anchors.fill: parent; c: root.c; upright: page.upright; pulled: root.pulled }

        // ---- printed on it
        Part { id: time; name: "Clock"; fit: true; visible: root.printed && Look.shows("clock"); x: 34; y: 70; width: 940; height: 830; MouseArea { width: 900; height: 830; z: 9; onClicked: Busy.toggle("dashboard") } }
        component Word: Txt { t: root.t; color: root.c.print; font.pixelSize: 26 }
        Item {
            id: facts
            visible: root.printed
            x: 52; y: 918; width: 810
            TapHandler { onTapped: Busy.toggle("dashboard") }
            Big { t: root.t; visible: Look.shows("date"); y: -4; height: 46; width: 640; verticalAlignment: Text.AlignVCenter; text: Settings.date(clock.date, "dddd d MMMM").toLowerCase(); color: root.c.print; font.pixelSize: 38 }
            // The week. Today is on a block of its own.
            Row {
                visible: Look.shows("week")
                x: -8; y: 58
                spacing: 8
                Repeater {
                    model: 7
                    Rectangle {
                        id: day
                        required property int index
                        readonly property bool today: index === Settings.column(clock.date)
                        readonly property date date: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate() - Settings.column(clock.date) + index)
                        width: 54; height: 59
                        color: today ? root.c.mark : "transparent"
                        Word { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: (Settings.weekdays[day.index] ?? "").toLowerCase().slice(0, 2); color: day.today ? root.c.onMark : root.c.print; font.pixelSize: 17 }
                        Word { anchors.horizontalCenter: parent.horizontalCenter; y: 23; text: day.date.getDate(); color: day.today ? root.c.onMark : root.c.print; font.weight: Font.ExtraBold }
                    }
                }
            }
            Column {
                id: list
                visible: Look.shows("todo")
                y: 133; width: 420
                readonly property var open: [Todo.next, ...Todo.rest].filter(task => task)
                readonly property var done: Todo.done.slice(0, Math.max(open.length ? 0 : 1, Math.min(1, 4 - open.length))).map(what => ({ what, done: true }))
                readonly property int all: open.length + done.length
                Repeater {
                    model: [...list.done, ...list.open].slice(0, list.all > 4 ? 3 : 4)
                    Item {
                        id: task
                        required property var modelData
                        width: list.width; height: 40
                        Rectangle {
                            y: 7; width: 26; height: 26
                            color: "transparent"; border { width: 4; color: root.c.print }
                            Sign { visible: !!task.modelData.done; anchors.centerIn: parent; size: 20; weight: 4.4; name: "check"; color: root.c.print }
                            MouseArea { anchors { fill: parent; margins: -7 } onClicked: { const one = task.modelData.done ? Todo.all.find(one => one.done && one.what === task.modelData.what) : task.modelData; if (one) task.modelData.done ? Todo.untick(one) : Todo.tick(one) } }
                        }
                        Word { x: 40; height: 40; verticalAlignment: Text.AlignVCenter; width: parent.width - x - (due.text ? due.width + 14 : 0); text: task.modelData.what; font.strikeout: !!task.modelData.done }
                        Word { id: due; anchors.right: parent.right; height: 40; verticalAlignment: Text.AlignVCenter; text: Words.due(task.modelData, clock.date, Settings.date, Settings.time); font.weight: Font.ExtraBold }
                    }
                }
                Word { visible: !list.all; height: 40; verticalAlignment: Text.AlignVCenter; text: "nothing to do but this" }
                Word { visible: list.all > 4; x: 40; height: 40; verticalAlignment: Text.AlignVCenter; text: `and ${list.all - 3} more` }
            }
            Item {
                id: sky
                visible: Look.shows("weather")
                readonly property var now: Weather.now
                // "sunny, rain at five": what it is, and the first hour that brings rain or snow.
                readonly property var wet: now && !/rain|snow|storm/.test(Words.sky(now.current.weather_code)) ? Weather.hours.find(hour => /rain|snow|storm/.test(Words.sky(hour.code))) : null
                x: 476; width: 334; height: 96
                Big { t: root.t; anchors.right: parent.right; y: -4; height: 46; verticalAlignment: Text.AlignVCenter; text: sky.now ? Math.round(sky.now.current.temperature_2m) + "°" : ""; color: root.c.print; font.pixelSize: 38 }
                Word { anchors.right: parent.right; y: 62; width: Math.min(implicitWidth, 334); text: !sky.now ? Weather.place ? "no weather yet" : "set a town" : sky.wet ? `${Weather.name(sky.now.current.weather_code)}, ${sky.wet.name} at ${sky.wet.at}` : Weather.name(sky.now.current.weather_code) + (Weather.feels ? ", like " + Weather.feels : "") }
                MouseArea { anchors.fill: parent; onClicked: if (Weather.place) Busy.toggle("dashboard"); else Settings.show("weather") }
            }
            Column {
                visible: Look.shows("machine")
                x: 476; y: 133; width: 334
                Repeater {
                    model: root.shown ? [["cpu", Stats.cpu], ["gpu", Stats.gpu], ["mem", 100 * Stats.memory / Stats.memoryAll], ["disk", 100 * Stats.disk / Stats.diskAll]].filter(row => !isNaN(row[1])) : []
                    Item {
                        id: load
                        required property var modelData
                        width: 334; height: 40
                        Word { height: 40; verticalAlignment: Text.AlignVCenter; text: load.modelData[0] }
                        Rectangle { x: 76; y: 13; width: 206; height: 14; color: root.c.rail; Rectangle { height: 14; width: Math.round(206 * Math.max(0, Math.min(1, load.modelData[1] / 100))); color: root.c.print } }
                        Word { anchors.right: parent.right; height: 40; verticalAlignment: Text.AlignVCenter; text: Math.round(load.modelData[1]); font.weight: Font.ExtraBold }
                    }
                }
            }
        }

        // ---- the programs used most, each a sticker
        Row {
            visible: root.printed && Look.shows("programs")
            x: 40; y: Math.max(1310, page.upright ? 0 : page.height - 130)
            spacing: -4
            readonly property var drawn: Command.appsByUse.filter(entry => entry.app.emblem)
            Repeater {
                model: parent.drawn.slice(0, 8)
                Emblem {
                    id: slap
                    required property var modelData
                    required property int index
                    t: root.t; app: modelData.app
                    width: 108; y: [4, -2, 2, -3, 3, -2, 4, -1][index]
                    rotation: over.containsMouse ? 0 : [-5, 4, -3, 3, -4, 5, -4, 3][index]
                    scale: over.containsMouse ? 1.12 : 1
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(slap.modelData) }
                }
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
            x: at.x - 6; y: at.y - 50
            width: at.w + 12; height: at.h + 56
            on: !!w && w === Windows.front
        }
    }
}
