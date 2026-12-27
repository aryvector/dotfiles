import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "words.js" as Words

// The switches: a waffle at the right edge, and jam in every hole that is on. Super+X or the gear in the bar; Esc or a click elsewhere
// closes it. Beside the launcher it stands as a guest, see themes/README.md. The month, the timer and the updates lie next to it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real wide: (screen?.width ?? 2560) / unit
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
    function shut(which) { if (which) Switches.question(which); else { leave(); if (guest) Command.done(); Switches.lock() } }
    Component.onCompleted: if (guest) Busy.guest = root; else { Updates.look(); Brightness.look() }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    // The answer needs the keyboard.
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }
    mask: guest ? place : null
    Region { id: place; x: waffle.x * root.unit; y: waffle.y * root.unit; width: waffle.width * root.unit; height: waffle.height * root.unit }

    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 62 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: host; path: "/proc/sys/kernel/hostname"; blockLoading: true; printErrors: false }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Item {
        id: sheet
        width: root.wide
        height: root.height / root.unit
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

        // ---- beside it: the month, the timer, the updates
        Column {
            visible: !root.guest && root.wide > 1500
            x: waffle.x - 446; y: 74
            spacing: 22
            Paper {
                width: 412; height: 458
                c: root.c; seed: 13; stops: true
                rotation: -1
                Big { t: root.t; x: 28; y: 24; text: Settings.date(days.first, days.turn ? "MMM yyyy" : "MMMM").toLowerCase(); color: root.c.accText; font.pixelSize: 28 }
                Turns { anchors { right: parent.right; rightMargin: 22 } y: 22; t: root.t; c: root.c; away: days.turn !== 0; onTurned: by => days.turn += by; onBack: days.turn = 0 }
                Days { id: days; x: 24; y: 68; t: root.t; c: root.c; width: 364; row: weeks > 5 ? 42 : 50; turns: true; today: clock.date; dates: Todo.tasks.filter(task => task.when) }
                Word {
                    t: root.t
                    x: 28; y: 366; width: parent.width - 56
                    wrapMode: Text.Wrap; maximumLineCount: 3
                    readonly property var due: isNaN(days.hovered) ? [] : days.due(days.hovered)
                    readonly property var next: Todo.next
                    text: due.length ? due.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") : next ? Words.due(next, clock.date, Settings.date) + (next.time ? " " + Settings.time(next.when) : "") + ", " + next.what : "no plans with a date"
                    color: next ? root.c.fg : root.c.muted
                    font.pixelSize: 19
                }
            }
            Paper {
                width: 412; height: 200
                c: root.c; seed: 27; stops: true
                rotation: .8
                Big { t: root.t; x: 28; y: 22; width: 220; text: Pomodoro.resting ? "a break" : Pomodoro.name; color: root.c.accText; font.pixelSize: 26 }
                Word { t: root.t; anchors { right: parent.right; rightMargin: 28 } y: 26; text: Pomodoro.today ? Pomodoro.today + " today" : ""; color: root.c.muted; font.pixelSize: 18 }
                Big { t: root.t; x: 26; y: 56; height: 62; verticalAlignment: Text.AlignVCenter; text: Pomodoro.time; color: root.c.fg; font.pixelSize: 54 }
                Row {
                    anchors { right: parent.right; rightMargin: 26 }
                    y: 66
                    spacing: 10
                    Push { visible: Pomodoro.begun; t: root.t; c: root.c; sign: "again"; size: 21; onClicked: Pomodoro.reset() }
                    Push { t: root.t; c: root.c; size: 21; on: true; text: Pomodoro.running ? "pause" : "start"; onClicked: Pomodoro.toggle() }
                }
                JamBar { x: 28; y: 136; width: 356; height: 28; t: root.t; c: root.c; value: Pomodoro.begun ? Pomodoro.left / Pomodoro.total : 1 }
            }
            Paper {
                id: updates
                visible: Updates.here
                readonly property var list: Updates.list
                width: 412; height: 208
                c: root.c; seed: 35; stops: true
                rotation: -.6
                Big { t: root.t; x: 28; y: 22; text: "updates"; color: root.c.accText; font.pixelSize: 26 }
                Big { t: root.t; anchors { right: parent.right; rightMargin: 28 } y: 22; text: updates.list.length || ""; color: root.c.fg }
                Column {
                    visible: updates.list.length > 0
                    x: 28; y: 60; width: 356
                    spacing: 4
                    Repeater {
                        model: updates.list.slice(0, 2)
                        Word { required property var modelData; t: root.t; width: parent.width; text: modelData.name + " " + modelData.to; color: root.c.fg; font.pixelSize: 18 }
                    }
                }
                Word { visible: !updates.list.length; t: root.t; x: 28; y: 64; width: 240; text: Updates.busy ? "asking the mirrors…" : Updates.state === "failed" ? "no answer. is the network there?" : Updates.state ? "all fresh, nothing to install" : "super + x asks"; wrapMode: Text.Wrap; maximumLineCount: 3; color: root.c.fg }
                Art { visible: !updates.list.length; t: root.t; night: !Look.light; name: "bun"; x: 296; y: 74; width: 84 }
                Row {
                    visible: updates.list.length > 0
                    x: 28; y: 138
                    spacing: 12
                    Push { t: root.t; c: root.c; size: 20; on: true; text: "install"; onClicked: Updates.install() }
                    Push { t: root.t; c: root.c; size: 20; text: "the list"; onClicked: root.more("Pending", updates) }
                }
            }
        }

        Toast {
            id: waffle
            t: root.t; c: root.c
            light: Look.light; square: true; seed: 41
            x: root.wide - 855; y: 66
            width: 800; height: rows.y + rows.height + 52
            NumberAnimation on x { running: Look.motion !== "none"; from: root.wide - 740; to: root.wide - 855; duration: 180; easing.type: Easing.OutBack }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: root.drawer = ""; onWheel: event => event.accepted = true }

            Column {
                id: rows
                x: 60; y: 40
                width: 680
                Item {
                    width: parent.width; height: 82
                    // What the last press did, or whose machine this is.
                    Big { t: root.t; width: 390; height: 58; verticalAlignment: Text.AlignVCenter; text: Switches.said || Quickshell.env("USER") + "@" + host.text().trim(); color: root.c.onToast; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22; font.pixelSize: 38 }
                    Row {
                        anchors.right: parent.right
                        y: 6
                        spacing: 10
                        Push { t: root.t; c: root.c; size: 20; sign: "keys"; text: "keys"; onClicked: { root.leave(); if (root.guest) Command.show("keys"); else Hyprland.dispatch('hl.dsp.event("aryshell command keys")') } }
                        Push { t: root.t; c: root.c; size: 20; sign: "gear"; text: "settings"; onClicked: { root.leave(); if (root.guest) Command.done(); Settings.show() } }
                    }
                }
                // ---- the holes, four in a row
                Grid {
                    columns: 4
                    columnSpacing: 16; rowSpacing: 10
                    Repeater {
                        model: Switches.here
                        Item {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            readonly property bool waits: Switches.pressed === modelData
                            readonly property var says: Words.switches[modelData.name] ?? ["gear", modelData.label]
                            width: 158; height: 192
                            Hole { width: 158; height: 134; t: root.t; c: root.c; on: tile.modelData.on; lit: over.containsMouse; sign: tile.says[0]; opacity: tile.waits ? .5 : 1 }
                            MouseArea { id: over; width: parent.width; height: 134; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton && tile.behind ? root.more(tile.behind, tile) : Switches.press(tile.modelData.name) }
                            Word { t: root.t; y: 137; x: -6; width: parent.width + 12; horizontalAlignment: Text.AlignHCenter; text: tile.says[1] + (tile.behind ? " ›" : ""); color: root.c.onToast; font { pixelSize: 21; underline: open.containsMouse } }
                            Word { t: root.t; y: 164; x: -6; width: parent.width + 12; horizontalAlignment: Text.AlignHCenter; text: tile.waits ? "one moment…" : tile.modelData.detail; color: root.c.onToastSub; font.pixelSize: 16 }
                            MouseArea { id: open; enabled: tile.behind !== ""; y: 134; width: parent.width; height: 54; hoverEnabled: enabled; onClicked: root.more(tile.behind, tile) }
                        }
                    }
                }
                // ---- how loud and how bright
                Item {
                    id: levels
                    readonly property bool light: Switches.tools.includes("ddcutil") && (!root.guest || Brightness.here)     // a guest does not ask the monitor
                    width: parent.width; height: 190
                    Mixer { y: 8; t: root.t; c: root.c; thick: 34; node: Audio.speaker; label: "volume"; sign: Audio.muted ? "mute" : "vol" }
                    Word {
                        t: root.t
                        x: 140; y: 9
                        width: Math.min(implicitWidth, 440)
                        text: (Audio.name(Audio.speaker) || "no output").toLowerCase() + " ›"
                        color: root.c.onToastSub
                        font { pixelSize: 18; underline: out.containsMouse }
                        MouseArea { id: out; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: root.more("Outputs", levels) }
                    }
                    Mixer { y: 98; width: levels.light ? 326 : parent.width; t: root.t; c: root.c; thick: 34; node: Audio.microphone; label: "mic"; sign: muted ? "deaf" : "mic" }
                    Level { visible: levels.light; x: 354; y: 98; width: 326; t: root.t; c: root.c; thick: 34; label: "brightness"; sign: "sun"; value: Brightness.value; note: Brightness.note ?? ""; onMoved: v => Brightness.put(v) }
                }
                // ---- how fast the machine runs
                Item {
                    visible: Switches.profiles.length > 0 && !root.guest
                    width: parent.width; height: 86
                    Row {
                        y: 10
                        spacing: 14
                        Repeater {
                            model: Switches.profiles
                            Push { required property var modelData; t: root.t; c: root.c; big: true; size: 23; width: (680 - 14 * (Switches.profiles.length - 1)) / Switches.profiles.length; height: 60; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                        }
                    }
                }
                // ---- what plays
                Item {
                    visible: !!Media.player
                    width: parent.width; height: 234
                    Paper {
                        id: song
                        y: 10; width: parent.width; height: 208
                        c: root.c; seed: 31
                        rotation: -.6
                        // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
                        readonly property string cover: /^(file:|data:image\/)/.test(Media.player?.trackArtUrl ?? "") ? Media.player.trackArtUrl : ""
                        Rectangle {
                            x: 26; y: 26; width: 156; height: 156; radius: 14
                            color: root.c.raised
                            Image { visible: song.cover; anchors { fill: parent; margins: 2 } source: song.cover; sourceSize: Qt.size(260, 260); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                            Art { visible: !song.cover; t: root.t; night: !Look.light; name: "bun"; anchors.centerIn: parent; width: 100 }
                            Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border { width: 5; color: root.c.line } }
                        }
                        Big { t: root.t; x: 208; y: 32; width: 446; text: Media.title.toLowerCase(); color: root.c.fg; font.pixelSize: 32 }
                        Word { t: root.t; x: 208; y: 78; width: 446; text: (Media.playing ? "" : "paused, ") + (Media.artist || "a song").toLowerCase(); color: root.c.muted }
                        Row {
                            x: 206; y: 124
                            spacing: 12
                            component Knob: Push { t: root.t; c: root.c; size: 24; width: 58; height: 50 }
                            Knob { can: Media.canPrevious; sign: "prev"; onClicked: Media.previous() }
                            Knob { on: true; sign: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                            Knob { can: Media.canNext; sign: "next"; onClicked: Media.next() }
                        }
                        Word { t: root.t; anchors { right: parent.right; rightMargin: 30 } y: 140; text: Media.time; color: root.c.muted; font.pixelSize: 18 }
                    }
                }
                // ---- the end of the day
                Item {
                    width: parent.width; height: 62
                    Row {
                        y: 10
                        spacing: 11
                        Repeater {
                            model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                            Push { required property var modelData; t: root.t; c: root.c; width: 127; height: 52; size: 20; text: modelData[0]; onClicked: root.shut(modelData[1]) }
                        }
                    }
                }
            }
        }

        // ---- what is behind a line
        Paper {
            visible: root.drawer
            x: Math.max(20, waffle.x - 558)
            y: Math.max(66, Math.min(sheet.height - height - 40, root.drawerY - 24))
            width: 530
            height: inside.height + 100
            c: root.c; seed: 53
            stops: true
            Big { t: root.t; x: 32; y: 24; text: ({ Networks: "network", Devices: "bluetooth", Outputs: "sound", Pending: "updates" })[root.drawer] ?? ""; color: root.c.accText; font.pixelSize: 30 }
            Push { t: root.t; c: root.c; anchors { right: parent.right; rightMargin: 24 } y: 22; size: 17; sign: "x"; onClicked: root.drawer = "" }
            Loader {
                id: inside
                x: 32; y: 72
                width: 466
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.t, c: Qt.binding(() => root.c), width: 466 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; c: root.c; x: waffle.x - 570; y: waffle.y + waffle.height - 260; width: 540 }
    }
}
