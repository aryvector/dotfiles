import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// "settings": what is changed from day to day. Coloured cards, sliders that burn, the month and what is to do. Super+X or its mark
// in the bar opens it; Esc or a click elsewhere closes it. What is behind a line opens in a window beside it. It also stands at the
// right, asleep, while the launcher burns at the left.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    readonly property var pages: ["quick", "sound", "system", "look", "timer"]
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
    readonly property var signs: ({ ethernet: "wire", wifi: "net", bluetooth: "bt", vpn: "shield", quiet: "bell", night: "moon", light: "sun", awake: "eye" })
    readonly property var tints: ({ ethernet: 0, wifi: 0, bluetooth: 1, vpn: 4, quiet: 2, night: 3, light: 4, awake: 5 })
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
    margins.bottom: 64 * unit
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
            size: 50; seed: 9
            x: root.wide - 573; y: 95
            width: 506; height: 1240
            buttons: [["max", root.all], ["close", root.leave]]
            onMenu: root.all()
            MouseArea { parent: frame; z: -1; anchors.fill: parent }      // a click beside a button is not a click elsewhere

            // ---- the names of the pages
            Row {
                x: 8; y: 12
                spacing: 3
                Repeater {
                    model: root.pages
                    Item {
                        id: tab
                        required property string modelData
                        required property int index
                        readonly property bool on: index === root.page
                        width: called.implicitWidth + 24; height: 48
                        Sheet { visible: tab.on || over.containsMouse; anchors.fill: parent; fill: tab.on ? root.c.lit : root.c.ghost; seed: 7 }
                        Say { id: called; t: root.t; size: 24; anchors.centerIn: parent; text: tab.modelData; color: tab.on ? root.c.litFg : root.c.fg }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.page = tab.index; onWheel: event => root.turn(event.angleDelta.y > 0 ? -1 : 1) }
                    }
                }
            }
            Item { id: book; x: 20; y: 78; width: 450; height: 398 }

            Item {      // the six switches, how loud and how bright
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
                        sign: modelData.name === "quiet" && on ? "bell" : root.signs[modelData.name]
                        text: Switches.pressed === modelData ? "…" : root.words[modelData.name]
                        tint: root.t.tints[root.tints[modelData.name]]
                        turn: [-0.8, 0.6, -0.4, 0.7, -0.6, 0.5][index]
                        x: index % 3 * 154; y: Math.floor(index / 3) * 126
                        width: 142; height: 114
                        onClicked: Switches.press(modelData.name)
                        onMore: root.behind[modelData.name] ? root.more(root.behind[modelData.name], key) : Switches.press(modelData.name)
                    }
                }
                component Slide: Item {
                    id: slide
                    property string name
                    property string says
                    property alias value: track.value
                    property alias dim: track.dim
                    signal moved(real value)
                    signal named
                    width: 450; height: 62
                    Say { t: root.t; y: 20; text: slide.name; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: slide.named() } }
                    Track { id: track; t: root.t; c: root.c; x: 72; width: 310; onMoved: v => slide.moved(v) }
                    Big { t: root.t; size: 26; anchors.right: parent.right; y: 20; text: slide.says; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: slide.named() } }
                }
                Slide { y: 260; name: "sound"; says: Audio.muted ? "off" : Audio.volume; dim: Audio.muted; value: Audio.volume / 100; onNamed: Audio.mute(); onMoved: v => { const audio = Audio.speaker?.audio; if (audio) { audio.volume = v; audio.muted = false } } }
                Slide { visible: Brightness.here; y: 324; name: "light"; says: Math.round(100 * Brightness.value); value: Brightness.value; onMoved: v => Brightness.put(v) }
                Say { visible: !Brightness.here; t: root.t; y: 344; width: 450; text: Switches.tools.includes("ddcutil") ? "light: " + Brightness.note : ""; color: root.c.muted }
            }
            Item {      // the song, and how loud everything is
                visible: root.page === 1
                anchors.fill: book
                Sheet { width: 96; height: 96; seed: 14; fill: root.c.ghost }
                Sign { visible: cover.status !== Image.Ready; x: 24; y: 24; size: 48; name: "tape"; ink: root.c.acc }
                Image { id: cover; x: 3; y: 3; width: 90; height: 90; source: Media.cover; sourceSize: Qt.size(180, 180); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Say { t: root.t; x: 114; width: 336; text: Media.player ? Media.title : "no song"; color: root.c.fg }
                Say { t: root.t; size: 24; x: 114; y: 52; width: 160; text: Media.player ? Media.artist : "start a player"; color: root.c.muted }
                Row {
                    x: 282; y: 46
                    spacing: 6
                    Press { t: root.t; c: root.c; width: 52; height: 50; sign: "prev"; usable: Media.canPrevious; onClicked: Media.previous() }
                    Press { t: root.t; c: root.c; width: 52; height: 50; sign: Media.playing ? "pause" : "play"; usable: !!Media.player; onClicked: Media.toggle() }
                    Press { t: root.t; c: root.c; width: 52; height: 50; sign: "next"; usable: Media.canNext; onClicked: Media.next() }
                }
                Seek { c: root.c; y: 110; width: parent.width }
                Head { id: loud; y: 126; t: root.t; c: root.c; text: "loudness"; more: Audio.name(Audio.speaker).toLowerCase() || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("sound", loud) }
                Loud { y: 184; t: root.t; c: root.c; node: Audio.speaker; label: "sound" }
                Loud { y: 236; t: root.t; c: root.c; node: Audio.microphone; label: "mic" }
                Say { visible: !Audio.programs.length; t: root.t; y: 306; text: "no program plays"; color: root.c.muted }
                ListView {
                    y: 290; width: parent.width; height: 108
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Loud { required property var modelData; width: ListView.view.width; t: root.t; c: root.c; node: modelData; side: 150; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() }
                }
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
                        height: 45
                        name: root.words[modelData.name]
                        detail: Switches.pressed === modelData ? "…" : modelData.name === "vpn" && modelData.on ? Vpn.place || "on" : modelData.detail
                        on: modelData.on
                        opens: true
                        onClicked: Switches.press(modelData.name)
                        onMore: root.more(root.behind[modelData.name], line)
                    }
                }
                Head { t: root.t; c: root.c; text: "machine"; more: root.up }
                Line {
                    id: news
                    visible: Updates.here
                    t: root.t; c: root.c
                    height: 45
                    switches: false
                    name: "updates"
                    detail: Updates.busy ? "checking" : Updates.state === "failed" ? "could not check" : Updates.list.length ? Updates.list.length + " wait" : Updates.state ? "all up to date" : ""
                    opens: Updates.list.length > 0
                    onClicked: if (opens) root.more("updates", news)
                    onMore: root.more("updates", news)
                }
                Row {
                    spacing: 8
                    Repeater { model: Switches.profiles; Press { required property var modelData; t: root.t; c: root.c; size: 24; height: 46; width: Math.floor((450 - 8 * (Switches.profiles.length - 1)) / Switches.profiles.length); text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) } }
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
                        x: index % 3 * 154; y: 64 + Math.floor(index / 3) * 94
                        width: 142; height: 84
                        Sheet { anchors.fill: parent; seed: 30 + thumb.index; fill: thumb.index === thumbs.at ? root.c.tab : look.containsMouse ? root.c.acc : root.c.line; ink: root.c.ink; thick: thumb.index === thumbs.at && root.c.steps ? 4 : 0 }
                        Image { anchors { fill: parent; margins: thumb.index === thumbs.at ? 7 : 3 } source: Themes.pictures + root.own + "/" + encodeURIComponent(thumb.modelData); sourceSize: Qt.size(284, 168); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        MouseArea { id: look; anchors.fill: parent; hoverEnabled: true; onClicked: Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { [root.own]: thumb.modelData }) }) }
                    }
                }
                Head { y: 256; t: root.t; c: root.c; text: "look"; more: Choice.data.sun ? "it follows the sun" : Look.light ? "pale windows" : "black windows" }
                Row {
                    y: 326
                    spacing: 8
                    Repeater {
                        model: ["dark", "light", "by the sun"]
                        Press { required property string modelData; required property int index; t: root.t; c: root.c; width: [128, 128, 178][index]; text: modelData; on: index === (Choice.data.sun ? 2 : Look.light ? 1 : 0)
                            onClicked: Choice.set(index === 2 ? { look: Sun.up ? "light" : "dark", sun: true } : { look: index ? "light" : "dark", sun: false }) }
                    }
                }
            }
            Item {      // time for one thing
                visible: root.page === 4
                anchors.fill: book
                Head { t: root.t; c: root.c; text: Pomodoro.name; more: Pomodoro.today + " today" }
                Big { t: root.t; y: 62; width: parent.width; size: 92; horizontalAlignment: Text.AlignHCenter; text: Pomodoro.time; color: root.c.fg }
                Level { c: root.c; high: false; y: 206; width: parent.width; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }
                Say { t: root.t; y: 232; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Pomodoro.task?.what ?? Pomodoro.about; color: root.c.muted }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 288
                    spacing: 12
                    Press { t: root.t; c: root.c; width: 180; main: true; sign: Pomodoro.running ? "pause" : "play"; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: Pomodoro.toggle() }
                    Press { visible: Pomodoro.begun; t: root.t; c: root.c; width: 180; sign: "again"; text: "reset"; onClicked: Pomodoro.reset() }
                }
                Say { t: root.t; size: 22; y: 358; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "space starts it, r resets"; color: root.c.muted }
            }

            // ---- the month
            Big { t: root.t; size: 32; x: 20; y: 486; width: 340; text: month.name; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: month.turn = 0 } }
            Repeater { model: [-1, 1]; Press { required property int modelData; t: root.t; c: root.c; x: modelData < 0 ? 374 : 426; y: 484; width: 44; height: 44; sign: modelData < 0 ? "left" : "right"; onClicked: month.turn += modelData } }
            Month { id: month; t: root.t; c: root.c; x: 14; y: 534; width: 462 }

            // ---- what is to do
            Sheet { x: 20; y: 882; width: 450; height: 4; off: 0.8; seed: 2; fill: root.c.line }
            Say { visible: !Todo.tasks.length; t: root.t; x: 20; y: 900; text: "nothing to do"; color: root.c.muted }
            Repeater {
                model: Todo.tasks.slice(0, 3)
                Item {
                    id: task
                    required property var modelData
                    required property int index
                    readonly property bool late: Todo.late(modelData)
                    readonly property bool soon: late || !!modelData.when && modelData.when.toDateString() === new Date().toDateString()
                    x: 10; y: 892 + 48 * index; width: 470; height: 48
                    Sheet { visible: over.containsMouse; anchors.fill: parent; fill: root.c.ghost; seed: 4 }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Busy.toggle("dashboard", "plan") }
                    Check { c: root.c; x: 8; anchors.verticalCenter: parent.verticalCenter; on: tick.containsMouse; MouseArea { id: tick; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: Todo.tick(task.modelData) } }
                    Say { id: due; t: root.t; size: 25; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: !task.modelData.when ? "" : task.soon && task.modelData.time ? Settings.time(task.modelData.when) : task.soon ? task.late ? "late" : "today" : Settings.date(task.modelData.when, task.modelData.when - new Date() < 6 * 86400000 ? "ddd" : "d MMM").toLowerCase(); color: task.soon ? root.c.hot : root.c.muted }
                    Say { t: root.t; size: 25; x: 54; anchors.verticalCenter: parent.verticalCenter; width: due.x - x - 14; text: task.modelData.what; color: root.c.fg }
                }
            }

            // ---- the power
            Repeater {
                model: [["lock", "lock", () => { root.leave(); Switches.lock() }], ["moon", "sleep", () => Switches.question("suspend")], ["off", "off", () => Switches.question("poweroff")]]
                Press { required property var modelData; required property int index; t: root.t; c: root.c; x: 20 + 154 * index; y: 1052; width: 142; height: 64; size: 25; sign: modelData[0]; text: modelData[1]; onClicked: modelData[2]() }
            }
            Say { t: root.t; size: 22; x: 20; y: 1128; width: 300; text: Switches.said || month.plan || `${root.up}, ${Notifs.unread || "none"} unread`; color: Switches.said ? root.c.fg : root.c.muted }
            Say { t: root.t; size: 22; anchors { right: parent.right; rightMargin: 20 } y: 1128; text: "all settings"; font.underline: true; color: every.containsMouse ? root.c.hot : root.c.acc; MouseArea { id: every; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: root.all() } }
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
            y: Math.max(72, Math.min(root.high - 100 - height, root.drawerY - 40))
            width: 620; height: (inside.item?.height ?? 0) + 100
            MouseArea { anchors.fill: parent }
            Loader { id: inside; active: root.drawer; x: 20; y: 14; width: 564; sourceComponent: Behind { t: root.t; c: root.c; what: root.drawer; width: 564; most: 1000 } }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Question { t: root.t; c: root.c; x: frame.x - width - 30; y: 900 }
    }
}
