import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// "config": what is changed from day to day, on four bands at the right that slid apart: wound, tape, wound, tape.
// Super+X or the bar opens it; Esc or a click elsewhere closes it. What is behind a line opens beside it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    // The parts read their colours from `dark`: once for the tape and once for the wound.
    readonly property var tape: Object.assign({}, t, { dark: Object.assign({}, c, { fg: c.onTape, muted: c.grey, card: c.tape, cast: 0 }) })
    readonly property var wound: Object.assign({}, t, { dark: Object.assign({}, c, { fg: c.ink, muted: c.dim, card: c.void, cast: light ? 0 : 3, plate: c.ink, onPlate: light ? "#ffffff" : c.void, hot: light ? c.hot : "#000000" }) })
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 1300)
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
    margins.bottom: bar.exclusiveZone
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }

    component Burnt: Dot { t: root.t; height: 40; color: root.c.ink; cast: root.light ? 0 : 3 }
    component Cap: Key { t: root.t; ink: root.c.onTape; back: root.c.tape; size: 22; button: true }
    component Band: Item {
        id: band
        property bool red: false
        property int slid: 0
        width: 720
        Rectangle { visible: band.red; x: band.slid; width: parent.width - x; height: parent.height; color: root.c.void }
        Slab { visible: !band.red; t: root.t; c: root.c; x: band.slid; width: parent.width - x; height: parent.height }
    }
    component Gap: Item {
        property int from: 0
        property int row: 0
        width: 720; height: 10
        Rectangle { anchors.fill: parent; color: root.light ? root.c.rim : "#000000" }
        Rip { t: root.t; dark: root.light; y: 2; width: parent.width; from: parent.from; row: parent.row }
    }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Item {
        id: page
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

        Column {
            id: sheet
            x: root.wide - 720
            width: 720
            NumberAnimation { id: slide; target: sheet; property: "x"; from: root.wide - 480; to: root.wide - 720; duration: 120; easing.type: Easing.OutQuad }

            // ---- sound
            Band {
                red: true; slid: 24
                height: 68 + sound.height + 16
                MouseArea { anchors.fill: parent }    // a click beside a button is not a click elsewhere
                Burnt { id: name; x: 72; y: 8; height: 60; text: "config"; font.pixelSize: 48 }
                Burnt { anchors { left: name.right; leftMargin: 18 } y: 8; height: 60; text: "設定"; font.pixelSize: 32 }
                Key { id: settings; t: root.t; ink: root.c.ink; back: root.c.void; button: true; x: 690 - width; y: 20; height: 36; text: "settings"; onClicked: { root.leave(); Settings.show() } }
                // what the last press did
                Item {
                    visible: !!Switches.said
                    x: settings.x - 16 - width; y: 18
                    width: Math.min(270, told.implicitWidth + 28); height: 40
                    Rectangle { x: 5; y: 5; width: parent.width; height: parent.height; color: root.light ? root.c.hot : "#000000" }
                    Rectangle { anchors.fill: parent; color: root.c.ink }
                    Dot { id: told; t: root.t; x: 14; width: parent.width - 28; height: parent.height; text: Switches.said; color: root.light ? "#ffffff" : root.c.void }
                }
                Column {
                    id: sound
                    x: 72; y: 64
                    width: 618
                    Heading { t: root.wound; text: "sound"; note: Audio.name(Audio.speaker) || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("Outputs", this) }
                    Mixer { t: root.wound; node: Audio.speaker; label: "vol" }
                    Mixer { t: root.wound; node: Audio.microphone; label: "mic" }
                    Item {
                        visible: Switches.tools.includes("ddcutil")
                        width: parent.width; height: 40
                        Burnt { text: "light"; color: root.c.dim }
                        Fader { visible: Brightness.here; t: root.wound; x: 80; width: parent.width - x - 90; anchors.verticalCenter: parent.verticalCenter; value: Brightness.value; onMoved: v => Brightness.put(v) }
                        Burnt { visible: !Brightness.here; x: 80; text: Brightness.note }
                        Burnt { visible: Brightness.here; anchors.right: parent.right; text: Math.round(100 * Brightness.value) + "%" }
                    }
                    // what plays
                    Item {
                        visible: Media.here
                        width: parent.width; height: 44
                        Burnt { width: parent.width - turns.width - 16; text: (Media.playing ? "▸ " : "▯ ") + Media.title + (Media.artist ? " · " + Media.artist : ""); color: Media.playing ? root.c.ink : root.c.dim }
                        Row {
                            id: turns
                            anchors.right: parent.right
                            spacing: 10
                            Key { t: root.t; ink: root.c.ink; back: root.c.void; button: true; size: 22; y: 4; text: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                            Key { visible: Media.canNext; t: root.t; ink: root.c.ink; back: root.c.void; button: true; size: 22; y: 4; text: "next"; onClicked: Media.next() }
                        }
                    }
                    // The programs that play, three at a time. The size is set once: a short sound must not move the switches under the pointer.
                    ListView {
                        property int room: 1
                        Component.onCompleted: room = Math.max(1, Math.min(3, Audio.programs.length))
                        width: parent.width
                        height: room * 40
                        Burnt { visible: !parent.count; text: "no app is playing"; color: root.c.dim }
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: ScriptModel { values: Audio.programs }
                        delegate: Mixer {
                            required property var modelData
                            width: ListView.view.width
                            t: root.wound
                            node: modelData
                            side: 176
                            label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
                        }
                    }
                }
            }
            Gap { from: 300; row: 2 }

            // ---- switches
            Band {
                height: 334
                MouseArea { anchors.fill: parent }
                Column {
                    x: 72
                    width: 618
                    Heading { t: root.tape; text: "switches"; note: Switches.here.filter(s => s.on).length + " on" }
                    Grid {
                        columns: 2
                        columnSpacing: 18; rowSpacing: 12
                        Repeater {
                            model: Switches.here
                            Tile {
                                id: tile
                                required property var modelData
                                readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                                t: root.tape
                                one: modelData
                                width: 300
                                opens: behind !== ""
                                onMore: root.more(behind, tile)
                            }
                        }
                    }
                }
            }
            Gap { from: 1500; row: 4 }

            // ---- power profile and the month
            Band {
                red: true; slid: 40
                height: days.height + 16
                MouseArea { anchors.fill: parent }
                Column {
                    id: days
                    x: 72
                    width: 618
                    Heading { visible: Switches.profiles.length > 0; t: root.wound; text: "power profile"; note: Switches.profiles.find(p => p.name === Switches.profile)?.text ?? "" }
                    Row {
                        spacing: -2
                        Repeater {
                            model: Switches.profiles
                            Key { required property var modelData; t: root.t; ink: root.c.ink; back: root.light ? "#ffffff" : root.c.void; size: 24; button: true; width: (618 - 2) / Switches.profiles.length + 2; height: 38; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                        }
                    }
                    Heading { t: root.wound; text: "calendar"; note: month.plan || month.name; opens: month.turn !== 0; onClicked: month.turn = 0 }
                    Calendar { id: month; t: root.wound; width: parent.width; row: 29 }
                }
            }
            Gap { from: 700; row: 5 }

            // ---- focus, updates, power
            Band {
                slid: 10
                height: Math.max(310, page.height - y)
                MouseArea { anchors.fill: parent }
                Column {
                    x: 72
                    width: 618
                    Heading { t: root.tape; text: "focus"; note: Pomodoro.today + " today" }
                    Item {
                        width: parent.width; height: 72
                        Dot { t: root.t; height: 68; text: Pomodoro.time; color: Pomodoro.running ? root.c.acid : root.c.onTape; font.pixelSize: 80 }
                        Row {
                            x: 240; y: 0
                            spacing: 12
                            Cap { on: Pomodoro.running; text: Pomodoro.running ? "space · pause" : "space · start"; onClicked: Pomodoro.toggle() }
                            Cap { visible: Pomodoro.begun; text: "r · start over"; onClicked: Pomodoro.reset() }
                        }
                        Dot { t: root.t; x: 240; y: 36; height: 32; font.pixelSize: 22; color: root.c.grey; text: Pomodoro.about }
                    }
                    Heading { visible: Updates.here; t: root.tape; text: "updates"; note: Updates.busy ? "looking…" : Updates.state === "failed" ? "could not look" : Updates.list.length ? Updates.list.length + " waiting" : Updates.state ? "all up to date" : ""; opens: Updates.list.length > 0; onClicked: root.more("Pending", this) }
                    Item {
                        visible: Updates.here
                        width: parent.width; height: 36
                        Dot {
                            readonly property int more: Updates.list.length - 2
                            t: root.t; height: 32; font.pixelSize: 22; color: root.c.grey
                            width: parent.width - (install.visible ? install.width + 16 : 0)
                            text: Updates.list.length ? Updates.list.slice(0, 2).map(u => u.name).join(", ") + (more > 0 ? " and " + more + " more" : "") : Updates.busy ? "looking for updates" : Updates.state === "failed" ? "no answer, it asks again when this opens" : "nothing to install"
                        }
                        Cap { id: install; visible: Updates.list.length > 0; anchors.right: parent.right; text: "u · in a terminal"; onClicked: Updates.install() }
                    }
                    Heading { t: root.tape; text: "power"; note: "asks first" }
                    Row {
                        spacing: -2
                        Repeater {
                            model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                            Cap { required property var modelData; width: 125.2; height: 40; size: 22; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); Switches.lock() } }
                        }
                    }
                }
            }
        }

        // what is behind a line
        Item {
            visible: root.drawer
            x: Math.max(8, root.wide - 720 - width - 14)
            y: Math.max(16, Math.min(page.height - 16 - height, root.drawerY - 16))
            width: 540
            height: inside.height + 86
            Rectangle { x: 13; y: 13; width: parent.width - 13; height: parent.height - 13; color: root.light ? root.c.hot : "#000000" }
            Rectangle { width: parent.width - 10; height: parent.height - 10; color: root.c.plate }
            Slab { t: root.t; c: root.c; x: 3; y: 47; width: parent.width - 16; height: parent.height - 60 }
            MouseArea { anchors.fill: parent }
            Dot { t: root.t; x: 16; height: 47; text: ({ Networks: "network", Devices: "bluetooth", Outputs: "sound", Pending: "updates" })[root.drawer] ?? ""; color: root.c.onPlate; font.pixelSize: 32 }
            Loader {
                id: inside
                x: 24; y: 58
                width: 482
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.tape, width: 482 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: !!Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: Object.assign({}, root.t, { dark: root.c }); y: 500; width: root.wide > 1600 ? root.wide - 720 : root.wide }
    }
}
