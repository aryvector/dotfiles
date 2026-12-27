import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// "config": what is changed from day to day. Super+X or its mark in the bar opens it; Esc or a click elsewhere closes it.
// Her flip phone: its screen has six pages, its keys are the switches. What is behind a key opens beside it. It also lies on the
// right while the launcher stands on the left.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    // The screen of the phone is lit: the same parts in dark on light.
    readonly property var p: Object.assign({}, c, { onLit: true, bg: c.lit, fg: c.litFg, muted: c.litSoft, line: c.litSoft, mid: c.litSoft, ghost: c.litPale, shade: c.litPale, acc: c.litFg, onAcc: c.lit, lit: c.litFg, ink: c.lit, deep: c.litPale })
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    readonly property var pages: ["phone", "sound", "lines", "days", "scenes", "focus"]
    property int page: ({ scene: 4, updates: 2 })[Busy.part] ?? 0
    function turn(by) { page = (page + by + pages.length) % pages.length }
    property string drawer: ""           // Networks, Devices, Outputs or Pending
    property real drawerY: 0
    property string up               // since when the computer runs
    property real openedAt: Date.now()

    // The launcher has the keys then. What opens a card or asks something needs them, so it closes the launcher first.
    readonly property bool guest: Busy.sheet !== "config"
    // In the place of the launcher it asks for the keys when that one is off the screen: the end of its grab would end this
    // one too. And it comes anew, because Hyprland gives the keys to a window that comes, wherever the pointer is.
    property bool keyed: Busy.sheet === "config"
    onGuestChanged: { Busy.guest = guest ? root : null; if (guest) keyed = false; else gone.start() }
    Timer { id: gone; interval: 50; onTriggered: if (!root.guest) { root.visible = false; root.keyed = true; root.visible = true } }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }

    readonly property var behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })
    // [word, sign, question, switch] of the twelve keys. Logging out has one while there is no cable.
    readonly property var buttons: {
        const words = { ethernet: ["cable", "cable"], wifi: ["wi-fi", "wifi"], bluetooth: ["bluetooth", "bt"], vpn: ["vpn", "shield"], quiet: ["quiet", "quiet"], night: ["night", "moon"], light: ["day look", "sun"], awake: ["awake", "cup"] };
        const switches = Switches.here.filter(s => words[s.name]).map(s => [...words[s.name], "", s.name]);
        return [...switches, ["lock", "lock", ""], ["sleep", "snow", "suspend"], ...switches.length < 8 ? [["log out", "eject", "logout"]] : [], ["restart", "again", "reboot"], ["shut down", "power", "poweroff"]];
    }

    function more(name, item) {
        if (guest) Busy.toggle("config");
        drawerY = item.mapToItem(sheet, 0, 0).y;
        drawer = drawer === name ? "" : name;
    }
    function leave() { if (Busy.beside) Command.done(); else if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: { if (guest) Busy.guest = root; Updates.look(); Brightness.look(); if (!guest && Busy.part === "updates" && Updates.list.length) Qt.callLater(() => more("Pending", news)) }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 34 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: keyed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: guest ? column : null
    Region { id: column; x: Math.floor(frame.x * root.unit); y: Math.floor((frame.y - 34) * root.unit); width: Math.ceil(frame.width * root.unit); height: Math.ceil(frame.height * root.unit) }
    WlrLayershell.namespace: "aryshell-panel"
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
        y: -34 * root.unit             // counted from the top of the screen, as on the desktop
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

        Item {
            id: frame
            x: root.wide - 544; y: 128
            width: 502; height: 1216
            MouseArea { anchors.fill: parent }      // a click beside a button is not a click elsewhere
            Art { x: -92; y: -48; name: "phone"; paper: true }

            // ---- its screen
            Rectangle {
                id: glass
                x: 34; y: 50
                width: 432; height: 484
                color: root.p.bg
                clip: true
                Rectangle {
                    width: parent.width; height: 38
                    color: root.p.fg
                    Sign { x: 12; anchors.verticalCenter: parent.verticalCenter; name: wifi.on ? "wifi" : "globe"; ink: root.p.bg }
                    Mono { id: wifi; readonly property var one: Switches.here.find(s => s.name === "wifi") ?? null; readonly property bool on: !!one?.on && Net.online && one.detail !== "not connected"; t: root.t; x: 44; anchors.verticalCenter: parent.verticalCenter; width: 200; text: root.page ? root.pages[root.page] : !Net.online ? "offline" : on ? one.detail : "online"; color: root.p.bg }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.page ? Settings.time(clock.date) : Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.p.bg }
                }
                SystemClock { id: clock; precision: SystemClock.Minutes }

                Item {      // the first page
                    visible: root.page === 0
                    anchors { fill: parent; topMargin: 38 }
                    Hand { x: 14; y: 6; size: text.length > 5 ? 24 : 32; text: Settings.time(clock.date); color: root.p.fg }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 14 } y: 14; text: root.up; color: root.p.muted }
                    Mono { t: root.t; anchors { right: parent.right; rightMargin: 14 } y: 42; text: `${Notifs.unread || "none"} unread`; color: root.p.muted }

                    component Five: Item {       // a value in five: a name, a number, hearts or suns
                        id: five
                        property string name
                        property string says
                        property real value
                        property bool suns: false
                        signal moved(real value)
                        width: parent.width; height: 100
                        Mono { t: root.t; x: 14; y: 6; text: five.name; color: root.p.fg }
                        Hand { anchors { right: parent.right; rightMargin: 14 } y: -8; text: five.says; color: root.p.fg }
                        Hearts { visible: !five.suns; x: 10; y: 34; size: 27; gap: 12; value: five.value; on: "lit" }
                        Repeater { model: five.suns ? 5 : 0; Art { required property int index; x: 14 + 78 * index; y: 40; name: five.value * 5 - index >= 0.5 ? "sun1" : "sun0"; paper: true } }
                        MouseArea {
                            y: 32
                            width: parent.width; height: 66
                            preventStealing: true
                            function go(x) { five.moved(Math.round(20 * Math.max(0, Math.min(1, (x - 10) / 390))) / 20) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                            onWheel: event => five.moved(Math.max(0, Math.min(1, five.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                        }
                    }
                    Five { y: 76; name: "volume"; says: Audio.muted ? "off" : Audio.volume; value: Audio.muted ? 0 : Math.min(1, Audio.volume / 100); onMoved: v => { const audio = Audio.speaker?.audio; if (audio) { audio.volume = v; audio.muted = false } } }
                    Five { visible: Brightness.here; y: 180; name: "brightness"; says: Math.round(100 * Brightness.value); suns: true; value: Brightness.value; onMoved: v => Brightness.put(v) }
                    Mono { visible: !Brightness.here; t: root.t; x: 14; y: 190; width: 404; wrapMode: Text.Wrap; maximumLineCount: 3; text: Switches.tools.includes("ddcutil") ? Brightness.note : ""; color: root.p.muted }
                    Rectangle {
                        y: 290
                        width: parent.width; height: 110
                        color: root.p.bg
                        Rectangle { width: parent.width; height: 2; color: root.p.fg }
                        Sign { x: 16; y: 22; name: Media.playing ? "note" : "pause"; ink: root.p.muted }
                        Mono { t: root.t; x: 50; y: 12; width: 370; text: Media.title || "no song"; color: root.p.fg }
                        Mono { t: root.t; x: 50; y: 42; width: 370; text: Media.here ? Media.artist : "play something and it shows here"; color: root.p.muted }
                        BarRun { id: run; height: 0; color: "transparent" }
                        Repeater { model: Media.here ? 20 : 0; Rectangle { required property int index; x: 14 + 20 * index; y: 84; width: 16; height: 8; color: index < run.part * 20 ? root.p.fg : root.p.ghost } }
                    }
                }
                Column {      // how loud everything is
                    visible: root.page === 1
                    x: 14; y: 42; width: 404
                    Head { id: sound; t: root.t; c: root.p; text: "sound"; more: Audio.name(Audio.speaker) || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("Outputs", this) }
                    Mixer { t: root.t; c: root.p; node: Audio.speaker; label: "out" }
                    Mixer { t: root.t; c: root.p; node: Audio.microphone; label: "mic" }
                    Head { t: root.t; c: root.p; text: "who plays"; more: Audio.programs.length || "nobody" }
                    ListView {
                        width: parent.width; height: 220
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: ScriptModel { values: Audio.programs }
                        delegate: Mixer { required property var modelData; width: ListView.view.width; t: root.t; c: root.p; node: modelData; side: 150; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() }
                    }
                }
                Column {      // the network, the updates and how fast the machine runs
                    visible: root.page === 2
                    x: 14; y: 42; width: 404
                    Head { t: root.t; c: root.p; text: "lines"; more: Net.online ? `↓ ${Net.rate}${Net.up ? " ↑ " + Net.up : ""} mb/s` : "offline" }
                    Repeater {
                        model: Switches.here.filter(s => root.behind[s.name])
                        Line {
                            required property var modelData
                            t: root.t; c: root.p
                            name: modelData.label
                            detail: Switches.pressed === modelData ? "…" : modelData.name === "vpn" && modelData.on ? Vpn.place || "on" : modelData.detail
                            on: modelData.on
                            opens: true
                            onClicked: Switches.press(modelData.name)
                            onMore: root.more(root.behind[modelData.name], this)
                        }
                    }
                    Head { t: root.t; c: root.p; text: "machine"; more: Switches.said || root.up }
                    Line {
                        id: news
                        visible: Updates.here
                        t: root.t; c: root.p
                        switches: false
                        name: "updates"
                        detail: Updates.busy ? "checking" : Updates.state === "failed" ? "could not check" : Updates.list.length ? Updates.list.length + " wait" : Updates.state ? "all up to date" : ""
                        opens: Updates.list.length > 0
                        onClicked: if (opens) root.more("Pending", this)
                        onMore: root.more("Pending", this)
                    }
                    Line { visible: !root.buttons.some(key => key[2] === "logout"); t: root.t; c: root.p; switches: false; name: "log out"; opens: true; onClicked: Switches.question("logout"); onMore: Switches.question("logout") }
                    Row {
                        spacing: 8
                        topPadding: 8
                        Repeater { model: Switches.profiles; Press { required property var modelData; t: root.t; c: root.p; width: 412 / Switches.profiles.length - 8; height: 38; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) } }
                    }
                }
                Column {      // the month
                    visible: root.page === 3
                    x: 14; y: 42; width: 404
                    Head { t: root.t; c: root.p; text: Qt.locale("en").toString(month.first, "MMMM"); more: month.turn ? month.first.getFullYear() + " · back" : month.first.getFullYear(); opens: month.turn !== 0; onClicked: month.turn = 0; turns: true; onTurned: by => month.turn += by }
                    Month { id: month; t: root.t; c: root.p; width: parent.width; row: 40 }
                    Mono { t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; topPadding: 6; text: month.plan; color: root.p.muted }
                }
                Column {      // the scene and the look
                    visible: root.page === 4
                    x: 14; y: 42; width: 404
                    Head { t: root.t; c: root.p; text: "scene"; more: thumbs.all.length > 1 ? `${thumbs.all.indexOf(thumbs.hung) + 1} of ${thumbs.all.length}` : "" }
                    FolderListModel { id: folder; folder: Themes.pictures + "mix"; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"] }
                    Grid {
                        columns: 2
                        columnSpacing: 12; rowSpacing: 12
                        topPadding: 12; bottomPadding: 12
                        Repeater {
                            id: thumbs
                            readonly property string hung: Choice.data.wallpaper.mix ?? root.t.picture
                            readonly property var all: folder.status !== FolderListModel.Ready ? [] : Look.walls(Array.from({ length: folder.count }, (_, i) => folder.get(i, "fileName")))
                            readonly property int at: model.indexOf(hung)
                            model: root.page === 4 ? Look.six(all, hung).slice(0, 4) : []
                            Image {
                                id: thumb
                                required property string modelData
                                required property int index
                                width: 196; height: 110
                                property bool once: false       // there is no print of it for the light look
                                source: Themes.pictures + "mix/" + (!Look.light || once ? "" : "light/") + encodeURIComponent(modelData)
                                onStatusChanged: if (status === Image.Error && Look.light) once = true
                                sourceSize: Qt.size(392, 220)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                Rectangle { visible: thumb.index === thumbs.at || look.containsMouse; anchors { fill: parent; margins: -4 } color: "transparent"; border { width: 4; color: thumb.index === thumbs.at ? root.p.fg : root.p.ghost } }
                                Hearts { visible: thumb.index === thumbs.at; x: 4; y: 4; count: 1; size: 15; value: 1 }
                                MouseArea { id: look; anchors.fill: parent; hoverEnabled: true; onClicked: Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { mix: thumb.modelData }) }) }
                            }
                        }
                    }
                    Row {
                        spacing: 8
                        Repeater {
                            model: ["dark", "light", "by the sun"]
                            Press { required property string modelData; required property int index; t: root.t; c: root.p; width: [104, 104, 180][index]; height: 40; text: modelData; on: index === (Choice.data.sun ? 2 : Look.light ? 1 : 0)
                                onClicked: Choice.set(index === 2 ? { look: Sun.up ? "light" : "dark", sun: true } : { look: index ? "light" : "dark", sun: false }) }
                        }
                    }
                }
                Column {      // time for one thing
                    visible: root.page === 5
                    x: 14; y: 42; width: 404
                    spacing: 10
                    Head { t: root.t; c: root.p; text: Pomodoro.name; more: Pomodoro.today + " today" }
                    Hand { anchors.horizontalCenter: parent.horizontalCenter; size: 46; text: Pomodoro.time; color: root.p.fg }
                    Hearts { anchors.horizontalCenter: parent.horizontalCenter; count: 8; size: 15; gap: 6; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total); on: "lit" }
                    Mono { t: root.t; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Pomodoro.task?.what ?? Pomodoro.about; color: root.p.muted }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 24
                        Key { t: root.t; c: root.p; keys: ["space"]; label: Pomodoro.running ? "pause" : "start"; lit: Pomodoro.running; button: true; onClicked: Pomodoro.toggle() }
                        Key { visible: Pomodoro.begun; t: root.t; c: root.p; keys: ["r"]; label: "reset"; button: true; onClicked: Pomodoro.reset() }
                    }
                }

                // The two soft keys, and which page it is.
                component Soft: Mono { signal clicked; t: root.t; y: 448; color: root.p.fg; MouseArea { anchors { fill: parent; margins: -8 } onClicked: parent.clicked() } }
                Soft { x: 14; text: "next"; onClicked: root.turn(1) }
                Row { x: 148; y: 456; spacing: 8; Repeater { model: root.pages.length; Rectangle { required property int index; width: 12; height: 12; color: index === root.page ? root.p.fg : root.p.ghost; MouseArea { anchors { fill: parent; margins: -4 } onClicked: root.page = parent.index } } } }
                Soft { anchors { right: parent.right; rightMargin: 14 } text: "settings"; onClicked: Settings.show() }
            }

            // ---- its keys
            component Pad: MouseArea { property string sign; property bool lit: false; Sign { anchors.centerIn: parent; name: parent.sign; ink: parent.lit ? root.c.paper : root.c.paperFg } }
            readonly property int keys: 628
            Pad { x: 32; y: frame.keys + 44; width: 100; height: 48; sign: "list"; onClicked: root.turn(1) }
            Pad { x: 368; y: frame.keys + 44; width: 100; height: 48; sign: "bell"; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell notices")') }
            Pad { x: 236; y: frame.keys + 14; width: 32; height: 26; sign: "up"; onClicked: Audio.step(5) }
            Pad { x: 236; y: frame.keys + 100; width: 32; height: 26; sign: "tri"; onClicked: Audio.step(-5) }
            Pad { x: 168; y: frame.keys + 44; width: 40; height: 48; sign: "prev"; onClicked: Media.previous() }
            Pad { x: 296; y: frame.keys + 44; width: 40; height: 48; sign: "ahead"; onClicked: Media.next() }
            Pad { x: 222; y: frame.keys + 40; width: 60; height: 60; sign: Media.playing ? "pause" : "play"; lit: true; onClicked: Media.toggle() }
            Repeater {
                model: root.buttons
                Item {
                    id: key
                    required property var modelData
                    required property int index
                    readonly property var one: modelData[3] ? Switches.here.find(s => s.name === modelData[3]) ?? null : null
                    readonly property color ink: one?.on ? root.c.paper : root.c.paperFg
                    x: 28 + index % 3 * 150; y: frame.keys + 150 + Math.floor(index / 3) * 108
                    width: 144; height: 96
                    Art { name: key.one?.on ? "key1" : over.containsMouse ? "key2" : "key0"; paper: true; y: over.pressed ? 2 : 0 }
                    Sign { x: Math.round((144 - width) / 2); y: 32 - height / 2; name: key.modelData[1]; ink: key.ink }
                    Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 54; text: Switches.pressed === key.one && key.one ? "…" : key.modelData[0]; color: key.ink }
                    MouseArea {
                        id: over
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => {
                            if (key.one) return event.button === Qt.RightButton && root.behind[key.one.name] ? root.more(root.behind[key.one.name], key) : Switches.press(key.one.name);
                            if (key.modelData[2]) Switches.question(key.modelData[2]); else { root.leave(); Switches.lock() }
                        }
                    }
                }
            }
        }

        // what is behind a line
        Frame {
            visible: root.drawer
            t: root.t; c: root.c
            x: frame.x - width - 70
            y: Math.max(80, Math.min(root.high - 60 - height, root.drawerY - 20))
            width: 560
            Loader {
                id: inside
                width: parent.width
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.t, c: root.c, width: 520 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; c: root.c; x: frame.x - width - 60; y: 760; width: 640 }
    }
}
