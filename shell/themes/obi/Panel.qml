import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The colophon, 奥付: the page with the printing details at the back of a book. Sound, switches, calendar, focus, updates,
// the machine and its power. Super+X or a click on the date in the band; Esc or a click elsewhere closes it.
// What is behind a line opens as a leaf in its margin. Beside the index it is a guest: no keys, and nothing that opens.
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
    Region { id: column; item: leaf }

    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: 42 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: true } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true }
    FileView { id: host; path: "/etc/hostname"; blockLoading: true; printErrors: false }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    component Name: Serif { t: root.t; color: root.c.fg; font.pixelSize: 22 }
    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 16 }
    component Button: Key { t: root.t; ink: root.c.fg; faint: root.c.muted; back: root.c.bg; button: true }
    component Section: Head { t: root.t; c: root.c }

    Item {
        id: sheet
        y: root.height - 1388 * root.unit
        width: root.wide
        height: 1388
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

        Item {
            id: leaf
            x: root.wide - 720
            y: 36          // under what the page says at its top
            width: 640; height: 1328
            NumberAnimation on x { running: Look.motion !== "none" && !root.guest; from: root.wide - 560; to: root.wide - 720; duration: 160; easing.type: Easing.OutQuad }
            Rectangle { anchors.fill: parent; color: root.c.card; border { width: 1; color: root.c.rule } }
            MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere

            Column {
                x: 48; y: 44
                width: 544

                Item {
                    width: parent.width; height: 118
                    Serif { t: root.t; text: "Colophon"; color: root.c.fg; font { pixelSize: 60; letterSpacing: -1.2 } }
                    // What the last press did, or whose machine this is.
                    Mono {
                        t: root.t; y: 74
                        width: parent.width - 200
                        readonly property real minutes: parseFloat(uptime.text()) / 60 + 0 * clock.minutes
                        text: Switches.said || Quickshell.env("USER") + "@" + (host.text().trim() || "box") + " · up " + (minutes >= 1440 ? Math.floor(minutes / 1440) + " d " : "") + (minutes >= 60 ? Math.floor(minutes / 60) % 24 + " h" : Math.floor(minutes) + " min")
                        color: Switches.said ? root.c.acc : root.c.muted
                        font { pixelSize: 16; letterSpacing: 0.6 }
                    }
                    Tate { anchors { right: parent.right; rightMargin: 10 } y: 0; size: 40; gap: 0.2; text: "奥付"; color: root.c.fg }
                    Button { anchors { right: parent.right; rightMargin: 72 } y: 68; key: "settings"; onClicked: Settings.show() }
                    Rectangle { y: 116; width: parent.width; height: 2; color: root.c.rule }
                }

                Section { text: "sound"; note: Audio.name(Audio.speaker) || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("Outputs", this) }
                Mixer { t: root.t; c: root.c; node: Audio.speaker; label: "volume" }
                Mixer { t: root.t; c: root.c; node: Audio.microphone; label: "microphone" }
                Level { visible: Switches.tools.includes("ddcutil"); t: root.t; c: root.c; label: "light"; value: Brightness.value; note: Brightness.note ?? ""; onMoved: v => Brightness.put(v) }

                Section { text: "switches"; note: Switches.here.filter(s => s.on).length + " on" }
                Grid {
                    columns: 2
                    columnSpacing: 8; rowSpacing: 8
                    Repeater {
                        model: Switches.here
                        Tile {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            t: root.t; c: root.c
                            one: modelData
                            width: 268
                            opens: behind !== ""
                            onMore: root.more(behind, tile)
                        }
                    }
                }
                Item {
                    visible: Switches.profiles.length > 0
                    width: parent.width; height: 48
                    Name { anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 3 } text: "Power" }
                    Row {
                        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 5 }
                        spacing: 8
                        Repeater {
                            model: Switches.profiles
                            Button { required property var modelData; key: modelData.name; strong: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                        }
                    }
                }

                // ---- the month. The wheel turns the pages; a day under the mouse says what is due on it.
                Section {
                    text: month.name
                    note: month.plan || (month.turn ? "back to today" : "week " + Words.week(clock.date))
                    opens: month.turn !== 0
                    onClicked: month.turn = 0
                    turns: true
                    onTurned: by => month.turn += by
                }
                Month { id: month; t: root.t; c: root.c }
                Item { width: 1; height: 8 }
                Repeater {
                    model: Todo.tasks.filter(task => task.when >= clock.date).sort((a, b) => a.when - b.when).slice(0, month.weeks > 5 ? 1 : 2)
                    Item {
                        id: due
                        required property var modelData
                        width: 544; height: 34
                        Name { y: 6; width: parent.width - date.width - 20; text: due.modelData.what }
                        Small { id: date; anchors.right: parent.right; y: 8; text: Words.when(due.modelData, clock.date, Settings.time(due.modelData.when)) }
                    }
                }
                Item { width: 1; height: 8 }

                Item {
                    width: parent.width; height: 68
                    Dashes { width: parent.width; color: root.c.line }
                    Name { y: 11; text: Pomodoro.resting ? "A break" : Pomodoro.plain ? "Timer" : "Focus timer" }
                    Small { y: 38; text: Pomodoro.begun ? Pomodoro.today + " today" : `${Pomodoro.work / 60} min, then a ${Pomodoro.rest / 60} min break` }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 10
                        Serif { t: root.t; visible: Pomodoro.begun; anchors.verticalCenter: parent.verticalCenter; rightPadding: 8; text: Pomodoro.time; color: Pomodoro.running ? root.c.acc : root.c.fg; font { pixelSize: 40; features: { "tnum": 1, "lnum": 1 } } }
                        Button { visible: Pomodoro.begun; anchors.verticalCenter: parent.verticalCenter; key: "again"; onClicked: Pomodoro.reset() }
                        Button { anchors.verticalCenter: parent.verticalCenter; key: Pomodoro.running ? "pause" : "start"; onClicked: Pomodoro.toggle() }
                    }
                }
                Item {
                    visible: Updates.here
                    width: parent.width; height: 68
                    readonly property int count: Updates.list.length
                    id: updates
                    Dashes { width: parent.width; color: root.c.line }
                    Name { y: 11; text: Updates.busy ? "Looking for updates" : Updates.state === "failed" ? "Could not look for updates" : updates.count ? updates.count + (updates.count === 1 ? " update waiting" : " updates waiting") : Updates.state ? "Nothing to update" : "Updates" ; font.underline: all.containsMouse }
                    Small { y: 38; width: parent.width - 110; text: updates.count ? Updates.list.slice(0, 3).map(u => u.name).join(" · ") : Updates.busy ? "this takes a moment" : Updates.state === "failed" ? "is the network there?" : "everything is up to date" }
                    MouseArea { id: all; width: parent.width - 110; height: parent.height; enabled: updates.count > 0; hoverEnabled: enabled; onClicked: root.more("Pending", updates) }
                    Button { visible: updates.count > 0; anchors { right: parent.right; verticalCenter: parent.verticalCenter } ink: root.c.acc; faint: root.c.acc; key: "update"; onClicked: Updates.install() }
                }

                Item {
                    visible: !!Media.player
                    width: parent.width; height: 66
                    Dashes { width: parent.width; color: root.c.line }
                    Name { y: 11; width: parent.width - 200; text: Media.title; font.italic: true }
                    Small { y: 38; width: parent.width - 200; text: (Media.playing ? "" : "paused · ") + (Media.artist || "a song") }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Button { visible: Media.canPrevious; key: "‹"; onClicked: Media.previous() }
                        Button { key: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                        Button { visible: Media.canNext; key: "next"; onClicked: Media.next() }
                    }
                }
                Dashes { width: parent.width; color: root.c.line }
                Item { width: 1; height: 8 }
                Grid {
                    columns: 2
                    columnSpacing: 28
                    Repeater {
                        model: {
                            const heat = n => isNaN(n) ? "" : " · " + Math.round(n) + "°";
                            return [["cpu", isNaN(Stats.cpu) ? "" : Math.round(Stats.cpu) + "%" + heat(Stats.cpuHeat)], ["gpu", isNaN(Stats.gpu) ? "" : Math.round(Stats.gpu) + "%" + heat(Stats.gpuHeat)],
                                ["mem", Stats.memoryAll ? Stats.memory.toFixed(1) + " / " + Math.round(Stats.memoryAll) + " gb" : ""], ["disk", Stats.diskAll ? Math.round(Stats.disk) + " / " + Math.round(Stats.diskAll) + " gb" : ""]].filter(row => row[1]);
                        }
                        Item {
                            id: fact
                            required property var modelData
                            width: 258; height: 34
                            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: fact.modelData[0]; color: root.c.fg }
                            Mono { t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fact.modelData[1]; color: root.c.muted }
                            Dashes { y: 33; width: parent.width; color: root.c.line }
                        }
                    }
                }
            }

            Row {
                x: 48
                anchors { bottom: parent.bottom; bottomMargin: 26 }
                spacing: 8
                Repeater {
                    model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                    Rectangle {
                        id: power
                        required property var modelData
                        width: 102; height: 44
                        color: "transparent"
                        border { width: 1; color: press.containsMouse ? root.c.fg : root.c.muted }
                        Mono { t: root.t; anchors.centerIn: parent; text: power.modelData[0]; color: root.c.fg; font.pixelSize: 17 }
                        MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: if (power.modelData[1]) Switches.question(power.modelData[1]); else { root.leave(); Switches.lock() } }
                    }
                }
            }
        }

        // what is behind a line
        Rectangle {
            visible: root.drawer
            x: leaf.x - 520
            y: Math.max(32, Math.min(1368 - height, root.drawerY - 60))
            width: 496
            height: inside.y + inside.height + 36
            color: root.c.card
            border { width: 1; color: root.c.rule }
            MouseArea { anchors.fill: parent }
            Serif { t: root.t; x: 40; y: 34; text: ({ Networks: "Network", Devices: "Bluetooth", Outputs: "Sound", Pending: "Updates" })[root.drawer] ?? ""; color: root.c.fg; font { pixelSize: 36; letterSpacing: -0.7 } }
            Text { anchors { right: parent.right; rightMargin: 40 } y: 34; text: ({ Networks: "回線", Devices: "無線", Outputs: "音", Pending: "更新" })[root.drawer] ?? ""; color: root.c.fg; font { family: "Noto Serif CJK JP"; pixelSize: 26 } }
            Rectangle { x: 40; y: 82; width: parent.width - 80; height: 2; color: root.c.rule }
            Loader {
                id: inside
                x: 40; y: 100
                width: 416
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.t, c: Qt.binding(() => root.c), width: 416 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; x: leaf.x - 420; y: 780; width: 560 }
    }
}
