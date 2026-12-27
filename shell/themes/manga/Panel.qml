import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// "config": what is changed from day to day, a column of ink panels at the right edge of the page. Super+X or a click in
// the head opens it; Esc or a click elsewhere closes it. What is behind a line opens beside it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: screen.height / 1440
    readonly property real wide: screen.width / unit
    readonly property bool guest: Busy.sheet !== "config"
    readonly property int broad: guest ? 530 : 640       // beside the launcher there is less room
    property string drawer: ""           // Networks, Devices, Outputs or Pending
    property real drawerY: 0
    property var asked: Qt.point(0, 0)   // the place that was clicked last: the balloon points there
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
    Region { id: column; item: strip }

    FileView { id: uptime; path: root.guest ? "/proc/uptime" : ""; blockLoading: true }
    readonly property string up: {
        const minutes = Math.floor(parseFloat(uptime.text()) / 60), d = Math.floor(minutes / 1440), h = Math.floor(minutes / 60) % 24;
        return "up " + (d ? `${d} d ${h} h` : h ? `${h} h` : `${minutes} min`);
    }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 52 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: true } }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    component Box: Rectangle {
        id: box
        property alias title: tag.text
        property string note
        property bool link: false
        property int from: 44          // where the inside begins
        default property alias content: inside.data
        signal opened
        width: root.broad
        height: from + inside.childrenRect.height + 20
        color: root.s.bg
        border { width: 4; color: root.s.fg }
        MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere
        Tag { id: tag; visible: text !== ""; s: root.s }
        Mono {
            anchors { right: parent.right; rightMargin: 24 }
            y: 12
            width: Math.min(implicitWidth, parent.width - tag.width - 60)
            s: root.s
            color: over.containsMouse ? root.s.accText : root.s.muted
            font { pixelSize: 16; bold: box.link }
            text: box.note + (box.link ? " ›" : "")
            MouseArea { id: over; anchors { fill: parent; margins: -8 } enabled: box.link; hoverEnabled: enabled; onClicked: box.opened() }
        }
        Column { id: inside; x: 24; y: box.from; width: parent.width - 48 }
    }

    Item {
        id: sheet
        width: root.wide
        height: 1368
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
        HoverHandler { id: hand }

        Column {
            id: strip
            x: root.wide - width - 40; y: root.guest ? 34 : 18
            width: root.broad
            spacing: 16
            scale: Math.min(1, (root.guest ? 1290 : 1332) / height)
            transformOrigin: Item.TopRight

            Box {
                title: "sound"
                note: Audio.name(Audio.speaker) || "no output"
                link: Audio.speakers.length + Audio.microphones.length > 0
                onOpened: root.more("Outputs", this)
                Item {
                    visible: Media.here
                    width: parent.width; height: 48
                    Serif { anchors { left: parent.left; right: keys.left; rightMargin: 14; verticalCenter: parent.verticalCenter } s: root.s; color: Media.playing ? root.s.fg : root.s.muted; font.pixelSize: 21; text: [Media.title, Media.artist].filter(part => part).join(", ") }
                    Row {
                        id: keys
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Key { s: root.s; button: true; on: Media.playing; text: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                        Key { s: root.s; button: true; visible: Media.canNext; text: "next"; onClicked: Media.next() }
                    }
                }
                Level { s: root.s; visible: !!node; node: Audio.speaker; label: "vol" }
                Level { s: root.s; visible: !!node; node: Audio.microphone; label: "mic" }
                Level { s: root.s; visible: Switches.tools.includes("ddcutil"); label: "light"; value: Brightness.value; note: Brightness.note; onMoved: v => Brightness.put(v) }
                // The programs that play. The size is set once: a short sound must not move the switches under the pointer.
                ListView {
                    visible: !root.guest
                    property int room: 1
                    Component.onCompleted: room = Math.max(1, Math.min(2, Audio.programs.length))
                    width: parent.width
                    height: room * 36
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Level {
                        required property var modelData
                        width: ListView.view.width
                        s: root.s
                        node: modelData
                        side: 190
                        label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
                    }
                    Mono { visible: !parent.count; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: "no app is playing" }
                }
            }
            Box {
                title: "switches"
                note: Switches.said || Switches.here.filter(s => s.on).length + " on"
                from: 46
                Grid {
                    columns: 3
                    columnSpacing: 10; rowSpacing: 10
                    Repeater {
                        model: Switches.here
                        Flip {
                            id: flip
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            s: root.s
                            one: modelData
                            width: root.guest ? 154 : 190
                            opens: behind !== ""
                            onMore: root.more(behind, flip)
                        }
                    }
                    Rectangle {
                        visible: Switches.profiles.length > 0
                        id: power
                        width: root.guest ? 154 : 190; height: 86
                        color: "transparent"
                        border { width: 3; color: root.s.fg }
                        Dela { x: 14; y: 12; head: true; s: root.s; font { family: root.s.hand; pixelSize: 20 } text: "power" }
                        Row {
                            x: 12; y: 46
                            spacing: 5
                            Repeater {
                                model: Switches.profiles
                                Key { required property var modelData; s: root.s; width: (power.width - 19) / Switches.profiles.length - 5; height: 28; size: root.guest ? 11 : 13; border.width: 2; button: true; on: modelData.name === Switches.profile; text: ({ saver: "low", balanced: "mid", fast: "max" })[modelData.name] ?? modelData.name; onClicked: Switches.setProfile(modelData.name) }
                            }
                        }
                    }
                }
            }
            Box {
                title: month.name
                note: month.plan || (month.turn ? "back to today" : "week " + month.thisWeek)
                link: month.turn !== 0 && !month.plan
                onOpened: month.turn = 0
                Month { id: month; s: root.s; width: parent.width; row: 36 }
                Item {
                    readonly property var due: Todo.tasks.filter(task => task.when && task.when >= new Date(new Date().setHours(0, 0, 0, 0))).sort((a, b) => a.when - b.when).slice(0, 2)
                    width: parent.width; height: 62
                    Repeater {
                        model: parent.due.length ? parent.due : [{ what: "nothing planned" }]
                        Item {
                            required property var modelData
                            required property int index
                            y: 10 + 27 * index
                            width: parent.width
                            Mono { width: parent.width - on.width - 20; s: root.s; color: modelData.when ? root.s.fg : root.s.muted; font.pixelSize: 16; text: modelData.what }
                            Mono { id: on; anchors.right: parent.right; s: root.s; color: root.s.muted; font.pixelSize: 16; text: modelData.when ? Settings.date(modelData.when, "ddd d").toLowerCase() + (modelData.time ? " " + Settings.time(modelData.when) : "") : "" }
                        }
                    }
                }
            }
            Box {
                title: "machine"
                note: root.guest ? root.up : Stats.memoryAll ? Stats.memory.toFixed(1) + " of " + Math.round(Stats.memoryAll) + " gb" : ""
                Level { s: root.s; fixed: true; visible: !isNaN(Stats.cpu); label: "cpu"; value: Stats.cpu / 100; unit: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°" }
                Level { s: root.s; fixed: true; visible: !isNaN(Stats.gpu); label: "gpu"; value: Stats.gpu / 100; unit: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°" }
                Item {
                    width: parent.width; height: 58
                    Dela { id: left_; visible: !root.guest || Pomodoro.begun; y: 14; s: root.s; color: Pomodoro.running ? root.s.accText : root.s.fg; font.pixelSize: 34; text: Pomodoro.time }
                    Column {
                        x: left_.visible ? left_.width + 16 : 0; y: 8
                        Serif { s: root.s; font.pixelSize: 19; text: Pomodoro.resting ? "a break" : Pomodoro.plain ? "timer" : "focus timer" }
                        Mono { s: root.s; color: root.s.muted; font.pixelSize: 15; text: (!left_.visible ? Pomodoro.work / 60 + " min, " : "") + Pomodoro.about + (root.guest ? "" : " · " + Pomodoro.today + " today") }
                    }
                    Row {
                        anchors.right: parent.right; y: 12
                        spacing: 8
                        Key { s: root.s; button: true; visible: Pomodoro.begun; text: "again"; onClicked: Pomodoro.reset() }
                        Key { s: root.s; button: true; on: Pomodoro.running; text: Pomodoro.running ? "pause" : "start"; onClicked: Pomodoro.toggle() }
                    }
                }
                Item {
                    id: updates
                    visible: Updates.here
                    // The bar and the page ask for the list itself.
                    Component.onCompleted: if (!root.guest && Busy.part === "updates" && Updates.list.length) Qt.callLater(() => root.more("Pending", updates))
                    width: parent.width; height: 56
                    Poly { points: [[0, 1], [parent.width, 1]]; stroke: root.s.muted; thick: 2; dashed: true }
                    Column {
                        y: 8
                        width: parent.width - (root.guest ? 120 : 220)
                        Serif { width: parent.width; s: root.s; font.pixelSize: 19; text: Updates.list.length ? Updates.list.length + (Updates.list.length === 1 ? " update waiting" : " updates waiting") : Updates.busy ? "looking for updates" : Updates.state === "failed" ? "could not look for updates" : Updates.state ? "everything is up to date" : "updates: not looked yet" }
                        Mono { visible: Updates.list.length > 0; width: parent.width; s: root.s; color: root.s.muted; font.pixelSize: 15; text: Updates.list.slice(0, 3).map(u => u.name).join(" · ") }
                    }
                    Row {
                        visible: Updates.list.length > 0
                        anchors.right: parent.right; y: 12
                        spacing: 8
                        Key { visible: !root.guest; s: root.s; button: true; text: "list"; onClicked: root.more("Pending", updates) }
                        Key { s: root.s; button: true; on: true; text: "update"; onClicked: Updates.install() }
                    }
                }
            }
            Box {
                title: "session"
                note: "all settings"
                link: true
                onOpened: Settings.show()
                Row {
                    spacing: 8
                    Repeater {
                        model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                        Key { required property var modelData; s: root.s; button: true; size: root.guest ? 12 : 14; width: (root.broad - 48 - 32) / 5; height: 50; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); Switches.lock() } }
                    }
                }
            }
        }

        // what is behind a line
        Item {
            id: beside
            visible: root.drawer
            x: strip.x - width - 36
            y: Math.max(18, Math.min(1330 - height, root.drawerY - 40))
            width: 500
            height: inside.height + 66
            Rectangle { x: 14; y: 14; width: parent.width; height: parent.height; color: root.s.acc }
            Rectangle { anchors.fill: parent; color: root.s.bg; border { width: 5; color: root.s.fg } }
            MouseArea { anchors.fill: parent }
            Tag { s: root.s; spot: true; text: ({ Networks: "network", Devices: "bluetooth", Outputs: "sound", Pending: "updates" })[root.drawer] ?? "" }
            Loader {
                id: inside
                x: 26; y: 42
                width: parent.width - 52
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { s: root.s, width: inside.width }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Connections { target: Switches; function onAskChanged() { if (Switches.ask) root.asked = Qt.point(hand.point.position.x, hand.point.position.y) } }
        Ask {
            id: ask
            s: root.s
            x: (root.drawer ? beside.x : strip.x) - width - 70; y: 560
            width: 600
            // Toward the button, as far as the edge of its panel.
            tip: Qt.point(width + 56, Math.max(20, Math.min(230, root.asked.y - y)))
        }
    }
}
