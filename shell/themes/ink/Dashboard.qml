import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.services
import "hair.js" as Red
import "words.js" as Words

// The dashboard: her face from close by. The fringe is the load of the last two minutes, a longer lock is more work.
// One eye holds the day, the other what plays: it is shut when nothing does. The red hair falls between them, down to
// the window you are in.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var k: Object.assign({}, t, { c: light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property color ink: t.dark.bg             // in the eyes: always ink on paper
    readonly property color paper: t.dark.fg
    readonly property bool tall: screen.height > screen.width      // a screen that stands upright: the eyes one above the other
    readonly property real unit: tall ? Math.min(screen.width / 1280, screen.height / 2240) : Math.min(screen.height / 1440, screen.width / 2260)
    readonly property real wide: screen.width / unit
    property real openedAt: Date.now()
    property bool full: false              // the hair comes a frame after the rest, so that it opens at once
    property bool woken: Look.motion !== "full"
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    Timer { running: !root.woken; interval: 110; onTriggered: root.woken = true }
    Component.onCompleted: { past = Stats.past; Hyprland.refreshToplevels(); Updates.look() }
    // The fringe grows every ten seconds: 720 strands are the dearest thing here to draw.
    property var past
    property int looks: 0
    Connections { target: Stats; function onPastChanged() { if (++root.looks % 5 === 0) root.past = Stats.past } }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 40 * unit                 // the bar stays in view
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: os; path: "/etc/os-release"; blockLoading: true; printErrors: false }
    FileView { id: kernel; path: "/proc/sys/kernel/osrelease"; blockLoading: true; printErrors: false }
    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: clock; function onDateChanged() { up.reload() } }
    readonly property int minutes: Math.floor(parseFloat(up.text()) / 60) || 0

    readonly property var sky: Weather.now
    readonly property string said: {
        if (!sky) return Weather.place ? "The weather is not here yet. It tries again every minute." : "With a town it says here when the sun goes down.";
        const now = clock.date, [rise, set, next] = [sky.daily.sunrise[0], sky.daily.sunset[0], sky.daily.sunrise[1]].map(s => new Date(s));
        const day = now >= rise && now < set, to = day ? set : now < rise ? rise : next;
        return (day ? "The sun goes down at " : "The sun comes up at ") + Settings.time(to) + ". " + Words.left(to - now, day ? "day" : "night");
    }

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }
    component Under: Rectangle { z: -1; visible: parent.width > 0; anchors { fill: parent; margins: -4 } color: root.c.bg }      // the red hair goes behind the words
    component Head: Item {
        property alias title: title.text
        property alias note: note.text
        property alias room: note.anchors.rightMargin      // for what stands at the right of it
        height: 30
        Dim { id: title; Under {} }
        Dim { id: note; Under {} anchors.right: parent.right; width: Math.min(implicitWidth, parent.width - title.width - 20 - anchors.rightMargin) }
    }
    // Her hair at the edges. One file holds both sides, so that the empty middle costs no memory.
    component Edge: Image { source: root.k.dir + (root.light ? "art/face-day.png" : "art/face.png") }
    // One eye, around its middle. What it looks with is put into it.
    component Layer: Image { property string from; x: -470; y: -330; source: root.k.dir + "art/" + from }
    component Gaze: Item {
        id: eye
        property string lid: "open"
        default property alias iris: iris.data

        Layer { visible: eye.lid !== "shut"; from: "face-ball.png" }
        Item { id: iris; y: -50; visible: eye.lid !== "shut" }
        Layer { visible: eye.lid === "open"; from: "face-lid-open.png" }
        Layer { visible: eye.lid === "half"; from: "face-lid-half.png" }
        Layer { visible: eye.lid === "shut"; from: "face-lid-shut.png" }
    }
    component Disc: Rectangle { property real r; x: -r; y: -r; width: 2 * r; height: width; radius: r; antialiasing: true; color: root.ink }
    // A line in an iris: from this far out, that long.
    component Fibre: Rectangle {
        id: fibre
        property real angle
        property real from
        x: -width / 2; y: -from - height
        antialiasing: true
        color: root.ink
        transform: Rotation { origin { x: fibre.width / 2; y: fibre.from + fibre.height } angle: fibre.angle }
    }

    Item {
        id: page
        y: -40 * root.unit
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            if (!activeFocus) return;        // somebody types
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space) Media.toggle();
            else if (event.key === Qt.Key_Left) month.turn--;
            else if (event.key === Qt.Key_Right) month.turn++;
            else if (event.key === Qt.Key_Home) month.turn = 0;
            else event.accepted = false;
        }
        readonly property real mid: width / 2
        readonly property real low: root.tall ? 1900 : 1112       // the lists
        // A click elsewhere ends the typing.
        MouseArea { anchors.fill: parent; onPressed: page.forceActiveFocus() }

        Edge { visible: !root.tall; x: parent.mid - 1280; sourceClipRect: Qt.rect(0, 0, 240, 1440) }
        Edge { visible: !root.tall; x: parent.mid + 1040; sourceClipRect: Qt.rect(240, 0, 240, 1440) }

        // ---------- the fringe: the newest lock is at the right of each part
        Repeater {
            model: ["cpu", "gpu", "memory"]
            Item {
                id: lock
                required property string modelData
                required property int index
                readonly property real load: [Stats.cpu, Stats.gpu, Stats.memory][index]
                readonly property real heat: [Stats.cpuHeat, Stats.gpuHeat, NaN][index]
                x: root.tall ? page.mid - 600 + 410 * index : page.mid - 1160 + 790 * index; y: 40
                width: root.tall ? 380 : 740
                Shape {
                    id: strands
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillColor: root.c.fg
                        fillRule: ShapePath.WindingFill
                        PathMultiline { paths: root.full ? Red.fringe(lock.width, root.past[lock.modelData], lock.index) : [] }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 204
                    spacing: 14
                    Dim { id: called; anchors.baseline: number.baseline; text: lock.modelData; font.pixelSize: 20 }
                    Brush { id: number; k: root.k; text: isNaN(lock.load) ? "no sensor" : lock.index === 2 ? lock.load.toFixed(1) : Math.round(lock.load) + "%"; font.pixelSize: 52 }
                    Dim { anchors.baseline: number.baseline; visible: text && !isNaN(lock.load); text: lock.index === 2 ? `of ${Math.floor(Stats.memoryAll)} gb` : isNaN(lock.heat) ? "" : Math.round(lock.heat) + "°"; font.pixelSize: 20 }
                }
            }
        }

        // ---------- the eye of the day: one line for each quarter of an hour, from midnight at the top. What is over is heavy
        Gaze {
            x: page.mid - (root.tall ? 0 : 700); y: 660
            lid: root.woken ? "open" : "half"
            Disc { r: 166 }
            Disc { r: 150; color: root.paper }
            Repeater {
                model: root.full ? 96 : 0
                Fibre {
                    required property int index
                    readonly property bool over: index < clock.date.getHours() * 4 + clock.date.getMinutes() / 15
                    readonly property bool day: !!root.sky && index / 4 >= hours(root.sky.daily.sunrise[0]) && index / 4 < hours(root.sky.daily.sunset[0])
                    function hours(text) { const at = new Date(text); return at.getHours() + at.getMinutes() / 60 }
                    angle: 3.75 * index + 1.9
                    from: 96
                    width: over ? 5 : 1.5; height: day ? 46 : 28
                }
            }
            Disc { r: 92 }
            Disc { r: 13; x: -72; y: -76; color: root.paper }
            Mono { k: root.k; anchors.centerIn: parent; text: Settings.time(clock.date); color: root.paper; font { pixelSize: Settings.twelve ? 32 : 46; bold: true; letterSpacing: -1 } }
        }
        Column {
            x: page.mid - (root.tall ? 0 : 700) - width / 2; y: 894
            z: town.open ? 1 : 0
            width: 860
            Brush { k: root.k; anchors.horizontalCenter: parent.horizontalCenter; text: Settings.date(clock.date, "dddd d MMMM"); font.pixelSize: 42 }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 34
                z: 1
                Town {
                    id: town
                    anchors.verticalCenter: parent.verticalCenter
                    t: root.t
                    size: 18
                    width: open ? 440 : named.advanceWidth + 4
                    TextMetrics { id: named; font { family: root.t.fonts.mono; pixelSize: 18 } text: Weather.town || "set a town" }
                }
                Dim {
                    visible: !!root.sky && !town.open
                    anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 18
                    text: root.sky ? ` · ${Weather.name(root.sky.current.weather_code)} ${Math.round(root.sky.current.temperature_2m)}° · wind ${Math.round(root.sky.current.wind_speed_10m)} km/h` : ""
                    TapHandler { onTapped: town.open = true }
                }
            }
            Brush { k: root.k; topPadding: 6; width: 850; anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; lineHeight: 28; lineHeightMode: Text.FixedHeight; text: root.said; Under {} }
            // The next hours, and after them the next days.
            Row {
                topPadding: 10
                anchors.horizontalCenter: parent.horizontalCenter
                Repeater {
                    model: [...Weather.hours, ...Weather.days]
                    Item {
                        id: then
                        required property var modelData
                        required property int index
                        width: 104; height: 54
                        Under {}
                        Rectangle { visible: then.index === Weather.hours.length && then.index > 0; x: 0; y: 4; width: 1; height: 46; color: root.c.muted }
                        Dim { anchors.horizontalCenter: parent.horizontalCenter; text: then.modelData.at; font.pixelSize: 16 }
                        Row {
                            y: 24
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 7
                            Brush { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: Words.sky(then.modelData.code); font.pixelSize: 22 }
                            M { anchors.verticalCenter: parent.verticalCenter; text: then.modelData.warm; font { pixelSize: 18; bold: true } }
                        }
                    }
                }
            }
        }

        // ---------- the red hair
        Hair {
            id: red
            z: -1
            readonly property point to: map.landing
            anchors.fill: parent
            path: root.full && !root.tall ? Red.fall(page.mid - 236, 40, to.x, to.y, 78) : []
        }

        // ---------- between them: the month
        Item {
            x: root.tall ? page.width - 472 : page.mid - 200; y: root.tall ? page.low : 470
            width: 400
            Head { width: parent.width; title: "// " + month.name; note: month.turn ? "home: this month" : "week " + month.week; room: 64 }
            Turn { k: root.k; month: month; anchors.right: parent.right; y: -5 }
            Month { id: month; y: 34; k: root.k; width: parent.width; small: 15 }
            Dim { y: 316; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: month.plan || "← → another month" }
        }

        // ---------- under it the words of the song
        Column {
            visible: Lyrics.here && !root.tall
            x: page.mid - 200; y: 838
            width: 400
            spacing: 10
            Head { width: parent.width; title: "// words" }
            Brush { k: root.k; width: parent.width; height: 72; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 2; lineHeight: 34; lineHeightMode: Text.FixedHeight; text: Lyrics.line || "♪"; font.pixelSize: 28; Under {} }
            Dim { width: parent.width; text: Lyrics.next; font.pixelSize: 16; Under {} }
        }

        // ---------- the eye of the sound: what came out of the speaker in the last five seconds, round the cover
        Item {
            id: song
            readonly property var player: Media.player
            readonly property bool seeks: !!player?.canSeek && player.lengthSupported && player.length > 0
            // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
            readonly property string cover: Media.cover
            readonly property var times: Media.time.split(" / ")
            x: page.mid + (root.tall ? 0 : 700); y: root.tall ? 790 : 0
            Gaze {
                y: 660
                lid: !song.player ? "shut" : Media.playing && root.woken ? "open" : "half"
                Disc { r: 166 }
                Disc { r: 150; color: root.paper }
                Repeater {
                    model: root.full && song.player ? 64 : 0
                    Fibre {
                        required property int index
                        angle: 5.625 * index
                        from: 104
                        width: 7; height: 4 + 42 * Math.sqrt(Media.playing ? Media.wave[index] : 0)
                    }
                }
                Disc { r: 104 }
                ClippingRectangle {
                    visible: art.status === Image.Ready
                    x: -98; y: -98; width: 196; height: 196; radius: 98
                    color: root.ink
                    Image { id: art; anchors.fill: parent; source: song.cover; sourceSize: Qt.size(392, 392); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
                Disc { visible: art.status !== Image.Ready; r: 15; x: -72; y: -80; color: root.paper }
            }
            Column {
                x: -430; y: 894
                width: 860
                Brush { k: root.k; width: Math.min(implicitWidth, 860); elide: Text.ElideRight; maximumLineCount: 1; anchors.horizontalCenter: parent.horizontalCenter; text: song.player ? Notifs.clean(Media.title, 90) : "Nothing is playing."; font.pixelSize: 42 }
                Dim { width: Math.min(implicitWidth, 860); height: 34; verticalAlignment: Text.AlignVCenter; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 18; text: song.player ? [song.player.trackArtist, song.player.trackAlbum].filter(s => s).map(s => Notifs.clean(s, 60)).join(" · ").toLowerCase() || "unknown artist" : "this eye opens when music plays" }
                Item {
                    visible: !!song.player
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 620; height: 34
                    M { anchors.verticalCenter: parent.verticalCenter; text: song.times[0] || "--:--"; font.bold: true }
                    Dim { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: song.times[1] || "--:--" }
                    Rectangle { x: 70; anchors.verticalCenter: parent.verticalCenter; width: 480; height: 1; color: root.c.fg }
                    Rectangle { x: 70; anchors.verticalCenter: parent.verticalCenter; height: 8; color: root.c.fg; width: 480 * (song.player?.lengthSupported && song.player.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0) }
                    MouseArea {
                        x: 70; width: 480; height: parent.height
                        enabled: song.seeks
                        preventStealing: true
                        function go(x) { song.player.position = song.player.length * Math.max(0, Math.min(1, x / width)) }
                        onPressed: event => go(event.x)
                        onPositionChanged: event => go(event.x)
                    }
                }
                Item { width: 1; height: 8 }
                Row {
                    visible: !!song.player
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    Btn { k: root.k; text: "before"; enabled: song.player?.canGoPrevious ?? false; onClicked: song.player.previous() }
                    Btn { k: root.k; on: true; text: "space · " + (Media.playing ? "pause" : "play"); enabled: song.player?.canTogglePlaying ?? false; onClicked: song.player.togglePlaying() }
                    Btn { k: root.k; text: "after"; enabled: song.player?.canGoNext ?? false; onClicked: song.player.next() }
                    // Who can play. One alone has nothing to choose.
                    Item { visible: who.count > 0; width: 20; height: 1 }
                    Repeater {
                        id: who
                        model: Mpris.players.values.length > 1 ? Mpris.players.values.slice(0, 3) : []
                        Btn { required property var modelData; k: root.k; text: Notifs.clean(modelData.identity, 10).toLowerCase(); on: modelData === song.player; onClicked: Media.chosen = modelData.dbusName }
                    }
                }
            }
        }

        // ---------- below: what is left to do
        Item {
            x: 72; y: page.low
            width: 500
            Head { width: parent.width; title: "// to do"; note: Todo.tasks.length ? Todo.tasks.length + " left" : "" }
            Tasks { y: 30; width: 500; k: root.k; home: page }
        }

        // ---------- every workspace with its eye, and the red hair round the window in front
        Item {
            id: map
            readonly property var teams: Windows.teams.slice(0, 9)
            readonly property int count: teams.reduce((n, team) => n + team.windows.length, 0)
            readonly property real side: Math.min(430, (width - 28 * (teams.length - 1)) / Math.max(1, teams.length))
            readonly property real from: (width - teams.length * (side + 28) + 28) / 2
            property var hovered: null       // the window under the pointer
            // Where the red hair arrives: over the window in front, or it hangs free.
            readonly property point landing: {
                const i = teams.findIndex(team => team.windows.includes(Windows.front)), o = Windows.front?.lastIpcObject;
                if (i < 0 || !o?.at) return Qt.point(page.mid - 236, 980);
                const m = Windows.front.monitor, left = (o.at[0] - m.x) * side / (m.width / m.scale);
                return Qt.point(x + from + i * (side + 28) + (left < 90 ? -10 : left - 4), y + 66);      // beside the name, not through it
            }
            visible: !root.tall
            x: 650; y: page.low
            width: page.width - 650 - 590
            Head {
                width: parent.width
                title: "// workspaces"
                note: map.hovered ? Apps.of(map.hovered).name.toLowerCase() + (Apps.title(map.hovered) ? " · " + Apps.title(map.hovered) : "")
                    : !map.count ? "no window is open" : `${map.count} ${map.count === 1 ? "window" : "windows"} · a click goes there`
            }
            Repeater {
                model: map.teams
                Item {
                    id: space
                    required property var modelData
                    required property int index
                    readonly property bool here: index === Windows.current
                    readonly property var monitor: Hyprland.workspaces.values.find(s => Windows.idOf(s) === modelData.id)?.monitor ?? Hyprland.focusedMonitor
                    readonly property real scaled: width / ((monitor?.width ?? 2560) / (monitor?.scale ?? 1))
                    readonly property real tall: (monitor?.height ?? 1440) / (monitor?.scale ?? 1) * scaled
                    x: map.from + index * (map.side + 28); y: 34
                    width: map.side; height: 32 + tall
                    Image { width: 34; height: 20; y: 2; sourceSize: Qt.size(34, 20); source: root.k.dir + `art/bar-${space.here ? "here" : space.modelData.windows.length || over.containsMouse ? "open" : "shut"}${root.light ? "-light" : ""}.svg`; Under {} }
                    M { Under {} x: 44; y: 1; width: Math.min(implicitWidth, parent.width - x - many.width - 8); text: Windows.called(space.modelData); font { pixelSize: 16; bold: space.here } }
                    Dim { id: many; Under {} anchors.right: parent.right; y: 2; text: space.modelData.windows.length || "empty" }
                    Rectangle {
                        y: 30
                        width: parent.width; height: space.tall
                        color: root.c.card
                        border { width: over.containsMouse ? 3 : space.here ? 2 : 1; color: over.containsMouse || space.here ? root.c.fg : root.c.muted }
                        Written { visible: !space.modelData.windows.length; anchors.centerIn: parent; k: root.k; words: "空"; color: root.c.line; font.pixelSize: parent.height * 0.42 }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const s = space.modelData; root.leave(); Windows.enter(s) } }
                        Repeater {
                            // As they lie on the desktop: what floats over what is tiled, fullscreen over both.
                            model: [...space.modelData.windows].reverse().sort((a, b) => space.depth(a) - space.depth(b))
                            Item {
                                id: win
                                required property var modelData
                                readonly property var at: modelData.lastIpcObject
                                visible: !!at.at
                                x: Math.max(6, ((at.at?.[0] ?? 0) - (space.monitor?.x ?? 0)) * space.scaled); y: Math.max(6, ((at.at?.[1] ?? 0) - (space.monitor?.y ?? 0)) * space.scaled)
                                width: Math.max(24, Math.min(space.width - x - 6, (at.size?.[0] ?? 0) * space.scaled - 4)); height: Math.max(20, Math.min(space.tall - y - 6, (at.size?.[1] ?? 0) * space.scaled - 4))
                                Rectangle { anchors.fill: parent; color: root.c.bg; border { width: near.containsMouse ? 3 : 1; color: near.containsMouse ? root.c.fg : root.c.muted } }
                                WindowView { id: still; anchors { fill: parent; margins: 1 } w: win.modelData; capture: root.full && map.count <= 16 }
                                Rectangle { visible: near.containsMouse; anchors.fill: parent; color: "transparent"; border { width: 3; color: root.c.fg } }
                                Rectangle { visible: still.hasContent; width: 32; height: 32; anchors { left: parent.left; bottom: parent.bottom } color: root.c.bg }
                                Emblem { k: root.k; w: win.modelData; paper: root.light; width: Math.min(still.hasContent ? 26 : 60, 0.7 * win.height, 0.7 * win.width); height: width
                                    x: still.hasContent ? 3 : (win.width - width) / 2; y: still.hasContent ? win.height - height - 3 : (win.height - height) / 2 }
                                Hair { visible: win.modelData === Windows.front; path: visible ? Red.loop(-4, -4, win.width + 4, win.height + 4, 2.5, 5, null) : [] }
                                MouseArea { id: near; anchors.fill: parent; hoverEnabled: true
                                    onContainsMouseChanged: if (containsMouse) map.hovered = win.modelData; else if (map.hovered === win.modelData) map.hovered = null
                                    onClicked: { const to = win.modelData; root.leave(); Windows.go(to) } }
                            }
                        }
                    }
                    function depth(w) { return w.lastIpcObject.fullscreen ? 2 : w.lastIpcObject.floating ? 1 : 0 }
                }
            }
        }

        // ---------- the machine in words
        Item {
            visible: !root.tall
            x: page.width - 72 - 440; y: page.low
            width: 440
            Head { width: parent.width; title: "// machine"; note: (/^PRETTY_NAME="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux").toLowerCase() }
            Column {
                y: 32
                Repeater {
                    model: [
                        ["disk", Stats.diskAll ? `${Math.round(Stats.disk)} of ${Math.round(Stats.diskAll)} gb` : "--"],
                        ["network", Net.online ? `↓ ${Net.rate} mb/s` : "offline"],
                        ["vpn", Vpn.state === "connected" ? Vpn.place : Vpn.state === "disconnected" ? "off" : Vpn.state || "none"],
                        ["kernel", kernel.text().trim()],
                        ["awake for", (root.minutes >= 1440 ? Math.floor(root.minutes / 1440) + " d " : "") + (root.minutes >= 60 ? Math.floor(root.minutes / 60) % 24 + " h " : "") + root.minutes % 60 + " min"],
                        ...Updates.here ? [["updates", Updates.busy ? "looking" : Updates.state === "failed" ? "could not look" : Updates.state ? Updates.list.length || "none" : "not looked yet"]] : [],
                        ["sound", !Audio.speaker ? "no speaker" : Audio.muted ? "muted" : Audio.volume + "%"]]
                    Item {
                        id: line
                        required property var modelData
                        width: 440; height: 37
                        Dim { anchors.verticalCenter: parent.verticalCenter; text: line.modelData[0]; font.pixelSize: 16 }
                        M { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 320); text: line.modelData[1]; font { pixelSize: 16; bold: true } }
                    }
                }
            }
        }
    }
}
