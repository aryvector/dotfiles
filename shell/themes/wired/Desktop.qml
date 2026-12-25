import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// Somebody sits alone at night, in three tones on a grid of 4. In front of the picture stands a pole: the wires of the
// neighbourhood come in on its arms, and everything the desktop has to say hangs on it. Behind windows the ground is that
// grid, and every window hangs from the bar by a line of its own.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    // The launcher and the settings stand in front of the picture alone.
    readonly property bool calm: Command.open && Hyprland.focusedMonitor?.name === modelData?.name
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: picture.status !== Image.Loading

    // ---- the picture, 640x360 cells made by dither.py. By day another one, and without any our own: a town at night.
    readonly property string chosen: Look.picture("wired")
    readonly property var pictures: [...(!chosen ? [] : !Look.light ? [chosen] : /\/balcony\.png$/.test(chosen) ? [chosen.replace("balcony.png", "street-light.png")] : [chosen.replace(/(\.\w+)$/, "-day$1"), chosen]),
        t.dir + (Look.light ? "day.png" : "night.png")]
    property int tried: 0
    onPicturesChanged: tried = 0

    // ---- today
    readonly property var ahead: Todo.rest.filter(task => !(task.when > new Date(clock.date).setHours(23, 59, 59)))
    readonly property string after: {
        const next = Todo.next;
        if (!next) return "";
        const now = clock.date, days = Math.round((new Date(next.when).setHours(12, 0, 0, 0) - new Date(now).setHours(12, 0, 0, 0)) / 86400000), left = Math.ceil((next.when - now) / 60000);
        const when = [days ? Settings.date(next.when, days < 7 ? "ddd" : "d MMM").toLowerCase() : "", next.time && Settings.time(next.when)].filter(part => part).join(" ") || "today";
        return `${when} · ${next.what}` + (!next.time || left >= 2880 ? "" : ` · in ${left >= 60 ? Math.floor(left / 60) + " h " : ""}${left % 60} min`);
    }
    // The time and the length. Some players count on behind the end.
    readonly property var times: { const [now = "", all = ""] = Media.time ? Media.time.split(" / ") : []; return [all && now.length === all.length && now > all ? all : now, all] }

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
            return JSON.stringify({ shown: root.shown, picture: root.pictures[root.tried], weather: sky.text, song: song.text, time: Media.time, ahead: root.ahead.map(task => task.what), after: root.after,
                machine: root.machine.map(row => row.name + " " + row.value + row.more), peak: Math.max(...Media.peaks) });
        }
    }
    readonly property var machine: [
        { name: "cpu", lit: isNaN(Stats.cpu) ? 0 : Math.ceil(Stats.cpu / 5), value: isNaN(Stats.cpu) ? "…" : Math.round(Stats.cpu) + "%", more: isNaN(Stats.cpuHeat) ? "" : ` · ${Math.round(Stats.cpuHeat)}°c` },
        ...(isNaN(Stats.gpu) ? [] : [{ name: "gpu", lit: Math.ceil(Stats.gpu / 5), value: Math.round(Stats.gpu) + "%", more: isNaN(Stats.gpuHeat) ? "" : ` · ${Math.round(Stats.gpuHeat)}°c` }]),
        { name: "mem", lit: Stats.memoryAll ? Math.ceil(20 * Stats.memory / Stats.memoryAll) : 0, value: Stats.memory.toFixed(1), more: ` of ${Math.floor(Stats.memoryAll)} gb` },
        // Every five cells are ten times as much: 0.1, 1, 10, 100 mb/s.
        { name: "net", lit: Net.online ? Math.max(0, Math.min(20, Math.ceil(10 + 5 * Math.log10(Math.max(0.001, Net.rate))))) : 0, value: Net.online ? "↓ " + Net.rate : "off", more: Net.online ? ` · ↑ ${Net.up} mb/s` : "" }
    ]
    readonly property bool busy: Stats.cpu >= 70 || Stats.gpu >= 70 || Stats.cpuHeat >= 90
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    // ---- behind windows
    Item {
        anchors.fill: parent
        visible: !root.shown
        Ground { anchors.fill: parent; c: root.c }
        // The line each window hangs on, as Hyprland last told where it stands (Bar.qml asks when something changed).
        // shortcut: a window that is made wider with the mouse keeps its line where it was until the next change.
        Repeater {
            model: root.shown ? [] : Hyprland.toplevels.values.filter(w => w.workspace && w.workspace === Hyprland.monitors.values.find(m => m.name === root.modelData?.name)?.activeWorkspace && w.lastIpcObject?.at && !w.lastIpcObject.floating)
            Item {
                required property var modelData
                readonly property var own: modelData.lastIpcObject
                readonly property color ink: modelData === Windows.front ? root.c.tone : root.c.muted
                x: Math.round((own.at?.[0] ?? 0) - root.modelData.x + (own.size?.[0] ?? 0) / 2) - 1
                width: 2; height: Math.max(0, (own.at?.[1] ?? 0) - root.modelData.y)
                Rectangle { width: 2; height: parent.height; color: parent.ink }
                Rectangle { x: -5; y: parent.height - 14; width: 12; height: 4; color: parent.ink }
                Rectangle { x: -3; y: parent.height - 8; width: 8; height: 4; color: parent.ink }
            }
        }
    }

    Item {
        id: sheet
        readonly property real extra: root.width / scale - 2560     // what the screen has more on the left
        visible: root.shown
        width: 2560; height: 1440
        anchors { right: parent.right; bottom: parent.bottom }
        scale: Math.min(root.width / 2560, root.height / 1440)
        transformOrigin: Item.BottomRight

        Image {
            id: picture
            width: 2560; height: 1440
            source: root.pictures[root.tried]
            sourceSize.width: 640
            smooth: false
            asynchronous: true
            retainWhileLoading: true
            fillMode: Image.PreserveAspectCrop
            onStatusChanged: if (status === Image.Error && root.tried < root.pictures.length - 1) root.tried++
        }
        Rectangle { x: 1732; width: parent.width - x; height: parent.height; color: root.c.bg }     // any other picture ends at the pole

        // ---- the pole, its wires, and one crow on the lowest of them
        Shape {
            visible: Look.shows("wires") && !root.calm
            preferredRendererType: Shape.CurveRenderer
            component Line: ShapePath { strokeWidth: 2; strokeColor: root.c.wire; fillColor: "transparent" }
            Line { PathSvg { path: `M1651 158 Q800 330 ${-20 - sheet.extra} 110 M1691 158 Q830 300 ${-20 - sheet.extra} 70 M1675 218 Q810 400 ${-20 - sheet.extra} 170` } }
            ShapePath { strokeWidth: -1; fillColor: root.c.wire; PathSvg { path: "M1180 267h12v-4h8v4h4v4h-4v8h-4v8h-12v-4h-8v-4h4z" } }
        }
        Shape {
            visible: !root.calm
            ShapePath {
                strokeWidth: 2; strokeColor: root.c.muted; fillColor: root.c.bg
                PathSvg { path: "M1724 1450V120h8V1450 M1640 166h124v8h-124z M1664 226h100v8h-100z M1648 166v-10h6v10 M1688 166v-10h6v10 M1750 166v-10h6v10 M1672 226v-10h6v10 M1750 226v-10h6v10 M1736 292h36v60h-36z M1736 304h36 M1736 340h36 M1754 292v-14h-22" }
            }
        }

        Part { name: "Clock"; fit: true; visible: Look.shows("clock") && !root.calm; x: 1824; y: 112; width: 672; height: 240 }
        Dot {
            t: root.t
            visible: Look.shows("date") && !root.calm
            x: 1832; y: 376
            text: ["日", "月", "火", "水", "木", "金", "土"][clock.date.getDay()] + "曜日 · " + Settings.date(clock.date, "ddd d MMM").toLowerCase()
            color: root.c.fg
            font.pixelSize: 32
        }
        Mono { id: sky; t: root.t; visible: Look.shows("date") && !root.calm; x: 1832; y: 426; width: 664; text: Weather.text.replace("° ", "°c · "); color: root.c.muted }

        Column {
            visible: !root.calm
            x: 1792; y: 488
            spacing: 24
            Box {
                t: root.t; c: root.c
                visible: Look.shows("machine")
                text: "signal"; more: root.busy ? "under load" : "all quiet"
                Column {
                    width: parent.width
                    Repeater {
                        model: root.machine.length
                        Item {
                            id: gauge
                            required property int index
                            readonly property var own: root.machine[index] ?? ({ name: "", lit: 0, value: "", more: "" })
                            width: parent.width; height: 32
                            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: gauge.own.name; color: root.c.muted; font.pixelSize: 14 }
                            Seg { x: 64; anchors.verticalCenter: parent.verticalCenter; c: root.c; lit: Math.min(20, gauge.own.lit) }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                Mono { id: number; t: root.t; text: gauge.own.value; color: root.c.fg }
                                Mono { t: root.t; anchors.baseline: number.baseline; text: gauge.own.more; color: root.c.muted; font.pixelSize: 14 }
                            }
                        }
                    }
                }
            }
            Box {
                t: root.t; c: root.c
                visible: Look.shows("music")
                text: "now playing"; more: Media.player ? (Media.player.identity || "a player").toLowerCase() : "nothing"; calm: !Media.player
                Column {
                    width: parent.width
                    Mono { id: song; t: root.t; width: parent.width; height: 24; text: Media.title.toLowerCase() || "nothing is playing"; color: Media.title ? root.c.fg : root.c.muted }
                    Mono { t: root.t; width: parent.width; height: 24; visible: text; text: [Media.artist, Media.album].filter(part => part).join(" · ").toLowerCase(); color: root.c.muted }
                    // The sound of the last two seconds. Silence is a flat line.
                    Item {
                        width: parent.width; height: 76
                        Repeater {
                            model: 48        // two for each peak, the second one half way to the next
                            Rectangle {
                                required property int index
                                readonly property int high: 4 * Math.max(1, Math.round(8 * Math.min(2, Media.peaks[index >> 1] + Media.peaks[Math.min(23, index + 1 >> 1)])))
                                x: 14 * index; y: 72 - high
                                width: 10; height: high
                                color: Media.playing ? root.c.tone : root.c.empty
                            }
                        }
                    }
                    Item {
                        visible: !!Media.player
                        width: parent.width; height: 36
                        Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.times[0]; color: root.c.muted; font.pixelSize: 14 }
                        Mono { t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.times[1]; color: root.c.muted; font.pixelSize: 14 }
                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            Key { t: root.t; c: root.c; visible: Media.player?.canGoPrevious ?? false; keys: ["|<"]; button: true; onClicked: Media.previous() }
                            Key { t: root.t; c: root.c; visible: Media.player?.canTogglePlaying ?? false; keys: [Media.playing ? "pause" : "play"]; lit: true; button: true; onClicked: Media.toggle() }
                            Key { t: root.t; c: root.c; visible: Media.player?.canGoNext ?? false; keys: [">|"]; button: true; onClicked: Media.next() }
                        }
                    }
                }
            }
            Box {
                t: root.t; c: root.c
                visible: Look.shows("plan")
                text: "today"; more: Todo.done.length ? `${Todo.done.length} of ${Todo.done.length + Todo.tasks.length} done` : root.ahead.length ? root.ahead.length + " left" : "nothing left"; calm: !root.ahead.length && !Todo.done.length
                Column {
                    width: parent.width
                    Repeater {
                        model: Todo.done.slice(0, Math.max(0, Math.min(2, 7 - root.ahead.length)))
                        Item {
                            required property string modelData
                            width: parent.width; height: 32
                            Mono { t: root.t; width: parent.width; anchors.verticalCenter: parent.verticalCenter; text: "[x] " + parent.modelData; color: root.c.muted; font.strikeout: true }
                        }
                    }
                    Repeater {
                        model: root.ahead.slice(0, 7)
                        Item {
                            required property var modelData
                            width: parent.width; height: 32
                            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "[ ]"; color: root.c.acc; MouseArea { anchors { fill: parent; margins: -6 } onClicked: Todo.tick(parent.parent.modelData) } }
                            Mono { t: root.t; x: 41; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; text: (parent.modelData.time ? Settings.time(parent.modelData.when) + " " : "") + parent.modelData.what; color: root.c.fg }
                        }
                    }
                    Mono { visible: !root.ahead.length && !root.after; t: root.t; height: 32; verticalAlignment: Text.AlignVCenter; text: "the line is quiet. nothing to do today."; color: root.c.muted }
                    Item {
                        visible: root.after
                        width: parent.width; height: 40
                        Mono { t: root.t; y: 14; text: "next"; color: root.c.acc }
                        Mono { t: root.t; x: 52; y: 14; width: parent.width - x; text: root.after; color: root.c.muted }
                    }
                }
            }
        }
        // ---- the words of the song, on a line of their own from the pole
        Item {
            id: words
            visible: Look.shows("music") && Lyrics.here && !root.calm
            x: 1664; y: 1236
            Rectangle { x: 8; y: 23; width: 52; height: 2; color: root.c.muted }
            Rectangle { y: 20; width: 8; height: 8; color: root.c.wire }
            Rectangle {
                x: -width
                width: Math.max(sung.contentWidth, after.contentWidth) + 40; height: (after.text ? after.y + after.height : sung.y + sung.height) + 14
                color: root.c.bg
                border { width: 1; color: root.c.line }
            }
            Dot {
                id: sung
                t: root.t
                x: -width - 20; y: 8
                width: 1240
                horizontalAlignment: Text.AlignRight
                wrapMode: Text.Wrap; maximumLineCount: 2
                text: Lyrics.line || "♪"
                color: Lyrics.line ? root.c.fg : root.c.muted
                font.pixelSize: 48
                onTextChanged: if (root.shown && Look.motion !== "none") come.restart()
                NumberAnimation on opacity { id: come; running: false; from: 0; to: 1; duration: 200 }
            }
            Mono { id: after; t: root.t; x: -width - 20; y: sung.y + sung.height + 4; width: 1240; horizontalAlignment: Text.AlignRight; text: Lyrics.next; color: root.c.muted }
        }
        Row {
            visible: Look.shows("keys") && !root.calm
            anchors { right: parent.right; rightMargin: 64 }
            y: 1376
            spacing: 24
            Key { t: root.t; c: root.c; keys: ["super", "tab"]; label: "all windows" }
            Key { t: root.t; c: root.c; keys: ["super", "space"]; label: "find anything" }
        }
    }
}
