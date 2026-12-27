import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// "config": what is changed from day to day. Super+X or its mark in the bar opens it; Esc or a click elsewhere closes it.
// What is behind a line opens beside it. Beside the launcher the same column is a guest: no keys, and nothing that opens.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    readonly property bool low: t.bar.edge === "bottom"      // which end of the screen the bar is at
    readonly property real top_: low ? 0 : 48
    readonly property bool guest: Busy.sheet !== "config"
    property string drawer: ""           // Networks, Devices, Outputs or Pending
    property real drawerY: 0
    property real openedAt: Date.now()

    function more(name, item) {
        if (guest) return Busy.toggle("config");
        drawerY = item.mapToItem(sheet, 0, 0).y;
        drawer = drawer === name ? "" : name;
    }
    function leave() { if (Busy.beside) Command.done(); else if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: {
        if (guest) { Busy.guest = root; Switches.look() }
        Updates.look();
        if (!guest || !Brightness.here) Brightness.look();
    }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    // The question needs the keys and a place to stand.
    Connections { target: Switches; enabled: root.guest; function onAskChanged() { if (Switches.ask) Busy.toggle("config") } }
    mask: guest ? column : null
    Region { id: column; item: frame }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: top_ * unit; bottom: (48 - top_) * unit }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: true } }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Process {
        running: true
        command: ["cut", "-d.", "-f1", "/proc/uptime"]
        stdout: StdioCollector { onStreamFinished: { const min = Math.floor(text / 60); sound.more = "up " + (min >= 60 ? Math.floor(min / 60) + " h " : "") + min % 60 + " min" } }
    }

    Item {
        id: sheet
        y: -root.top_ * root.unit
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
            else if (event.key === Qt.Key_Space) Pomodoro.toggle();
            else if (event.key === Qt.Key_R) Pomodoro.reset();
            else if (event.key === Qt.Key_U && Updates.list.length) Updates.install();
            else event.accepted = false;
        }

        Frame {
            id: frame
            t: root.t; c: root.c
            x: root.wide - width - 24; y: root.low ? root.high - 78 - height : 80
            width: 568
            pad: 6
            flat: root.guest
            hook: root.low || root.guest ? -1 : width - 112          // from its mark in the bar
            Column {
                id: lines
                x: 14
                width: parent.width - 28

                Head { id: sound; t: root.t; c: root.c; text: "control" }
                Item { width: 1; height: 6 }
                Mixer { t: root.t; c: root.c; node: Audio.speaker; label: "vol"; note: Audio.name(Audio.speaker) }
                Mixer { t: root.t; c: root.c; node: Audio.microphone; label: "mic" }
                Item {
                    visible: Switches.tools.includes("ddcutil")
                    width: parent.width; height: 32
                    Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "light"; color: root.c.muted; font.pixelSize: 14 }
                    Track { visible: Brightness.here; t: root.t; c: root.c; x: 64; width: 276; anchors.verticalCenter: parent.verticalCenter; value: Brightness.value; onMoved: v => Brightness.put(v) }
                    Mono { visible: !Brightness.here; t: root.t; x: 64; anchors.verticalCenter: parent.verticalCenter; text: Brightness.note; color: root.c.fg; font.pixelSize: 14 }
                    Mono { visible: Brightness.here; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(100 * Brightness.value) + "%"; color: root.c.fg }
                }
                // The programs that play, two at a time. The size is set once: a short sound must not move the switches under the pointer.
                ListView {
                    visible: !root.guest
                    property int room: 1
                    Component.onCompleted: room = Math.max(1, Math.min(2, Audio.programs.length))
                    width: parent.width
                    height: room * 32
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Mixer {
                        required property var modelData
                        width: ListView.view.width
                        t: root.t; c: root.c
                        node: modelData
                        side: 150
                        label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
                    }
                    Mono { visible: !parent.count; t: root.t; height: 32; verticalAlignment: Text.AlignVCenter; text: "no app is playing"; color: root.c.muted; font.pixelSize: 14 }
                }
                Pick { t: root.t; c: root.c; visible: !root.guest && Audio.speakers.length + Audio.microphones.length > 0; height: 36; text: "another output or microphone"; note: "change >"; onClicked: root.more("Outputs", this) }

                Item {      // the song
                    visible: !root.guest && (Media.here || !!Media.player)
                    width: parent.width; height: 58
                    Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: parent.width - keys_.width - 16; opacity: Media.playing ? 1 : 0.6; text: [Media.title, Media.artist].filter(part => part).join(" · ").toLowerCase(); color: root.c.fg }
                    Row {
                        id: keys_
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Press { t: root.t; c: root.c; height: 34; text: Media.playing ? "pause" : "play"; on: Media.playing; onClicked: Media.toggle() }
                        Press { visible: Media.canNext; t: root.t; c: root.c; height: 34; text: ">|"; onClicked: Media.next() }
                    }
                }
                Item { width: 1; height: 10 }
                Head { t: root.t; c: root.c; text: "switches"; more: Switches.said || Switches.here.filter(s => s.on).length + " on" }
                Item { width: 1; height: 10 }
                Grid {
                    columns: 2
                    spacing: 8
                    Repeater {
                        model: Switches.here
                        Tile {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            t: root.t; c: root.c
                            one: modelData
                            width: (lines.width - 8) / 2
                            opens: behind !== ""
                            onMore: root.more(behind, tile)
                        }
                    }
                }
                Item { visible: Switches.profiles.length > 0; width: 1; height: 8 }
                Row {
                    spacing: 8
                    Repeater {
                        model: Switches.profiles
                        Press { required property var modelData; t: root.t; c: root.c; width: (lines.width + 8) / Switches.profiles.length - 8; height: 34; text: "power: " + modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                    }
                }

                Item { width: 1; height: 10 }
                Head { t: root.t; c: root.c; text: "calendar"; more: month.plan || month.name; opens: month.turn !== 0; onClicked: month.turn = 0; turns: true; onTurned: by => month.turn += by }
                Item { width: 1; height: 6 }
                Month { id: month; t: root.t; c: root.c; width: parent.width; row: root.guest ? 36 : 32 }

                Item { width: 1; height: 10 }
                Head { t: root.t; c: root.c; text: "focus"; more: Pomodoro.today + " today"; calm: !Pomodoro.today }
                Item {
                    width: parent.width; height: 80
                    Figure { t: root.t; y: -2; text: Pomodoro.time; color: Pomodoro.running ? root.c.acc : root.c.fg }
                    Row {
                        x: 190; y: 12
                        spacing: 20
                        Key { t: root.t; c: root.c; keys: [root.guest ? Pomodoro.running ? "pause" : "start" : "space"]; label: root.guest ? "" : Pomodoro.running ? "pause" : "start"; lit: true; button: true; onClicked: Pomodoro.toggle() }
                        Key { visible: Pomodoro.begun; t: root.t; c: root.c; keys: [root.guest ? "reset" : "r"]; label: root.guest ? "" : "reset"; button: true; onClicked: Pomodoro.reset() }
                    }
                    Mono { t: root.t; x: 190; y: 46; text: Pomodoro.about; color: root.c.muted; font.pixelSize: 14 }
                }

                Item { width: 1; height: 10 }
                Head { visible: Updates.here; t: root.t; c: root.c; text: "updates"; more: Updates.busy ? "checking" : Updates.state === "failed" ? "could not check" : Updates.list.length ? Updates.list.length + " pending" : Updates.state ? "all up to date" : ""; calm: !Updates.list.length; opens: Updates.list.length > 0; onClicked: root.more("Pending", this) }
                Item {
                    visible: Updates.here && Updates.list.length > 0
                    width: parent.width; height: 44
                    Mono {
                        readonly property int more: Updates.list.length - 3
                        t: root.t
                        x: now.width + 16; y: 13
                        width: parent.width - x
                        color: root.c.muted
                        text: Updates.list.slice(0, 3).map(u => u.name).join(", ") + (more > 0 ? " and " + more + " more" : "")
                        font.pixelSize: 14
                    }
                    Key { id: now; y: 10; t: root.t; c: root.c; keys: [root.guest ? "update now" : "u"]; label: root.guest ? "" : "update now"; button: true; onClicked: Updates.install() }
                }

                Item { width: 1; height: 10 }
                Press { visible: !root.guest; t: root.t; c: root.c; width: lines.width; height: 34; text: "all settings"; onClicked: Settings.show() }
                Head { t: root.t; c: root.c; text: "power"; more: Quickshell.env("USER") }
                Item { width: 1; height: 10 }
                Row {
                    spacing: 8
                    bottomPadding: 14
                    Repeater {
                        model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                        Press { required property var modelData; t: root.t; c: root.c; width: (lines.width - 32) / 5; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); Switches.lock() } }
                    }
                }
            }
        }

        // what is behind a line
        Frame {
            visible: root.drawer
            t: root.t; c: root.c
            x: frame.x - width - 36
            y: Math.max(80, Math.min(root.high - (root.low ? 78 : 28) - height, root.drawerY - 20))
            width: 480
            Loader {
                id: inside
                width: parent.width
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.t, c: root.c, width: 440 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; c: root.c; x: frame.x - width - 36; y: 720; width: 480 }
    }
}
