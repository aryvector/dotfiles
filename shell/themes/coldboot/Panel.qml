import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// "Settings": what is changed from day to day, with tabs, keys that stay pressed in, sliders with marks, the month and what is to
// do. Super+X or its mark in the bar opens it; Esc or a click elsewhere closes it. What is behind a line opens in a window beside
// it. It also stands at the right while the Applications menu is open at the left.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    readonly property var pages: ["Quick", "Sound", "System", "Look", "Timer"]
    property int page: ({ updates: 2, network: 2, bluetooth: 2, scene: 3 })[Busy.part] ?? 0
    function turn(by) { page = (page + by + pages.length) % pages.length }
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
    readonly property var signs: ({ ethernet: "s-cable", wifi: "s-net", bluetooth: "s-bt", vpn: "s-shield", quiet: "s-bell", night: "s-moon", light: "s-sun", awake: "s-cup" })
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
    margins.top: 46 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: keyed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "aryshell-panel"
    mask: guest ? column : null
    Region { id: column; x: Math.floor(frame.x * root.unit); y: Math.floor((frame.y - 46) * root.unit); width: Math.ceil(frame.width * root.unit); height: Math.ceil(frame.height * root.unit) }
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
        y: -46 * root.unit             // counted from the top of the screen, as on the desktop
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
            active: true
            title: "Settings"
            x: root.wide - 636; y: 72
            width: 604; height: 1164
            buttons: [["min", root.leave], ["max", root.all], ["close", root.leave]]
            onMenu: root.all()
            MouseArea { parent: frame; z: -1; anchors.fill: parent }      // a click beside a button is not a click elsewhere

            // ---- the page, and its tabs
            Rectangle {
                id: book
                x: 6; y: 52
                width: 572; height: root.page ? 428 : 272
                color: root.c.pill
                border { width: 2; color: root.c.edge }
            }
            Repeater {
                model: root.pages
                Rectangle {
                    id: tab
                    required property string modelData
                    required property int index
                    readonly property bool on: index === root.page
                    x: 10 + 113 * index; y: on ? 10 : 14
                    width: 115; height: on ? 44 : 40
                    color: on ? root.c.pill : over.containsMouse ? root.c.ghost : root.c.btnIn
                    border { width: 2; color: root.c.edge }
                    Rectangle { visible: tab.on; x: 2; y: 42; width: 111; height: 2; color: root.c.pill }
                    Mono { t: root.t; width: parent.width; height: 40; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: tab.modelData; color: root.c.fg }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.page = tab.index; onWheel: event => root.turn(event.angleDelta.y > 0 ? -1 : 1) }
                }
            }

            Item {      // the six switches, how loud and how bright
                visible: root.page === 0
                anchors.fill: parent
                Repeater {
                    model: root.six
                    Plate {
                        id: key
                        required property var modelData
                        required property int index
                        c: root.c
                        on: modelData.on
                        hot: press.containsMouse
                        x: 22 + index % 3 * 182; y: 68 + Math.floor(index / 3) * 124
                        width: 174; height: 112
                        Art { name: key.modelData.name === "quiet" && key.on ? "s-quiet" : root.signs[key.modelData.name]; night: !!root.c.night; x: Math.round((174 - width) / 2); y: key.on ? 20 : 18 }
                        Mono { t: root.t; width: parent.width; y: key.on ? 62 : 60; horizontalAlignment: Text.AlignHCenter; text: Switches.pressed === key.modelData ? "…" : root.words[key.modelData.name]; color: root.c.fg }
                        MouseArea {
                            id: press
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: event => event.button === Qt.RightButton && root.behind[key.modelData.name] ? root.more(root.behind[key.modelData.name], key) : Switches.press(key.modelData.name)
                        }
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
                    x: 14; width: 556; height: 46
                    Mono { t: root.t; text: slide.name; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: slide.named() } }
                    Track { id: track; t: root.t; c: root.c; x: 108; width: 384; onMoved: v => slide.moved(v) }
                    Mono { t: root.t; anchors.right: parent.right; text: slide.says; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: slide.named() } }
                }
                Slide { y: 344; name: "sound"; says: Audio.muted ? "off" : Audio.volume; dim: Audio.muted; value: Audio.volume / 100; onNamed: Audio.mute(); onMoved: v => { const audio = Audio.speaker?.audio; if (audio) { audio.volume = v; audio.muted = false } } }
                Slide { visible: Brightness.here; y: 412; name: "light"; says: Math.round(100 * Brightness.value); value: Brightness.value; onMoved: v => Brightness.put(v) }
                Mono { visible: !Brightness.here; t: root.t; x: 14; y: 412; width: 556; text: Switches.tools.includes("ddcutil") ? "light: " + Brightness.note : ""; color: root.c.muted }
            }
            Item {      // the song, and how loud everything is
                visible: root.page === 1
                x: 22; y: 66; width: 540
                Field {
                    c: root.c
                    width: 90; height: 90
                    Art { anchors.centerIn: parent; name: "s-note"; size: 3; night: !!root.c.night; visible: cover.status !== Image.Ready }
                    Image { id: cover; anchors.fill: parent; source: Media.cover; sourceSize: Qt.size(41, 41); fillMode: Image.PreserveAspectCrop; smooth: false; asynchronous: true }
                }
                Mono { t: root.t; bold: true; x: 106; y: 0; width: 434; text: Media.player ? Media.title : "no song"; color: root.c.fg }
                Mono { t: root.t; x: 106; y: 42; width: 256; text: Media.player ? Media.artist : "start a player"; color: root.c.muted }
                Row {
                    x: 372; y: 38
                    spacing: 6
                    Press { t: root.t; c: root.c; width: 52; art: "s-prev"; usable: Media.canPrevious; onClicked: Media.previous() }
                    Press { t: root.t; c: root.c; width: 52; art: Media.playing ? "s-pause" : "s-play"; usable: !!Media.player; onClicked: Media.toggle() }
                    Press { t: root.t; c: root.c; width: 52; art: "s-next"; usable: Media.canNext; onClicked: Media.next() }
                }
                Seek { c: root.c; y: 102; width: parent.width }
                Head { id: loud; y: 138; t: root.t; c: root.c; text: "Loudness"; more: Audio.name(Audio.speaker).toLowerCase() || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("sound", loud) }
                Loud { y: 190; t: root.t; c: root.c; node: Audio.speaker; label: "sound" }
                Loud { y: 236; t: root.t; c: root.c; node: Audio.microphone; label: "mic" }
                Mono { visible: !Audio.programs.length; t: root.t; y: 288; text: "no program plays"; color: root.c.muted }
                ListView {
                    y: 282; width: parent.width; height: 130
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Loud { required property var modelData; width: ListView.view.width; t: root.t; c: root.c; node: modelData; side: 180; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() }
                }
            }
            Column {      // the network, the updates and how fast the machine runs
                visible: root.page === 2
                x: 22; y: 62; width: 540
                Head { t: root.t; c: root.c; text: "Network"; more: Net.online ? `down ${Net.rate}${Net.up ? ", up " + Net.up : ""} mb/s` : "offline" }
                Repeater {
                    model: Switches.here.filter(s => root.behind[s.name])
                    Line {
                        id: line
                        required property var modelData
                        t: root.t; c: root.c
                        name: root.words[modelData.name]
                        detail: Switches.pressed === modelData ? "…" : modelData.name === "vpn" && modelData.on ? Vpn.place || "on" : modelData.detail
                        on: modelData.on
                        opens: true
                        onClicked: Switches.press(modelData.name)
                        onMore: root.more(root.behind[modelData.name], line)
                    }
                }
                Item { width: 1; height: 8 }
                Head { t: root.t; c: root.c; text: "Machine"; more: root.up }
                Line {
                    id: news
                    visible: Updates.here
                    t: root.t; c: root.c
                    switches: false
                    name: "updates"
                    detail: Updates.busy ? "checking" : Updates.state === "failed" ? "could not check" : Updates.list.length ? Updates.list.length + " wait" : Updates.state ? "all up to date" : ""
                    opens: Updates.list.length > 0
                    onClicked: if (opens) root.more("updates", news)
                    onMore: root.more("updates", news)
                }
                Row {
                    spacing: 6
                    topPadding: 8
                    Repeater { model: Switches.profiles; Press { required property var modelData; t: root.t; c: root.c; width: Math.floor((540 - 6 * (Switches.profiles.length - 1)) / Switches.profiles.length); text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) } }
                }
            }
            Item {      // the picture and the look
                visible: root.page === 3
                x: 22; y: 62; width: 540
                Head { t: root.t; c: root.c; text: "Picture"; more: thumbs.all.length > 1 ? `${thumbs.all.indexOf(thumbs.hung) + 1} of ${thumbs.all.length}` : "" }
                FolderListModel { id: folder; folder: Themes.pictures + "coldboot"; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"] }
                Repeater {
                    id: thumbs
                    readonly property string hung: Choice.data.wallpaper.coldboot ?? root.t.picture
                    readonly property var all: folder.status !== FolderListModel.Ready ? [] : Look.walls(Array.from({ length: folder.count }, (_, i) => folder.get(i, "fileName")))
                    readonly property int at: model.indexOf(hung)
                    model: root.page === 3 ? Look.six(all, hung) : []
                    Rectangle {
                        id: thumb
                        required property string modelData
                        required property int index
                        x: index % 3 * 183; y: 54 + Math.floor(index / 3) * 112
                        width: 174; height: 102
                        color: root.c.card
                        border { width: 2; color: root.c.edge }
                        Image { anchors { fill: parent; margins: index === thumbs.at || look.containsMouse ? 6 : 2 } source: Themes.pictures + "coldboot/" + encodeURIComponent(thumb.modelData); sourceSize: Qt.size(340, 196); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { visible: thumb.index === thumbs.at; anchors { fill: parent; margins: 2 } color: "transparent"; border { width: 4; color: root.c.hot } }
                        MouseArea { id: look; anchors.fill: parent; hoverEnabled: true; onClicked: Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { coldboot: thumb.modelData }) }) }
                    }
                }
                Head { y: 292; t: root.t; c: root.c; text: "Windows"; more: Choice.data.sun ? "they follow the sun" : Look.light ? "of ice" : "at night" }
                Row {
                    y: 348
                    spacing: 6
                    Repeater {
                        model: ["dark", "light", "by the sun"]
                        Press { required property string modelData; required property int index; t: root.t; c: root.c; width: [160, 160, 208][index]; text: modelData; on: index === (Choice.data.sun ? 2 : Look.light ? 1 : 0)
                            onClicked: Choice.set(index === 2 ? { look: Sun.up ? "light" : "dark", sun: true } : { look: index ? "light" : "dark", sun: false }) }
                    }
                }
            }
            Item {      // time for one thing
                visible: root.page === 4
                x: 22; y: 62; width: 540
                Head { t: root.t; c: root.c; text: Pomodoro.name[0].toUpperCase() + Pomodoro.name.slice(1); more: Pomodoro.today + " today" }
                Mono { t: root.t; y: 74; width: parent.width; size: 96; horizontalAlignment: Text.AlignHCenter; text: Pomodoro.time; color: root.c.fg }
                Level { c: root.c; high: false; y: 196; width: parent.width; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }
                Mono { t: root.t; y: 236; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Pomodoro.task?.what ?? Pomodoro.about; color: root.c.muted }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 304
                    spacing: 10
                    Press { t: root.t; c: root.c; width: 190; bold: true; art: Pomodoro.running ? "s-pause" : "s-play"; text: Pomodoro.running ? "Pause" : Pomodoro.begun ? "Go on" : "Start"; onClicked: Pomodoro.toggle() }
                    Press { visible: Pomodoro.begun; t: root.t; c: root.c; width: 190; art: "s-again"; text: "Reset"; onClicked: Pomodoro.reset() }
                }
                Mono { t: root.t; y: 372; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "space starts it, r resets"; color: root.c.muted }
            }

            // ---- the month
            Mono { t: root.t; bold: true; y: 490; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: month.name; color: root.c.fg; MouseArea { anchors.fill: parent; onClicked: month.turn = 0 } }
            Repeater { model: [-1, 1]; Press { id: turner; required property int modelData; t: root.t; c: root.c; x: modelData < 0 ? 6 : 542; y: 490; width: 36; height: 36; onClicked: month.turn += modelData; Sign { anchors.centerIn: parent; name: turner.modelData < 0 ? "left" : "arr"; ink: root.c.fg } } }
            Field { c: root.c; x: 6; y: 534; width: 572; height: 292; Month { id: month; t: root.t; c: root.c; x: 4; y: 2; width: 556 } }

            // ---- what is to do
            Field {
                c: root.c
                x: 6; y: 842; width: 572; height: 136
                Mono { visible: !Todo.tasks.length; t: root.t; x: 12; y: 6; text: "nothing to do"; color: root.c.muted }
                Repeater {
                    model: Todo.tasks.slice(0, 3)
                    Item {
                        id: task
                        required property var modelData
                        required property int index
                        readonly property bool late: Todo.late(modelData)
                        readonly property bool soon: late || !!modelData.when && modelData.when.toDateString() === new Date().toDateString()
                        y: 1 + 42 * index; width: 564; height: 42
                        Rectangle { visible: over.containsMouse; anchors.fill: parent; color: root.c.ghost }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Busy.toggle("dashboard", "plan") }
                        Check { c: root.c; x: 10; y: 8; on: tick.containsMouse; MouseArea { id: tick; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: Todo.tick(task.modelData) } }
                        Mono { id: due; t: root.t; anchors { right: parent.right; rightMargin: 10 } y: 1; bold: task.soon; text: !task.modelData.when ? "" : task.soon && task.modelData.time ? Settings.time(task.modelData.when) : task.soon ? task.late ? "late" : "today" : Settings.date(task.modelData.when, task.modelData.when - new Date() < 6 * 86400000 ? "ddd" : "d MMM").toLowerCase(); color: task.soon ? root.c.hot : root.c.muted }
                        Mono { t: root.t; x: 46; y: 1; width: due.x - x - 14; text: task.modelData.what; color: root.c.fg }
                    }
                }
            }

            // ---- the power
            Repeater {
                model: [["Lock", () => { root.leave(); Switches.lock() }], ["Sleep", () => Switches.question("suspend")], ["Off", () => Switches.question("poweroff")]]
                Press { required property var modelData; required property int index; t: root.t; c: root.c; x: 6 + 194 * index; y: 994; width: 184; height: 56; text: modelData[0]; onClicked: modelData[1]() }
            }
            Mono { t: root.t; x: 10; y: 1060; width: 364; text: Switches.said || month.plan || `${root.up}, ${Notifs.unread || "none"} unread`; color: Switches.said ? root.c.fg : root.c.muted }
            Mono { t: root.t; anchors { right: parent.right; rightMargin: 10 } y: 1060; text: "all settings"; color: every.containsMouse ? root.c.hot : root.c.acc; Rectangle { y: 34; width: parent.width; height: 2; color: parent.color } MouseArea { id: every; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: root.all() } }
        }

        // ---- what is behind a line
        Win {
            visible: root.drawer
            t: root.t; c: root.c
            active: true
            title: ({ network: "Network", bluetooth: "Bluetooth", sound: "Sound", updates: "Updates" })[root.drawer] ?? ""
            buttons: [["close", () => root.drawer = ""]]
            x: frame.x - width - 24
            y: Math.max(72, Math.min(root.high - 80 - height, root.drawerY - 40))
            width: 640; height: (inside.item?.height ?? 0) + 72
            MouseArea { anchors.fill: parent }
            Loader { id: inside; active: root.drawer; x: 6; y: 6; width: 608; sourceComponent: Behind { t: root.t; c: root.c; what: root.drawer; width: 608; most: 1000 } }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Question { t: root.t; c: root.c; x: frame.x - width - 24; y: 900 }
    }
}
