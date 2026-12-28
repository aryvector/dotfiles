import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.core
import qs.services
import "cut.js" as Shapes

// "settings": what is changed from day to day. A window at the right, over it a picture that one stroke cuts off, then the pages, the song
// and the power. Super+X or its mark in the bar opens it; Esc or a click elsewhere closes it. What is behind a line opens in a window
// beside it. It also stands there, not in use, while the launcher is open.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    readonly property var pages: ["quick", "sound", "system", "look", "timer", "days"]
    property int page: ({ updates: 2, network: 2, bluetooth: 2, scene: 3 })[Busy.part] ?? 0
    function turn(by) { page = (page + by + pages.length) % pages.length }
    readonly property string own: t.dir.split("/").slice(-2)[0]      // the name of this folder, and of the one with its pictures
    property string drawer: ""           // network, bluetooth, sound or updates
    property real drawerY: 0
    property string up                   // since when the computer runs
    property real openedAt: Date.now()

    // The launcher has the keys then. What opens a window or asks something needs them, so it closes the launcher first.
    readonly property bool guest: Busy.sheet !== "config"
    // In the place of the launcher it asks for the keys when that one is off the screen: the end of its grab would end this
    // one too. And it comes anew, because Hyprland gives the keys to a window that comes, wherever the pointer is.
    property bool keyed: Busy.sheet === "config"
    onGuestChanged: { Busy.guest = guest ? root : null; if (guest) keyed = false; else gone.start() }
    Timer { id: gone; interval: 50; onTriggered: if (!root.guest) { root.visible = false; root.keyed = true; root.visible = true } }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }

    readonly property var behind: ({ ethernet: "network", wifi: "network", vpn: "network", bluetooth: "bluetooth" })
    readonly property var words: ({ ethernet: "cable", wifi: "wi-fi", bluetooth: "bluetooth", vpn: "vpn", quiet: "quiet", night: "night", light: "day look", awake: "awake" })
    readonly property var signs: ({ ethernet: "wire", wifi: "net", bluetooth: "bt", vpn: "shield", quiet: "quiet", night: "moon", light: "sun", awake: "lock" })
    // The six keys. The cable has one where there is no wi-fi, the look where one of the others is missing.
    readonly property var six: ["wifi", "ethernet", "bluetooth", "quiet", "vpn", "night", "awake", "light"].map(name => Switches.here.find(s => s.name === name)).filter((s, i, all) => s && !(s.name === "ethernet" && all[0])).slice(0, 6)

    function more(name, item) {
        if (guest) Busy.toggle("config");
        drawerY = item.mapToItem(sheet, 0, 0).y;
        drawer = drawer === name ? "" : name;
    }
    function leave() { if (Busy.beside) Command.done(); else if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    function all() { leave(); Settings.show() }
    Component.onCompleted: {
        if (guest) Busy.guest = root;
        Updates.look();
        Brightness.look();
        const wanted = Busy.part === "updates" && !Updates.list.length ? "" : Busy.part;
        if (!guest && ["updates", "network", "bluetooth"].includes(wanted)) Qt.callLater(() => more(wanted, book));
    }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: 42 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: keyed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "aryshell-panel"
    mask: guest ? column : null
    Region { id: column; x: Math.floor(frame.x * root.unit); y: Math.floor(frame.y * root.unit); width: Math.ceil(frame.width * root.unit); height: Math.ceil(frame.height * root.unit) }
    HyprlandFocusGrab { active: root.keyed; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Process {
        running: true
        command: ["cut", "-d.", "-f1", "/proc/uptime"]
        stdout: StdioCollector { onStreamFinished: { const h = Math.floor(text / 3600); root.up = "up " + (h > 23 ? `${Math.floor(h / 24)} d ${h % 24} h` : h ? h + " h" : Math.floor(text / 60) + " min") } }
    }

    Item {
        id: sheet
        width: root.wide
        height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (Switches.ask) {
                if (event.key === Qt.Key_Y) Switches.answer(true);
                else if (event.key === Qt.Key_Escape || event.key === Qt.Key_N) Switches.answer(false);
            } else if (event.key === Qt.Key_Escape) root.drawer ? root.drawer = "" : root.leave();
            else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) root.turn(event.key === Qt.Key_Left ? -1 : 1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) Audio.step(event.key === Qt.Key_Up ? 5 : -5);
            else if (event.key === Qt.Key_Space) Pomodoro.toggle();
            else if (event.key === Qt.Key_R) Pomodoro.reset();
            else if (event.key === Qt.Key_U && Updates.list.length) Updates.install();
            else event.accepted = false;
        }

        Win {
            id: frame
            t: root.t; c: root.c
            active: !root.guest
            lively: Look.motion === "full" && !Busy.on
            title: "settings"
            sign: "gear"
            x: root.wide - 614; y: root.high - 42 - 24 - height
            width: 600; height: 1032
            buttons: [["max", root.all], ["close", root.leave]]
            onMenu: root.all()
            MouseArea { parent: frame; z: -1; anchors.fill: parent }      // a click beside a button is not a click elsewhere

            // ---- the picture, and the stroke that ends it
            Photo {
                width: 592; height: 272
                path: "M0 0H570L592 22V191L0 272Z"
                source: root.visible ? Themes.pictures + "inari/pieces/leap.jpg" : ""
                Rectangle { z: -1; anchors.fill: parent; visible: parent.status !== Image.Ready; color: root.c.ghost }
            }
            Slash { x1: -16; y1: 274; x2: 608; y2: 189; thick: 8 }

            // ---- the names of the pages
            Row {
                x: 16; y: 292
                spacing: -4
                Repeater {
                    model: root.pages
                    Slab {
                        id: tab
                        required property string modelData
                        required property int index
                        readonly property bool on: index === root.page
                        width: Math.ceil(called.implicitWidth) + 36; height: 44
                        lean: 13; lit: on
                        fill: on ? root.c.lit : over.containsMouse ? root.c.ghost : "transparent"
                        Say { id: called; t: root.t; size: 24; anchors.centerIn: parent; text: tab.modelData; color: tab.on ? root.c.litFg : over.containsMouse ? root.c.fg : root.c.muted }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.page = tab.index; onWheel: event => root.turn(event.angleDelta.y > 0 ? -1 : 1) }
                    }
                }
            }
            Item { id: book; x: 30; y: 352; width: 532; height: 508 }

            Item {      // the six switches, how loud and how bright, and the song
                visible: root.page === 0
                anchors.fill: book
                Repeater {
                    model: root.six
                    Tile {
                        id: key
                        required property var modelData
                        required property int index
                        t: root.t; c: root.c
                        on: modelData.on
                        sign: modelData.name === "quiet" && !on ? "bell" : root.signs[modelData.name]
                        text: Switches.pressed === modelData ? "…" : modelData.name === "wifi" && on && modelData.detail !== "not connected" ? modelData.detail : root.words[modelData.name]
                        x: index % 3 * 181; y: 4 + Math.floor(index / 3) * 130
                        width: 170; height: 118
                        onClicked: Switches.press(modelData.name)
                        onMore: root.behind[modelData.name] ? root.more(root.behind[modelData.name], key) : Switches.press(modelData.name)
                    }
                }
                component Slide: Item {
                    id: slide
                    property string sign
                    property string says
                    property alias value: track.value
                    property alias dim: track.dim
                    signal moved(real value)
                    signal named
                    width: book.width; height: 60
                    Sign { x: 6; anchors.verticalCenter: parent.verticalCenter; size: 34; name: slide.sign; ink: root.c.fg; hole: root.c.bg; MouseArea { anchors { fill: parent; margins: -8 } onClicked: slide.named() } }
                    Track { id: track; t: root.t; c: root.c; x: 56; y: 2; width: 392; onMoved: v => slide.moved(v) }
                    Say { t: root.t; size: 27; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: slide.says; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: slide.named() } }
                }
                Slide { y: 268; sign: Audio.muted ? "mute" : "vol"; says: Audio.muted ? "off" : Audio.volume; dim: Audio.muted; value: Audio.volume / 100; onNamed: Audio.mute(); onMoved: v => { const audio = Audio.speaker?.audio; if (audio) { audio.volume = v; audio.muted = false } } }
                Slide { visible: Brightness.here; y: 330; sign: "sun"; says: Math.round(100 * Brightness.value); value: Brightness.value; onMoved: v => Brightness.put(v) }
                Sign { visible: !Brightness.here && dark.text; x: 6; y: 343; size: 34; name: "sun"; ink: root.c.muted; hole: root.c.bg }
                Say { id: dark; visible: !Brightness.here; t: root.t; x: 74; y: 344; width: book.width - x; text: Switches.tools.includes("ddcutil") ? "light: " + Brightness.note : ""; color: root.c.muted }
                Song { y: 400 }
            }
            component Song: Item {
                width: book.width; height: 104
                Item {
                    width: 88; height: 88
                    Sign { visible: cover.status !== Image.Ready; x: 6; y: 20; size: 40; name: "tape"; ink: root.c.fg; hole: root.c.bg }
                    Photo { id: cover; width: 88; height: 88; path: "M16 0H88L72 88H0Z"; source: Media.cover }
                }
                readonly property int from: cover.status === Image.Ready ? 106 : 74
                Big { t: root.t; x: parent.from; y: -4; width: keys.x - x - 8; size: 42; text: Media.player ? Media.title : "no song"; color: root.c.hot }
                Say { t: root.t; x: parent.from; y: 46; width: keys.x - x - 8; text: Media.player ? Media.artist : "start a player"; color: root.c.fg }
                Row {
                    id: keys
                    x: parent.width - width + 8; y: 14
                    Repeater {
                        model: [["prev", Media.canPrevious, () => Media.previous()], [Media.playing ? "pause" : "play", !!Media.player, () => Media.toggle()], ["next", Media.canNext, () => Media.next()]]
                        MouseArea {
                            id: knob
                            required property var modelData
                            width: 50; height: 54
                            enabled: modelData[1]
                            opacity: enabled ? 1 : 0.45
                            hoverEnabled: true
                            onClicked: modelData[2]()
                            Slab { visible: knob.containsMouse; anchors.fill: parent; lean: 12; fill: root.c.ghost }
                            Sign { anchors.centerIn: parent; name: knob.modelData[0]; size: 26; ink: root.c.fg }
                        }
                    }
                }
                Seek { c: root.c; y: 90; width: parent.width }
            }
            Item {      // the song, and how loud everything is
                visible: root.page === 1
                anchors.fill: book
                Song { y: 4 }
                Head { id: loud; y: 116; t: root.t; c: root.c; text: "loudness"; more: Audio.name(Audio.speaker).toLowerCase() || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("sound", loud) }
                Loud { y: 176; node: Audio.speaker; label: "sound" }
                Loud { y: 234; node: Audio.microphone; label: "mic" }
                Say { visible: !Audio.programs.length; t: root.t; y: 306; text: "no program plays"; color: root.c.muted }
                ListView {
                    y: 296; width: parent.width; height: 212
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Loud { required property var modelData; node: modelData; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() }
                }
            }
            // How loud one thing is. A click on its name mutes it.
            component Loud: Item {
                id: noise
                required property var node
                property string label
                readonly property var audio: node?.audio ?? null
                readonly property bool muted: audio?.muted ?? true
                visible: !!node
                width: book.width; height: 56
                PwObjectTracker { objects: noise.node ? [noise.node] : [] }
                Slab { visible: name.containsMouse; x: -12; y: 4; width: 156; height: 48; lean: 12; fill: root.c.ghost }
                Say { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: 130; text: noise.label; color: root.c.fg }
                MouseArea { id: name; width: 140; height: parent.height; hoverEnabled: true; onClicked: if (noise.audio) noise.audio.muted = !noise.muted }
                Track { t: root.t; c: root.c; x: 132; width: 316; value: noise.audio?.volume ?? 0; dim: noise.muted; onMoved: v => { if (noise.audio) { noise.audio.volume = v; noise.audio.muted = false } } }
                Say { t: root.t; size: 27; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: noise.muted ? "off" : Math.round(100 * (noise.audio?.volume ?? 0)); color: noise.muted ? root.c.muted : root.c.fg }
            }
            Column {      // the network, the updates and how fast the machine runs
                visible: root.page === 2
                x: book.x; y: book.y; width: book.width
                Head { t: root.t; c: root.c; text: "network"; more: Net.online ? `down ${Net.rate}${Net.up ? ", up " + Net.up : ""} mb/s` : "offline" }
                Repeater {
                    model: Switches.here.filter(s => root.behind[s.name])
                    Line {
                        id: line
                        required property var modelData
                        t: root.t; c: root.c
                        height: 52
                        name: root.words[modelData.name]
                        detail: Switches.pressed === modelData ? "…" : modelData.name === "vpn" && modelData.on ? Vpn.place || "on" : modelData.detail
                        on: modelData.on
                        opens: true
                        onClicked: Switches.press(modelData.name)
                        onMore: root.more(root.behind[modelData.name], line)
                    }
                }
                Item { width: 1; height: 10 }
                Head { t: root.t; c: root.c; text: "machine"; more: root.up }
                Line {
                    id: news
                    visible: Updates.here
                    t: root.t; c: root.c
                    height: 52
                    switches: false
                    name: "updates"
                    detail: Updates.busy ? "checking" : Updates.state === "failed" ? "could not check" : Updates.list.length ? Updates.list.length + " wait" : Updates.state ? "all up to date" : ""
                    opens: Updates.list.length > 0
                    onClicked: if (opens) root.more("updates", news)
                    onMore: root.more("updates", news)
                }
                Item { width: 1; height: 8 }
                Row {
                    spacing: 0
                    Repeater { model: Switches.profiles; Press { required property var modelData; t: root.t; c: root.c; size: 24; height: 50; width: Math.floor(book.width / Switches.profiles.length); text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) } }
                }
            }
            Item {      // the picture and the look
                visible: root.page === 3
                anchors.fill: book
                Head { t: root.t; c: root.c; text: "picture"; more: thumbs.all.length > 1 ? `${thumbs.all.indexOf(thumbs.hung) + 1} of ${thumbs.all.length}` : "" }
                FolderListModel { id: folder; folder: Themes.pictures + root.own; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"] }
                Repeater {
                    id: thumbs
                    readonly property string hung: Choice.data.wallpaper[root.own] ?? root.t.picture
                    readonly property var all: folder.status !== FolderListModel.Ready ? [] : Look.walls(Array.from({ length: folder.count }, (_, i) => folder.get(i, "fileName")))
                    readonly property int at: model.indexOf(hung)
                    model: root.page === 3 ? Look.six(all, hung) : []
                    Item {
                        id: thumb
                        required property string modelData
                        required property int index
                        readonly property bool on: index === thumbs.at
                        x: index % 3 * 181; y: 70 + Math.floor(index / 3) * 126
                        width: 170; height: 114
                        Glow { visible: thumb.on; anchors { fill: parent; margins: 4 } }
                        Photo { anchors.fill: parent; path: Shapes.sheet(170, 114, 18); source: Themes.pictures + root.own + "/" + encodeURIComponent(thumb.modelData) }
                        Sheet { anchors.fill: parent; cut: 18; ink: thumb.on ? root.c.rim : look.containsMouse ? root.c.acc : root.c.line; thick: thumb.on ? 4 : 2 }
                        MouseArea { id: look; anchors.fill: parent; hoverEnabled: true; onClicked: Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { [root.own]: thumb.modelData }) }) }
                    }
                }
                Head { y: 334; t: root.t; c: root.c; text: "look"; more: Choice.data.sun ? "it follows the sun" : Look.light ? "pale sheets" : "black sheets" }
                Row {
                    y: 404
                    spacing: 0
                    Repeater {
                        model: ["dark", "light", "by the sun"]
                        Press { required property string modelData; required property int index; t: root.t; c: root.c; width: [160, 160, 212][index]; text: modelData; on: index === (Choice.data.sun ? 2 : Look.light ? 1 : 0)
                            onClicked: Choice.set(index === 2 ? { look: Sun.up ? "light" : "dark", sun: true } : { look: index ? "light" : "dark", sun: false }) }
                    }
                }
            }
            Item {      // time for one thing
                visible: root.page === 4
                anchors.fill: book
                Head { t: root.t; c: root.c; text: Pomodoro.name; more: Pomodoro.today + " today" }
                Big { t: root.t; y: 74; width: parent.width; size: 140; horizontalAlignment: Text.AlignHCenter; text: Pomodoro.time; color: root.c.fg }
                Level { c: root.c; high: false; star: Pomodoro.begun; y: 268; width: parent.width; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }
                Say { t: root.t; y: 300; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Pomodoro.task?.what ?? Pomodoro.about; color: root.c.muted }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 364
                    spacing: 4
                    Press { t: root.t; c: root.c; width: 190; main: true; sign: Pomodoro.running ? "pause" : "play"; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: Pomodoro.toggle() }
                    Press { visible: Pomodoro.begun; t: root.t; c: root.c; width: 190; sign: "again"; text: "reset"; onClicked: Pomodoro.reset() }
                }
                Say { t: root.t; size: 24; y: 446; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "space starts it, r resets"; color: root.c.muted }
            }
            Item {      // the month, and what is to do
                visible: root.page === 5
                anchors.fill: book
                Big { t: root.t; size: 38; y: 0; width: 400; text: month.name; color: root.c.hot; MouseArea { anchors.fill: parent; onClicked: month.turn = 0 } }
                Repeater { model: [-1, 1]; Press { required property int modelData; t: root.t; c: root.c; x: modelData < 0 ? 428 : 480; width: 56; height: 44; sign: modelData < 0 ? "left" : "right"; onClicked: month.turn += modelData } }
                Month { id: month; t: root.t; c: root.c; x: -6; y: 52; width: 544; row: 43 }
                Rectangle { y: 360; width: parent.width; height: 2; color: root.c.line }
                Say { visible: !Todo.tasks.length; t: root.t; y: 376; text: "nothing to do"; color: root.c.muted }
                Repeater {
                    model: Todo.tasks.slice(0, 3)
                    Item {
                        id: task
                        required property var modelData
                        required property int index
                        readonly property bool late: Todo.late(modelData)
                        readonly property bool soon: late || !!modelData.when && modelData.when.toDateString() === new Date().toDateString()
                        y: 366 + 47 * index; width: book.width; height: 47
                        Slab { visible: over.containsMouse; anchors { fill: parent; leftMargin: -12; rightMargin: -12 } lean: 12; fill: root.c.ghost }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Busy.toggle("dashboard", "plan") }
                        Check { c: root.c; anchors.verticalCenter: parent.verticalCenter; on: tick.containsMouse; MouseArea { id: tick; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: Todo.tick(task.modelData) } }
                        Say { id: due; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: !task.modelData.when ? "" : task.soon && task.modelData.time ? Settings.time(task.modelData.when) : task.soon ? task.late ? "late" : "today" : Settings.date(task.modelData.when, task.modelData.when - new Date() < 6 * 86400000 ? "ddd" : "d MMM").toLowerCase(); color: task.soon ? root.c.acc : root.c.muted }
                        Say { t: root.t; x: 46; anchors.verticalCenter: parent.verticalCenter; width: due.x - x - 14; text: task.modelData.what; color: root.c.fg }
                    }
                }
            }

            // ---- the power
            Repeater {
                model: [["lock", "lock", () => { root.leave(); Switches.lock() }], ["moon", "sleep", () => Switches.question("suspend")], ["again", "restart", () => Switches.question("reboot")], ["off", "off", () => Switches.question("poweroff")]]
                MouseArea {
                    id: power
                    required property var modelData
                    required property int index
                    x: 40 + 131 * index; y: 868; width: 118; height: 58
                    hoverEnabled: true
                    onClicked: modelData[2]()
                    onContainsMouseChanged: if (containsMouse) foot.what = modelData[1]; else if (foot.what === modelData[1]) foot.what = ""
                    Slab { visible: power.containsMouse; anchors.fill: parent; lean: 14; fill: root.c.lit }
                    Sign { anchors.centerIn: parent; size: 40; name: power.modelData[0]; ink: power.containsMouse ? root.c.litFg : root.c.fg; hole: power.containsMouse ? root.c.lit : root.c.bg; spot: power.containsMouse ? root.c.onLit : root.c.red }
                }
            }
            Say { id: foot; property string what; t: root.t; size: 23; x: 40; y: 934; width: every.parent.x - x - 16; text: what || Switches.said || month.plan || `${root.up}, ${Notifs.unread || "none"} unread`; color: what || Switches.said ? root.c.fg : root.c.muted }
            Say { t: root.t; size: 23; x: 562 - width; y: 934; text: "all settings"; font.underline: true; color: every.containsMouse ? root.c.hot : root.c.acc; MouseArea { id: every; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: root.all() } }
        }

        // ---- what is behind a line
        Win {
            visible: root.drawer
            t: root.t; c: root.c
            active: true
            lively: Look.motion === "full" && !Busy.on
            title: root.drawer
            buttons: [["close", () => root.drawer = ""]]
            x: frame.x - width - 30
            y: Math.max(20, Math.min(root.high - 150 - height, root.drawerY - 40))
            width: 640; height: (inside.item?.height ?? 0) + 92
            MouseArea { anchors.fill: parent }
            Loader { id: inside; active: root.drawer; x: 24; y: 14; width: 584; sourceComponent: Behind { t: root.t; c: root.c; what: root.drawer; width: 584; most: 1000 } }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Question { t: root.t; c: root.c; x: frame.x - width - 30; y: root.high - 150 - height }      // above the mask in the bar
    }
}
