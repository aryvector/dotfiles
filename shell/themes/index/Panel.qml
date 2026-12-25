import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// "control": what is changed from day to day, one more page of the site at the right. Super+X or a click in the bar opens
// it; Esc or a click elsewhere closes it. What is behind a line opens beside it. Beside the launcher it stands as a guest, see themes/README.md.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: screen.height / 1440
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
    Component.onCompleted: if (guest) Busy.guest = root; else { Updates.look(); Brightness.look() }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    // A question needs the keys: then it opens alone.
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }
    mask: guest ? place : null
    Region { id: place; x: Math.round((page.x + page.width * (1 - page.scale)) * root.unit); y: Math.round(page.y * root.unit); width: Math.round(page.width * page.scale * root.unit); height: Math.round(page.height * page.scale * root.unit) }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: 52 * unit; bottom: 56 * unit }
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
        width: root.wide
        height: 1332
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
            id: page
            x: root.wide - width - 20; y: 20
            width: 620
            height: Math.max(1292, lines.height + 58)
            scale: Math.min(1, 1292 / height)
            transformOrigin: Item.TopRight
            s: root.s
            crumbs: [Quickshell.env("USER"), "control"]
            note: Switches.said.slice(0, 54) || "super + x"
            closes: !root.guest
            onClosed: root.leave()
            MouseArea { z: -1; anchors.fill: parent }    // a click beside a button is not a click elsewhere

            Column {
                id: lines
                x: 28
                width: parent.width - 56
                component Head: Section { s: root.s; width: parent?.width ?? 0; height: root.guest ? 54 : 46 }
                component Gap: Item { width: 1; height: 9 }

                Head { title: "switches"; count: Switches.here.filter(s => s.on).length + " on"; lit: Switches.here.some(s => s.on) }
                Gap {}
                Grid {
                    columns: 2
                    columnSpacing: 10; rowSpacing: 8
                    Repeater {
                        model: Switches.here
                        Flip {
                            id: flip
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            s: root.s
                            one: modelData
                            width: (lines.width - 10) / 2
                            opens: behind !== ""
                            onMore: root.more(behind, flip)
                        }
                    }
                }

                Head { title: "levels"; count: Audio.name(Audio.speaker) || "no output"; link: Audio.speakers.length + Audio.microphones.length > 0; onOpened: root.more("Outputs", this) }
                Gap {}
                Level { s: root.s; visible: !!node; node: Audio.speaker; label: "volume" }
                Level { s: root.s; visible: !!node; node: Audio.microphone; label: "microphone" }
                Level { s: root.s; visible: Switches.tools.includes("ddcutil") && (!root.guest || Brightness.here); label: "brightness"; value: Brightness.value; note: Brightness.note; onMoved: v => Brightness.put(v) }
                // The programs that play. The size is set once: a short sound must not move the lines under the pointer.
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
                        label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
                    }
                    Mono { visible: !parent.count; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: "no app is playing" }
                }
                Item {
                    visible: Switches.profiles.length > 0 && !root.guest
                    width: parent.width; height: 40
                    Mono { anchors.verticalCenter: parent.verticalCenter; s: root.s; font.pixelSize: 16; text: "power profile" }
                    Row {
                        x: 150
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Repeater { model: Switches.profiles; Pill { required property var modelData; s: root.s; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) } }
                    }
                }

                Head { title: month.name; lit: month.soon > 0 || month.plan; count: month.plan || (month.turn ? "back to today" : month.soon ? month.soon + " in the next 7 days" : "nothing planned"); link: month.turn !== 0 && !month.plan; pages: true; onOpened: month.turn = 0; onTurned: by => month.turn += by }
                Gap {}
                Month { id: month; s: root.s; width: parent.width; row: root.guest ? 33 : 31 }

                Head { title: "weather"; lit: false; count: Weather.now ? "asked at " + Settings.time(new Date(Weather.at)) : "" }
                Item {
                    width: parent.width; height: 56
                    readonly property var says: Weather.text.split(" · ")
                    Serif { id: sky; anchors { bottom: parent.bottom; bottomMargin: 2 } s: root.s; font { pixelSize: Weather.now ? 40 : 32; features: { "lnum": 1 } } text: Weather.now ? parent.says[0].replace(" ", " and ") : Weather.place ? "no answer yet" : "no town yet" }
                    Mono { anchors { right: parent.right; baseline: sky.baseline } width: Math.min(implicitWidth, parent.width - sky.width - 14); s: root.s; color: root.s.muted; font.pixelSize: 16; text: Weather.now ? [Weather.feels && "feels " + Weather.feels, ...parent.says.slice(1, Weather.feels ? 2 : 9)].filter(part => part).join(" · ") : "" }
                    Town { visible: !Weather.now; anchors { right: parent.right; bottom: parent.bottom } width: 250; z: 2; up: true; t: root.t; size: 17 }
                }
                Mono { visible: Weather.days.length > 0; height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: Weather.days.slice(0, 3).map(day => day.at.slice(0, 2) + " " + day.warm + (day.code > 47 ? " " + day.name : "")).join(" · ") }

                Head { title: "focus"; lit: Pomodoro.today > 0; count: Pomodoro.today + " today" }
                Item {
                    width: parent.width; height: 58
                    Serif { id: left_; anchors { bottom: parent.bottom; bottomMargin: 2 } s: root.s; color: Pomodoro.running ? root.s.accText : root.s.fg; font { pixelSize: 40; features: { "lnum": 1 } } text: Pomodoro.time }
                    Mono { anchors { left: left_.right; leftMargin: 18; baseline: left_.baseline } s: root.s; color: root.s.muted; font.pixelSize: 16; text: Pomodoro.about }
                    Row {
                        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 6 }
                        spacing: 8
                        Pill { s: root.s; visible: Pomodoro.begun; text: "from the start"; onClicked: Pomodoro.reset() }
                        Pill { s: root.s; on: true; text: Pomodoro.running ? "pause" : "→ start"; onClicked: Pomodoro.toggle() }
                    }
                }

                Head { id: news; visible: Updates.here; title: "updates"; lit: Updates.list.length > 0; count: Updates.busy ? "looking…" : Updates.state === "failed" ? "could not look" : Updates.list.length || (Updates.state ? "none" : ""); link: Updates.list.length > 0; onOpened: root.more("Pending", this)
                    // From the bar and the dashboard: open at once at what was pressed.
                    Component.onCompleted: if (!root.guest && Busy.part === "updates" && Updates.list.length) Qt.callLater(() => root.more("Pending", news)) }
                Item {
                    visible: Updates.here
                    width: parent.width; height: 48
                    Serif { anchors { left: parent.left; right: install.left; rightMargin: 14; verticalCenter: parent.verticalCenter; verticalCenterOffset: 3 } s: root.s; font.features: { "lnum": 1 }
                        text: Updates.list.length ? Updates.list.length + (Updates.list.length === 1 ? " package waits: " : " packages wait: ") + Updates.list.slice(0, 3).map(u => u.name).join(", ") : Updates.busy ? "asking the mirrors." : Updates.state === "failed" ? "the mirrors did not answer." : Updates.state ? "all up to date." : "not looked yet." }
                    Pill { id: install; anchors { right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: 4 } visible: Updates.list.length > 0; s: root.s; text: "in a terminal"; onClicked: { Updates.install(); if (root.guest) Command.done() } }
                }

                Head { visible: Media.here; title: Media.playing ? "now playing" : "paused"; lit: Media.playing; count: Media.time }
                Item {
                    visible: Media.here
                    width: parent.width; height: 48
                    Serif { anchors { left: parent.left; right: keys.left; rightMargin: 14; verticalCenter: parent.verticalCenter; verticalCenterOffset: 3 } s: root.s; color: Media.playing ? root.s.fg : root.s.muted; text: [Media.title, Media.artist].filter(part => part).join(", ") }
                    Row {
                        id: keys
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: 4 }
                        spacing: 8
                        Pill { s: root.s; on: true; text: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                        Pill { s: root.s; visible: Media.canNext; text: "next"; onClicked: Media.next() }
                    }
                }

                Head { title: "session"; lit: false; count: "all settings"; link: true; onOpened: Settings.show() }
                Gap {}
                Row {
                    spacing: 8
                    Pill { s: root.s; text: "lock"; onClicked: { root.leave(); if (root.guest) Command.done(); Switches.lock() } }
                    Repeater {
                        model: [["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                        Pill { required property var modelData; s: root.s; text: modelData[0]; onClicked: Switches.question(modelData[1]) }
                    }
                }
            }
        }

        // what is behind a line
        Frame {
            id: beside
            visible: root.drawer
            x: page.x - width - 20
            y: Math.max(20, Math.min(1312 - height, root.drawerY - 60))
            width: 520
            height: inside.height + 68
            s: root.s
            crumbs: ["control", ({ Networks: "network", Devices: "bluetooth", Outputs: "sound", Pending: "updates" })[root.drawer] ?? ""]
            closes: true
            onClosed: root.drawer = ""
            MouseArea { z: -1; anchors.fill: parent }
            Loader {
                id: inside
                x: 22; y: 8
                width: parent.width - 44
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { s: root.s, width: inside.width }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { s: root.s; x: (root.drawer ? beside.x : page.x) - width - 20; y: 520; width: 560 }
    }
}
