import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// "config": what is changed from day to day, on one sheet at the right with the whole grey scale of the card down its
// edge. Super+X or the bar opens it; Esc or a click elsewhere closes it. What is behind a line opens beside it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var lent: Object.assign({}, t, { dark: c })       // the parts read their colours from `dark`
    readonly property real unit: screen.height / 1440
    readonly property real wide: screen.width / unit
    property string drawer: ""           // Networks, Devices, Outputs or Pending
    property real drawerY: 0
    property real openedAt: Date.now()

    function more(name, item) {
        drawerY = item.mapToItem(page, 0, 0).y;
        drawer = drawer === name ? "" : name;
    }
    function leave() { if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: { Updates.look(); Brightness.look(); if (Look.motion !== "none") slide.start() }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: 40 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }

    component Head: Heading { t: root.lent }
    component Small: Mono { t: root.t; height: 38; color: root.c.muted; font.pixelSize: 17 }
    component Cap: Key { t: root.t; ink: root.c.fg; size: 18; button: true }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Item {
        id: page
        width: root.wide
        height: 1400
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

        Rectangle {
            id: sheet
            x: root.wide - width
            width: 660; height: 1400
            color: root.c.bg
            NumberAnimation { id: slide; target: sheet; property: "x"; from: root.wide - 460; to: root.wide - 660; duration: 120; easing.type: Easing.OutQuad }
            MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere

            // the grey scale
            Rectangle { width: 40; height: parent.height; color: root.c.slab }
            Column {
                Repeater { model: 8; Rectangle { required property int index; width: 37; height: 175; color: root.t.wedge[Look.light ? "light" : "dark"][index] } }
            }
            Scan { width: 37; height: parent.height; strength: Look.light ? 0.12 : 0.3 }

            Strip { t: root.t; c: root.c; light: Look.light; x: 40; width: 620; on: true; mark: "≡"; name: "config"; title: "設定"; note: "super + x" }

            // what the last press did
            Anton { id: big; t: root.t; x: 70; y: 54; text: "config"; color: root.c.fg; font { pixelSize: 76; capitalization: Font.AllUppercase; letterSpacing: 1 } }
            Rectangle {
                visible: !!Switches.said
                x: 630 - width; y: 78
                width: Math.min(560 - big.width - 24, told.implicitWidth + 28); height: 38
                color: root.c.acc
                Mono { id: told; t: root.t; x: 14; width: parent.width - 28; height: parent.height; text: Switches.said; color: "#0a0a08"; font { pixelSize: 17; bold: true } }
            }

            Column {
                x: 70; y: 132
                width: 560

                Head { text: "sound"; note: Audio.name(Audio.speaker) || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("Outputs", this) }
                Mixer { t: root.lent; node: Audio.speaker; label: "vol" }
                Mixer { t: root.lent; node: Audio.microphone; label: "mic" }
                Item {
                    visible: Switches.tools.includes("ddcutil")
                    width: parent.width; height: 38
                    Small { text: "light" }
                    Fader { visible: Brightness.here; t: root.t; x: 70; width: parent.width - x - 84; anchors.verticalCenter: parent.verticalCenter; value: Brightness.value; onMoved: v => Brightness.put(v) }
                    Small { visible: !Brightness.here; x: 70; text: Brightness.note; color: root.c.fg }
                    Small { visible: Brightness.here; anchors.right: parent.right; text: Math.round(100 * Brightness.value) + "%"; color: root.c.fg; font.bold: true }
                }
                // The programs that play, three at a time. The size is set once: a short sound must not move the switches under the pointer.
                ListView {
                    property int room: 1
                    Component.onCompleted: room = Math.max(1, Math.min(3, Audio.programs.length))
                    width: parent.width
                    height: room * 38
                    Small { visible: !parent.count; text: "no app is playing" }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Mixer {
                        required property var modelData
                        width: ListView.view.width
                        t: root.lent
                        node: modelData
                        side: 170
                        label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
                    }
                }

                Head { text: "switches"; note: Switches.here.filter(s => s.on).length + " on" }
                Grid {
                    columns: 2
                    spacing: 6
                    Repeater {
                        model: Switches.here
                        Tile {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            t: root.lent
                            one: modelData
                            width: 277
                            opens: behind !== ""
                            onMore: root.more(behind, tile)
                        }
                    }
                }

                Head { visible: Switches.profiles.length > 0; text: "power profile"; note: Switches.profiles.find(p => p.name === Switches.profile)?.text ?? "" }
                Row {
                    spacing: -2
                    Repeater {
                        model: Switches.profiles
                        Cap { required property var modelData; width: (560 - 2) / Switches.profiles.length + 2; height: 36; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                    }
                }

                Head { text: "calendar"; note: month.plan || month.name; opens: month.turn !== 0; onClicked: month.turn = 0 }
                Calendar { id: month; t: root.lent; width: parent.width }

                Head { text: "focus"; note: Pomodoro.today + " today" }
                Item {
                    width: parent.width; height: 78
                    Anton { t: root.t; text: Pomodoro.time; color: Pomodoro.running ? root.c.accText : root.c.fg; font.pixelSize: 78 }
                    Row {
                        x: 224; y: 6
                        spacing: 10
                        Cap { on: Pomodoro.running; text: Pomodoro.running ? "space · pause" : "space · start"; onClicked: Pomodoro.toggle() }
                        Cap { visible: Pomodoro.running || Pomodoro.resting || Pomodoro.left < Pomodoro.work; text: "r · from the start"; onClicked: Pomodoro.reset() }
                    }
                    Small { x: 224; y: 42; text: Pomodoro.resting ? "a break of 5 min" : "then a 5 min break" }
                }

                Head { visible: Updates.here; text: "updates"; note: Updates.busy ? "looking…" : Updates.state === "failed" ? "could not look" : Updates.list.length ? Updates.list.length + " waiting" : Updates.state ? "all up to date" : ""; opens: Updates.list.length > 0; onClicked: root.more("Pending", this) }
                Item {
                    visible: Updates.here
                    width: parent.width; height: 34
                    Small {
                        readonly property int more: Updates.list.length - 2
                        height: 30; width: parent.width - (install.visible ? install.width + 16 : 0)
                        text: Updates.list.length ? Updates.list.slice(0, 2).map(u => u.name).join(", ") + (more > 0 ? " and " + more + " more" : "") : Updates.busy ? "looking for updates" : Updates.state === "failed" ? "no answer, it asks again when this opens" : "nothing to install"
                    }
                    Cap { id: install; visible: Updates.list.length > 0; anchors.right: parent.right; text: "u · in a terminal"; onClicked: Updates.install() }
                }

                Head { text: "power"; note: "asks first" }
                Row {
                    spacing: -2
                    Repeater {
                        model: [["lock", ""], ["suspend", "suspend"], ["reboot", "reboot"], ["power off", "poweroff"]]
                        Cap { required property var modelData; width: 141.5; height: 40; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); Switches.lock() } }
                    }
                }
            }
        }

        // what is behind a line
        Item {
            visible: root.drawer
            x: root.wide - 660 - width - 24
            y: Math.max(16, Math.min(1380 - height, root.drawerY - 16))
            width: 512
            height: inside.height + 74
            Rectangle { x: 12; y: 12; width: parent.width; height: parent.height - 12; color: root.c.lifted }
            Rectangle { width: parent.width; height: parent.height - 12; color: root.c.slab }
            Rectangle { x: 3; y: 35; width: parent.width - 6; height: parent.height - 50; color: root.c.bg }
            MouseArea { anchors.fill: parent }
            Strip { t: root.t; c: root.c; light: Look.light; width: parent.width; on: true; mark: "›"; name: ({ Networks: "network", Devices: "bluetooth", Outputs: "sound", Pending: "updates" })[root.drawer] ?? "" }
            Loader {
                id: inside
                x: 22; y: 46
                width: 468
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.lent, width: 468 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: !!Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; x: (root.wide - 660 - width) / 2 - 40; y: 720 - height / 2 }
    }
}
