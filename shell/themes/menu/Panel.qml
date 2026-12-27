import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// "config": what is changed from day to day. It opens at the right on Super+X or a click in the bar; Esc or a click elsewhere closes it.
// Beside the launcher it stands without its slab and in a shorter form, see "guest" in themes/README.md.
// The slab leans, the frame stands straight, and what is behind a line opens beside it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property var slab: c.slab
    readonly property real unit: Math.min(screen.height / 1440, guest ? screen.width / 2454 : Infinity)     // as the launcher beside it
    readonly property real wide: screen.width / unit
    readonly property bool guest: Busy.sheet !== "config"
    property string drawer: ""           // Networks, Devices, Outputs or Pending
    property real drawerY: 0
    property real openedAt: Date.now()

    function more(name, item) {
        if (guest) return Busy.toggle("config");
        drawerY = item.mapToItem(sheet, 0, 0).y;
        drawer = drawer === name ? "" : name;
    }
    function leave() { if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: {
        if (guest) return Busy.guest = root;
        Updates.look(); Brightness.look();
        // The bar asks for the list itself.
        if (Busy.part === "updates" && Updates.list.length) Qt.callLater(() => more("Pending", news));
    }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    // The answer needs the keyboard.
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }
    mask: guest ? column : null
    Region { id: column; x: (root.wide - 724) * root.unit; y: 96 * root.unit - root.margins.top; width: 664 * root.unit; height: (box.height + 110) * root.unit }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 45 * Math.min(screen.height / 1440, screen.width / 2000)      // the bar
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Item {
        id: sheet
        y: -root.margins.top
        width: root.wide
        height: 1440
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

        // The slab with its stripes, as in the launcher.
        Item {
            id: back
            visible: !root.guest
            NumberAnimation on x { from: 700; to: 0; duration: Look.motion === "none" ? 0 : 120; easing.type: Easing.OutQuad }
            Slant {
                lean: 320 / 1440
                x: root.wide - 760; width: 1200; height: 1440
                Rectangle { x: -98; width: 50; height: parent.height; antialiasing: true; color: root.c.deep }
                Rectangle { x: -132; width: 10; height: parent.height; antialiasing: true; color: root.c.fg }
                Rectangle { x: -48; width: 48; height: parent.height; antialiasing: true; color: root.c.bg }
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.slab }
            }
        }

        Item {
            id: frame
            y: root.guest ? 24 : 0
            x: root.wide - 724
            width: 664
            NumberAnimation on x { from: root.wide; to: root.wide - 724; duration: Look.motion === "none" ? 0 : 180; easing { type: Easing.OutBack; overshoot: 0.7 } }

            Rectangle { visible: !root.guest; x: -18; y: 144; width: 664; height: box.height; color: root.c.deep }
            Rectangle {
                id: box
                y: 126
                width: 664
                height: lines.height + 64
                color: root.c.bg
                border { width: 4; color: root.c.fg }
                MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere
            }

            Column {
                id: lines
                x: 32; y: 160
                width: 600

                Heading { visible: Media.here; t: root.s; text: Media.playing ? "now playing" : "paused"; note: Media.time }
                Item {
                    visible: Media.here
                    width: parent.width; height: 44
                    Display { t: root.s; y: 6; width: keys.x - 20; elide: Text.ElideRight; text: Media.title; color: Media.playing ? root.c.fg : root.c.muted; font.pixelSize: 32 }
                    Row {
                        id: keys
                        anchors { right: parent.right; rightMargin: 8 }
                        spacing: 10
                        Press { t: root.s; height: 36; on: true; text: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                        Press { visible: Media.canNext; t: root.s; height: 36; text: "next"; onClicked: Media.next() }
                    }
                }

                Heading { t: root.s; text: "sound"; note: Audio.name(Audio.speaker) || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("Outputs", this) }
                Mixer { t: root.s; node: Audio.speaker; label: "vol" }
                Mixer { t: root.s; node: Audio.microphone; label: "mic" }
                Item {
                    visible: Switches.tools.includes("ddcutil") && !root.guest
                    width: parent.width; height: 34
                    Mono { t: root.s; anchors.verticalCenter: parent.verticalCenter; text: "light"; color: root.c.muted }
                    Track { t: root.s; anchors { left: parent.left; leftMargin: 56; right: parent.right; rightMargin: 104; verticalCenter: parent.verticalCenter } visible: Brightness.here; count: 20; value: Brightness.value; onMoved: v => Brightness.put(v) }
                    Mono { t: root.s; visible: !Brightness.here; x: 56; anchors.verticalCenter: parent.verticalCenter; text: Brightness.note }
                    Mono { t: root.s; visible: Brightness.here; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(100 * Brightness.value) + "%" }
                }
                // The programs that play, three at a time. The size is set once: a short sound must not move the switches under the pointer.
                ListView {
                    property int room: 1
                    Component.onCompleted: room = Math.max(1, Math.min(3, Audio.programs.length))
                    width: parent.width
                    height: room * 34
                    visible: !root.guest
                    Mono { visible: !parent.count; t: root.s; anchors.verticalCenter: parent.verticalCenter; text: "no app is playing"; color: root.c.muted }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Mixer {
                        required property var modelData
                        width: ListView.view.width
                        t: root.s
                        node: modelData
                        side: 150
                        label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
                    }
                }

                Heading { t: root.s; text: "switches"; note: Switches.here.filter(s => s.on).length + " on" }
                Grid {
                    x: 8
                    columns: 2
                    columnSpacing: 18
                    rowSpacing: 10
                    Repeater {
                        model: Switches.here
                        Tile {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            t: root.s
                            one: modelData
                            width: 283
                            opens: behind !== ""
                            onMore: root.more(behind, tile)
                        }
                    }
                }

                Heading { visible: Switches.profiles.length > 0 && !root.guest; t: root.s; text: "power profile"; note: Switches.profiles.find(p => p.name === Switches.profile)?.text ?? "" }
                Row {
                    visible: !root.guest
                    x: 8
                    spacing: 12
                    Repeater {
                        model: Switches.profiles
                        Press { required property var modelData; t: root.s; width: (584 + 12) / Switches.profiles.length - 12; height: 36; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                    }
                }

                Heading { t: root.s; text: "calendar"; note: month.plan || month.name; opens: month.turn !== 0; onClicked: month.turn = 0 }
                Month { id: month; t: root.s; width: parent.width; row: 32 }

                Heading { t: root.s; text: "focus"; note: Pomodoro.today + " today" }
                Item {
                    width: parent.width; height: 84
                    Slant { lean: 0.1405; width: 220; height: 84; Display { t: root.s; text: Pomodoro.time; font.pixelSize: 84; color: Pomodoro.running ? root.c.accText : root.c.fg } }
                    Row {
                        x: 244; y: 10
                        spacing: 22
                        Chip { t: root.s; size: 14; key: root.guest ? Pomodoro.running ? "pause" : "start" : "space"; label: root.guest ? "" : Pomodoro.running ? "pause" : "start"; fill: root.c.acc; button: true; onClicked: Pomodoro.toggle() }
                        Chip { visible: Pomodoro.begun; t: root.s; size: 14; key: root.guest ? "again" : "r"; label: root.guest ? "" : "from the start"; button: true; onClicked: Pomodoro.reset() }
                    }
                    Mono { t: root.s; x: 246; y: 48; text: Pomodoro.about; color: root.c.muted }
                }

                Heading { id: news; visible: Updates.here && (!root.guest || Updates.list.length > 0); t: root.s; text: "updates"; note: Updates.busy ? "looking…" : Updates.state === "failed" ? "could not look" : Updates.list.length ? Updates.list.length + " waiting" : Updates.state ? "all up to date" : ""; opens: Updates.list.length > 0; onClicked: root.more("Pending", this) }
                Row {
                    visible: Updates.here && Updates.list.length > 0
                    height: 28
                    spacing: 14
                    Mono {
                        t: root.s
                        readonly property int more: Updates.list.length - 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 400)
                        elide: Text.ElideRight
                        color: root.c.muted
                        text: Updates.list.slice(0, 2).map(u => u.name).join(", ") + (more > 0 ? " and " + more + " more" : "")
                    }
                    Chip { t: root.s; size: 14; key: root.guest ? "update" : "u"; label: root.guest ? "" : "in a terminal"; button: true; onClicked: { Updates.install(); if (root.guest) Command.done() } }
                }

                Heading { t: root.s; text: "session"; note: "all settings"; opens: true; onClicked: Settings.show() }
                Row {
                    x: 8
                    spacing: 10
                    Repeater {
                        model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                        Press { required property var modelData; t: root.s; width: 108; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); if (root.guest) Command.done(); Switches.lock() } }
                    }
                }
            }

            // name plate, and what the last press did
            Slant {
                x: 34; y: root.guest ? 62 : 76
                width: title.width + 56; height: 86
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.fg }
                Row {
                    id: title
                    x: 28; y: 6
                    spacing: 14
                    Display { t: root.s; text: "config"; color: root.c.bg; font.pixelSize: 76 }
                    Text { y: 26; text: "設定"; color: root.c.bg; font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 28 } }
                }
            }
            Slant {
                visible: Switches.said
                x: 640 - width; y: 104
                width: Math.min(270, told.implicitWidth + 32); height: 44
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.deep; border { width: 3; color: root.c.fg } }
                Mono { id: told; t: root.s; up: true; anchors.centerIn: parent; width: Math.min(implicitWidth, 238); elide: Text.ElideRight; text: Switches.said; font.bold: true }
            }
        }

        // what is behind a line
        Item {
            visible: root.drawer
            x: frame.x - 566
            y: Math.max(110, Math.min(1420 - height, root.drawerY - 30))
            width: 500
            height: 76 + inside.height
            Rectangle { x: -14; y: 14; width: parent.width; height: parent.height; color: root.c.deep }
            Rectangle { anchors.fill: parent; color: root.c.bg; border { width: 4; color: root.c.fg } }
            MouseArea { anchors.fill: parent }
            Loader {
                id: inside
                x: 34; y: 44
                width: 432
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.s, width: 432 }); else inside.source = "" } }
            }
            Label { x: 20; y: -20; t: root.s; text: ({ Networks: "network", Devices: "bluetooth", Outputs: "sound", Pending: "updates" })[root.drawer] ?? ""; japanese: ({ Networks: "回線", Devices: "無線", Outputs: "音", Pending: "更新" })[root.drawer] ?? "" }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.s; x: root.wide - 800; y: 800; width: 700 }
    }
}
