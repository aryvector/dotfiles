import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// The switches, on a large cushion with her bow. Super+X or the sign beside the time opens it, Esc or a click elsewhere closes
// it. Beside the launcher it stands as a guest, see themes/README.md. What is behind a switch opens on a second cushion.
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
    Region { id: place; x: 50 * root.unit; y: 56 * root.unit; width: 780 * root.unit; height: 1240 * root.unit }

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
    FileView { id: os; path: "/etc/os-release"; blockLoading: true; printErrors: false }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    component Button: Pill { t: root.t; c: root.c }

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

        Cushion {
            id: card
            x: 50; y: 56
            width: 780; height: 1240
            c: root.c
            stops: true
            NumberAnimation on y { running: Look.motion !== "none" && !root.guest; from: 6; to: 56; duration: 180; easing.type: Easing.OutBack }

            Item {
                id: inside
                x: 60; y: 74; width: 660; height: 1106
                // Whose machine this is, or what the last press did.
                Big { t: root.t; width: parent.width - tools.width - 20; text: Switches.said || Quickshell.env("USER") + "@" + (/^ID="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux"); color: Switches.said ? root.c.accText : root.c.fg; font.pixelSize: Switches.said ? 30 : 44; height: 54; verticalAlignment: Text.AlignVCenter }
                Row {
                    id: tools
                    anchors.right: parent.right
                    y: 6; spacing: 12
                    Button { sign: "key"; text: "keys"; onClicked: { root.leave(); if (root.guest) Command.show("keys"); else Hyprland.dispatch('hl.dsp.event("aryshell command keys")') } }
                    Button { sign: "gear"; text: "settings"; onClicked: { root.done(); Settings.show() } }
                }

                Grid {
                    id: switches
                    x: -8; y: 78
                    columns: 4
                    columnSpacing: 12; rowSpacing: 8
                    Repeater {
                        model: Switches.here
                        Fin {
                            required property var modelData
                            readonly property string behind: ({ ethernet: "network", wifi: "network", vpn: "network", bluetooth: "bluetooth" })[modelData.name] ?? ""
                            t: root.t; c: root.c
                            one: modelData
                            sign: ({ ethernet: "cable", wifi: "wifi", bluetooth: "bluetooth", vpn: "lock", quiet: "hush", night: "moon", light: "sun", awake: "cup" })[modelData.name] ?? "on"
                            opens: behind !== ""
                            onClicked: Switches.press(modelData.name)
                            onMore: root.more(behind)
                        }
                    }
                }

                // The rest shares what the switches leave.
                Column {
                    id: rest
                    y: switches.y + switches.height + 14
                    width: parent.width
                    readonly property var shown: [voice, loud, bright, speed, song, tomato, power].filter(one => one.visible)
                    spacing: Math.min(34, (parent.height - y - shown.reduce((sum, one) => sum + one.height, 0)) / Math.max(1, shown.length - 1))
                    Item {
                        id: loud
                        visible: !!Audio.speaker
                        width: parent.width; height: 82
                        Mixer { tall: 46; t: root.t; c: root.c; node: Audio.speaker; label: "volume" }
                        // Where it goes. A click shows the others.
                        Txt { t: root.t; x: parent.width - (Audio.muted ? 92 : 72) - width; y: 1; width: Math.min(implicitWidth, 260); text: (Audio.name(Audio.speaker) || "").toLowerCase() + " ›"; color: out.containsMouse ? root.c.fg : root.c.muted; font { pixelSize: 19; underline: out.containsMouse }
                            MouseArea { id: out; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: root.more("sound") } }
                    }
                    Mixer { id: voice; visible: !!Audio.microphone; tall: 46; t: root.t; c: root.c; node: Audio.microphone; sign: "mic"; label: "microphone" }
                    Level { id: bright; visible: Switches.tools.includes("ddcutil") && (!root.guest || Brightness.here); tall: 46; t: root.t; c: root.c; sign: "sun"; label: "brightness"; value: Brightness.value; note: Brightness.note ?? ""; onMoved: v => Brightness.put(v) }
                    Row {
                        id: speed
                        visible: Switches.profiles.length > 0
                        spacing: 12
                        Repeater {
                            model: Switches.profiles
                            Rectangle {
                                id: pace
                                required property var modelData
                                readonly property bool on: modelData.name === Switches.profile
                                width: (rest.width - 12 * (Switches.profiles.length - 1)) / Switches.profiles.length; height: 58; radius: 29
                                color: on ? root.c.acc : press.containsMouse ? root.c.raised : root.c.field
                                border { width: 5; color: root.c.line }
                                Big { t: root.t; anchors.centerIn: parent; text: pace.modelData.name; color: pace.on ? root.c.onAcc : root.c.fg; font.pixelSize: 27 }
                                MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: Switches.setProfile(pace.modelData.name) }
                            }
                        }
                    }
                    Song { id: song; visible: !!Media.player; t: root.t; c: root.c; width: parent.width; height: 112 }
                    // The timer, and what waits to be installed.
                    Item {
                        id: tomato
                        width: parent.width; height: 48
                        Sign { y: 9; size: 30; name: Pomodoro.resting ? "cup" : "timer"; color: root.c.fg }
                        Big { id: left; t: root.t; x: 42; y: 6; text: Pomodoro.time; color: root.c.fg; font.pixelSize: 32 }
                        Row {
                            x: 152; y: 2
                            spacing: 10
                            Button { on: !Pomodoro.running; text: Pomodoro.running ? "pause" : "focus"; onClicked: Pomodoro.toggle() }
                            Button { visible: Pomodoro.begun; sign: "again"; onClicked: Pomodoro.reset() }
                        }
                        Row {
                            visible: Updates.here
                            anchors.right: parent.right
                            y: 2
                            spacing: 10
                            Button { sign: "down"; text: Updates.list.length ? Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") : Updates.busy ? "looking…" : ({ known: "all new", failed: "no answer" })[Updates.state] ?? "updates"; button: Updates.list.length > 0; onClicked: root.more("updates") }
                            Button { visible: Updates.list.length > 0; on: true; text: "install"; onClicked: { Updates.install(); if (root.guest) Command.done() } }
                        }
                    }
                    Row {
                        id: power
                        spacing: 9
                        Repeater {
                            model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                            Button {
                                required property var modelData
                                width: (rest.width - 36) / 5; height: 50
                                size: 20
                                text: modelData[0]
                                on: modelData[1] === "poweroff"
                                onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.done(); Switches.lock() }
                            }
                        }
                    }
                }
            }
        }
        Sewn { t: root.t; light: Look.light; name: "bow-pink"; x: card.x + 284; y: card.y - 62; width: 216; height: 151 }

        // ---- what is behind a switch
        Cushion {
            id: behind
            visible: root.drawer
            x: 862; y: 56
            width: 640; height: Math.min(1240, rows.height + 170)
            c: root.c
            stops: true
            Big { t: root.t; x: 54; y: 44; text: root.drawer; color: root.c.fg; font.pixelSize: 38 }
            Button { anchors { right: parent.right; rightMargin: 48 } y: 44; sign: "x"; onClicked: root.drawer = "" }
            Loader {
                id: rows
                x: 44; y: 112
                width: 552
                active: root.drawer !== ""
                sourceComponent: Rows { t: root.t; c: root.c; what: root.drawer; most: root.drawer === "sound" ? 700 : 980 }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; c: root.c; light: Look.light; x: 862; y: 620; width: 640 }
    }
}
