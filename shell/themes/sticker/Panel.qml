import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// The switches on a long label at the right. Super+X or the sign beside the date opens it, Esc or a click elsewhere closes it.
// Beside the launcher it stands as a guest, see themes/README.md. What is behind a switch opens on a second label.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property bool guest: Busy.sheet !== "config"
    property string drawer: ""           // network, bluetooth, sound or updates
    property real openedAt: Date.now()

    function more(name) { if (guest) return Busy.toggle("config"); drawer = drawer === name ? "" : name }
    function leave() { if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    function done() { leave(); if (guest) Command.done() }
    Component.onCompleted: if (guest) Busy.guest = root; else { Updates.look(); Brightness.look() }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    // The answer needs the keyboard.
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }
    mask: guest ? place : null
    Region { id: place; x: card.x * root.unit; y: 38 * root.unit; width: 740 * root.unit; height: 1316 * root.unit }

    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 40 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }
    FileView { id: os; path: "/etc/os-release"; blockLoading: true; printErrors: false }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    component Button: Key { t: root.t; c: root.c }

    Item {
        id: sheet
        width: root.width / root.unit; height: root.height / root.unit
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

        Label {
            id: card
            x: sheet.width - 34 - width; y: 38
            width: 740; height: 1316
            t: root.t; c: root.c
            stops: true
            coded: true
            // Whose machine this is, or what the last press did.
            title: Switches.said || Quickshell.env("USER") + "@" + (/^ID="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux")
            letters: Switches.said ? 20 : 24
            transform: Translate { NumberAnimation on x { running: Look.motion !== "none" && !root.guest; from: 800; to: 0; duration: 180; easing.type: Easing.OutCubic } }

            Grid {
                x: 20; y: 84
                columns: 4
                rowSpacing: 4
                Repeater {
                    model: [...Switches.here.filter(one => one.name !== "ethernet"), ...Switches.here.filter(one => one.name === "ethernet")]
                    Toggle {
                        required property var modelData
                        readonly property string behind: ({ ethernet: "network", wifi: "network", vpn: "network", bluetooth: "bluetooth" })[modelData.name] ?? ""
                        t: root.t; c: root.c
                        one: modelData
                        opens: behind !== ""
                        onClicked: Switches.press(modelData.name)
                        onMore: root.more(behind)
                    }
                }
            }

            // The rest shares what the switches leave.
            Column {
                id: rest
                x: 20; y: Switches.here.length > 4 ? 496 : 300
                width: 700
                readonly property var shown: [loud, voice, bright, speed, song, tomato, doors].filter(one => one.visible)
                spacing: Math.min(34, (1212 - y - shown.reduce((sum, one) => sum + one.height, 0)) / Math.max(1, shown.length - 1))
                Mixer { id: loud; visible: !!Audio.speaker; t: root.t; c: root.c; node: Audio.speaker; label: "speakers"; detail: (Audio.name(Audio.speaker) || "").toLowerCase() + " ›"; onMore: root.more("sound") }
                Mixer { id: voice; visible: !!Audio.microphone; t: root.t; c: root.c; node: Audio.microphone; sign: "mic"; label: "microphone" }
                Level { id: bright; visible: Switches.tools.includes("ddcutil") && (!root.guest || Brightness.here); t: root.t; c: root.c; sign: "sun"; label: "brightness"; value: Brightness.value; note: Brightness.note ?? ""; onMoved: v => Brightness.put(v) }
                Rectangle {
                    id: speed
                    visible: Switches.profiles.length > 0
                    width: parent.width; height: 54
                    color: root.c.ghost
                    Row {
                        Repeater {
                            model: Switches.profiles
                            Rectangle {
                                id: pace
                                required property var modelData
                                readonly property bool on: modelData.name === Switches.profile
                                width: 700 / Switches.profiles.length; height: 54
                                color: on ? root.c.fg : press.containsMouse ? root.c.raised : "transparent"
                                Txt { t: root.t; anchors.centerIn: parent; text: pace.modelData.name; color: pace.on ? root.c.card : root.c.fg; font { pixelSize: 21; weight: Font.ExtraBold } }
                                MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: Switches.setProfile(pace.modelData.name) }
                            }
                        }
                    }
                }
                Song { id: song; visible: !!Media.player; t: root.t; c: root.c; width: parent.width }
                // The timer, and what waits to be installed.
                Item {
                    id: tomato
                    width: parent.width; height: 70
                    Slap { t: root.t; name: Pomodoro.resting ? "awake" : "timer"; x: -8; y: -8; width: 86 }
                    Big { t: root.t; x: 90; height: 70; width: 142; verticalAlignment: Text.AlignVCenter; text: Pomodoro.time; color: root.c.fg; font.pixelSize: 34; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20 }
                    Row {
                        x: 236; y: 13
                        spacing: 8
                        Button { on: !Pomodoro.running; text: Pomodoro.running ? "pause" : "focus"; onClicked: Pomodoro.toggle() }
                        Button { visible: Pomodoro.begun; sign: "again"; onClicked: Pomodoro.reset() }
                    }
                    Row {
                        visible: Updates.here
                        anchors.right: parent.right
                        height: 70; spacing: 10
                        Slap { t: root.t; name: "box"; anchors.verticalCenter: parent.verticalCenter; width: 78 }
                        Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: Updates.list.length ? Updates.list.length + " new" : Updates.busy ? "looking…" : ({ known: "all new", failed: "no answer" })[Updates.state] ?? "updates"; color: root.c.fg; font { weight: Font.ExtraBold; underline: look.containsMouse } MouseArea { id: look; anchors { fill: parent; margins: -8 } enabled: Updates.list.length > 0; hoverEnabled: enabled; onClicked: root.more("updates") } }
                        Button { visible: Updates.list.length > 0; anchors.verticalCenter: parent.verticalCenter; text: "install"; onClicked: { Updates.install(); if (root.guest) Command.done() } }
                    }
                }
                Row {
                    id: doors
                    spacing: 10
                    Button { width: 345; text: "settings"; onClicked: { root.done(); Settings.show() } }
                    Button { width: 345; text: "shortcuts"; onClicked: { root.leave(); if (root.guest) Command.show("keys"); else Hyprland.dispatch('hl.dsp.event("aryshell command keys")') } }
                }
            }
            Rectangle {
                x: 10; y: parent.height - 86; width: 720; height: 76
                color: root.c.foot
                Row {
                    x: 6
                    Repeater {
                        model: [["lock", "", 112], ["sleep", "suspend", 126], ["log out", "logout", 142], ["restart", "reboot", 144], ["shut down", "poweroff", 184]]
                        Rectangle {
                            id: power
                            required property var modelData
                            width: modelData[2]; height: 76
                            color: at.containsMouse ? root.c.onFoot : "transparent"
                            Txt { t: root.t; anchors.centerIn: parent; text: power.modelData[0]; color: at.containsMouse ? root.c.foot : root.c.onFoot; font { pixelSize: 21; weight: Font.ExtraBold } }
                            MouseArea { id: at; anchors.fill: parent; hoverEnabled: true; onClicked: if (power.modelData[1]) Switches.question(power.modelData[1]); else { root.done(); Switches.lock() } }
                        }
                    }
                }
            }
        }

        // ---- what is behind a switch
        Label {
            visible: root.drawer
            x: card.x - 544; y: 38
            width: 520; height: Math.min(1316, rows.height + 90)
            t: root.t; c: root.c
            stops: true
            title: root.drawer
            MouseArea { x: 460; y: 14; width: 48; height: 48; hoverEnabled: true; onClicked: root.drawer = ""; Rectangle { visible: parent.containsMouse; anchors.fill: parent; color: root.c.onStrip; opacity: 0.2 } Sign { anchors.centerIn: parent; size: 22; weight: 4; name: "x"; color: root.c.onStrip } }
            Loader {
                id: rows
                x: 10; y: 76
                width: 500
                active: root.drawer !== ""
                sourceComponent: Rows { t: root.t; c: root.c; what: root.drawer; most: root.drawer === "sound" ? 700 : 1180 }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; c: root.c; light: Look.light; x: card.x - 584; y: 1354 - height; width: 560 }
    }
}
