import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: the song, the machine, the day and every workspace, on one sheet. Super+Shift+X or a click on the clock
// opens it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit - 64      // more than 1376 on a screen that stands upright
    readonly property bool low: t.bar.edge === "bottom"
    readonly property real top_: low ? 0 : 64
    readonly property int gap: 32
    readonly property int tall: 1270
    property var system: []         // name, kernel, seconds since the start
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: top_ * unit; bottom: (64 - top_) * unit }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
        running: true
        command: ["sh", "-c", ". /etc/os-release; echo \"$NAME\"; uname -r; cut -d. -f1 /proc/uptime"]
        stdout: StdioCollector { onStreamFinished: root.system = text.trim().split("\n") }
    }

    component Quiet: Mono { t: root.t; color: root.c.muted; font.pixelSize: 14 }

    Item {
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        id: ground
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space && Media.player?.canTogglePlaying) Media.toggle();
            else event.accepted = false;
        }
        Ground { c: root.c; anchors.fill: parent }

        Row {
            id: all
            readonly property real part: (root.wide - 96 - 2 * root.gap) / 20
            x: 48; y: root.gap + 8
            spacing: root.gap

            // ---- the song, and where the windows are
            Column {
                width: 8 * all.part
                spacing: root.gap
                Frame {
                    id: song
                    readonly property var player: Media.player
                    t: root.t; c: root.c
                    flat: true; hook: root.low ? -1 : width / 2; drop: root.gap + 8
                    width: parent.width
                    height: 640
                    Head { t: root.t; c: root.c; text: "now playing"; more: !song.player ? "nothing" : Audio.muted ? "muted" : "vol " + Audio.volume; calm: !song.player || Audio.muted }
                    Rectangle {
                        y: 60
                        width: 280; height: 280
                        color: root.c.card
                        border { width: 1; color: root.c.muted }
                        Figure { t: root.t; anchors.centerIn: parent; text: "♪"; color: root.c.muted; font.pixelSize: 128 }
                        Image { anchors { fill: parent; margins: 1 } source: Media.cover; sourceSize: Qt.size(560, 560); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    }
                    Column {
                        x: 312; y: 60
                        width: parent.width - x
                        spacing: 10
                        Figure { t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; text: Media.title || "nothing is playing"; color: root.c.fg; font.pixelSize: 48 }
                        Mono { visible: text; t: root.t; width: parent.width; text: Media.artist; color: root.c.fg }
                        Mono { visible: text; t: root.t; width: parent.width; text: Media.album; color: root.c.muted }
                        Quiet { visible: !song.player; text: "play a song and it shows here" }
                        Row {
                            visible: !!song.player
                            topPadding: 10
                            spacing: 10
                            Press { t: root.t; c: root.c; visible: Media.canPrevious; text: "|<"; onClicked: Media.previous() }
                            Press { t: root.t; c: root.c; visible: song.player?.canTogglePlaying ?? false; text: Media.playing ? "pause" : "play"; on: true; onClicked: Media.toggle() }
                            Press { t: root.t; c: root.c; visible: Media.canNext; text: ">|"; onClicked: Media.next() }
                        }
                        Row {
                            visible: Mpris.players.values.length > 1
                            spacing: 10
                            Repeater {
                                model: Mpris.players.values
                                Press { required property var modelData; t: root.t; c: root.c; height: 32; text: Notifs.clean(modelData.identity, 20).toLowerCase(); on: modelData === song.player; onClicked: Media.chosen = modelData.dbusName }
                            }
                        }
                    }
                    Track {
                        visible: song.player?.lengthSupported ?? false
                        t: root.t; c: root.c
                        y: 368
                        width: parent.width - 170
                        // Media asks for the place once a second.
                        value: song.player?.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0
                        fixed: !song.player?.canSeek
                        onMoved: v => song.player.position = v * song.player.length
                    }
                    Mono { visible: !!song.player; t: root.t; anchors.right: parent.right; y: 363; text: Media.time; color: root.c.fg }
                    Column {        // the words of the song
                        visible: Lyrics.here
                        y: 404
                        width: parent.width
                        spacing: 6
                        Dot { visible: !Lyrics.line; t: root.t; text: "♪"; color: root.c.dim; font.pixelSize: 32 }
                        Dot { visible: text; t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; text: Lyrics.line; color: root.c.fg; font.pixelSize: 28 }
                        Quiet { visible: text; width: parent.width; text: Lyrics.next }
                    }
                    // what came out of the speaker in the last five seconds
                    Repeater {
                        model: 64
                        Rectangle {
                            required property int index
                            readonly property real pitch: parent.width / 64
                            readonly property int high: 4 * Math.max(1, Math.round((Lyrics.here ? 20 : 44) * Math.sqrt(Media.wave[index])))
                            x: Math.round(pitch * index); y: 600 - high
                            width: Math.round(pitch) - 4; height: high
                            color: Media.playing ? root.c.tone : root.c.line
                        }
                    }
                }
                Frame {
                    t: root.t; c: root.c
                    flat: true
                    width: parent.width; height: root.tall - 640 - root.gap
                    Column {
                        width: parent.width
                        Head { t: root.t; c: root.c; text: "windows"; more: Windows.teams.reduce((n, team) => n + team.windows.length, 0) + " open" }
                        Repeater {
                            model: Windows.teams
                            Rectangle {
                                id: team
                                required property var modelData
                                readonly property bool here: modelData.id === Windows.idOf(Hyprland.focusedWorkspace)
                                width: parent.width; height: 60
                                color: near.containsMouse ? root.c.ghost : "transparent"
                                Figure { t: root.t; x: 8; anchors.verticalCenter: parent.verticalCenter; text: team.modelData.mark; color: team.here ? root.c.acc : root.c.fg; font.pixelSize: 32 }
                                Quiet { x: 52; anchors.verticalCenter: parent.verticalCenter; width: 70; text: Windows.called(team.modelData).replace(/^\d+ ?/, ""); color: team.here ? root.c.acc : root.c.muted }
                                Quiet { visible: !team.modelData.windows.length; x: 136; anchors.verticalCenter: parent.verticalCenter; text: "empty" }
                                Row {
                                    x: 136
                                    height: parent.height
                                    spacing: 24
                                    Repeater {
                                        model: team.modelData.windows.slice(0, 5)
                                        Row {
                                            required property var modelData
                                            anchors.verticalCenter: parent?.verticalCenter
                                            spacing: 10
                                            Emblem { t: root.t; c: root.c; w: parent.modelData; width: 32; height: 32 }
                                            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 110); text: Apps.of(parent.modelData).name.toLowerCase(); color: root.c.fg }
                                        }
                                    }
                                }
                                Quiet { visible: team.modelData.windows.length > 5; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "+" + (team.modelData.windows.length - 5) }
                                MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Windows.enter(team.modelData) } }
                            }
                        }
                    }
                }
            }

            // ---- the machine: a number, and the last two minutes of it
            Frame {
                id: machine
                readonly property int up: Math.floor((root.system[2] ?? 0) / 60)
                t: root.t; c: root.c
                flat: true; hook: root.low ? -1 : width / 2; drop: root.gap + 8
                width: 6.5 * all.part; height: root.tall
                Column {
                    width: parent.width
                    Repeater {
                        model: [{ name: "processor", of: "cpu" }, { name: "graphics", of: "gpu" }, { name: "memory", of: "memory" }].filter(row => row.of !== "gpu" || !isNaN(Stats.gpu))
                        Item {
                            id: gauge
                            required property var modelData
                            readonly property var now: ({
                                cpu: [isNaN(Stats.cpu) ? "…" : Math.round(Stats.cpu) + "%", isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°c"],
                                gpu: [Math.round(Stats.gpu) + "%", isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°c"],
                                memory: [Stats.memory.toFixed(1), "of " + Math.floor(Stats.memoryAll) + " gb"]
                            })[modelData.of]
                            readonly property var past: Stats.past[modelData.of]
                            width: parent.width; height: 318
                            Head { t: root.t; c: root.c; text: gauge.modelData.name; more: "2 minutes"; calm: true }
                            Figure { id: big; t: root.t; y: 62; text: gauge.now[0]; color: root.c.fg }
                            Mono { t: root.t; anchors { left: big.right; leftMargin: 14; baseline: big.baseline } text: gauge.now[1]; color: root.c.muted }
                            Repeater {
                                model: 60
                                Rectangle {
                                    required property int index
                                    readonly property real pitch: gauge.width / 60
                                    readonly property int high: 4 + 4 * Math.round(gauge.past[index] / 100 * 32)
                                    x: Math.round(pitch * index); y: 294 - high
                                    width: Math.round(pitch) - 3; height: high
                                    color: index === 59 ? root.c.tone : root.c.dim
                                }
                            }
                        }
                    }
                    Head { t: root.t; c: root.c; text: "disk"; more: Stats.diskAll ? Math.round(Stats.diskAll - Stats.disk) + " gb free of " + Math.round(Stats.diskAll) : "" }
                    Item { width: parent.width; height: 44; Track { t: root.t; c: root.c; anchors.verticalCenter: parent.verticalCenter; width: parent.width; fixed: true; value: Stats.diskAll ? Stats.disk / Stats.diskAll : 0 } }
                    Head { t: root.t; c: root.c; text: "system"; more: "up " + (machine.up >= 60 ? Math.floor(machine.up / 60) + " h " : "") + machine.up % 60 + " min" }
                    Item { width: 1; height: 10 }
                    Repeater {
                        model: [["name", root.system[0] ?? ""], ["kernel", root.system[1] ?? ""], ["net", Net.online ? "↓ " + Net.rate + " mb/s" : "off"], ...(Updates.state === "known" ? [["updates", (Updates.list.length || "none") + " pending"]] : [])]
                        Item {
                            required property var modelData
                            width: parent.width; height: 30
                            Quiet { text: parent.modelData[0] }
                            Mono { t: root.t; x: 110; width: parent.width - x; text: parent.modelData[1]; color: root.c.fg }
                        }
                    }
                }
            }

            // ---- the day
            Frame {
                t: root.t; c: root.c
                flat: true; hook: root.low ? -1 : width / 2; drop: root.gap + 8
                width: 5.5 * all.part; height: root.tall
                Column {
                    id: day
                    width: parent.width
                    Head { t: root.t; c: root.c; text: "sky"; more: Weather.now ? "open-meteo" : ""; calm: true }
                    Sky { t: root.t; c: root.c; width: parent.width }
                    Head { t: root.t; c: root.c; z: -1; text: "calendar"; more: month.plan || month.name; opens: month.turn !== 0; onClicked: month.turn = 0; turns: true; onTurned: by => month.turn += by }
                    Item { width: 1; height: 8 }
                    Month { id: month; z: -1; t: root.t; c: root.c; width: parent.width; row: 46 }
                    Item { width: 1; height: 14 }
                    Head { id: todo; t: root.t; c: root.c; text: "to do"; more: Todo.tasks.length ? Todo.tasks.length + " left" : "nothing left"; calm: !Todo.tasks.length }
                    Item { width: 1; height: 10 }
                }
                Tasks { t: root.t; c: root.c; home: ground; y: day.height; width: parent.width; height: root.tall - 40 - y }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 48 }
            y: root.high - 44
            spacing: 24
            Key { t: root.t; c: root.c; visible: Media.player?.canTogglePlaying ?? false; keys: ["space"]; label: Media.playing ? "pause" : "play" }
            Key { t: root.t; c: root.c; keys: ["esc"]; label: "close" }
        }
    }
}
