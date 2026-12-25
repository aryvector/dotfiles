import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// The switches: a column of cards at the right edge. Super+X or a click on blink in the bar; Esc or a click elsewhere
// closes it. Beside the launcher it stands as a guest, see themes/README.md. What is behind a line opens as a card beside the column.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: (screen?.height ?? 1440) / 1440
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
    Component.onCompleted: if (guest) Busy.guest = root; else { Updates.look(); Brightness.look() }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    // The answer needs the keyboard.
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }
    mask: guest ? place : null
    Region { id: place; x: (root.wide - 700) * root.unit; y: 24 * root.unit; width: 644 * root.unit; height: (buttons.y + buttons.height) * root.unit }

    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 80 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 14 }
    component Button: Pill { t: root.t; c: root.c; button: true }
    component Sheet: Card { t: root.t; c: root.c; stops: true }

    Item {
        id: sheet
        width: root.wide
        height: 1360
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
            id: column
            x: root.wide - 700; y: 24
            width: 636; height: 1190
            NumberAnimation on x { running: Look.motion !== "none"; from: root.wide - 560; to: root.wide - 700; duration: 160; easing.type: Easing.OutBack }

            Sheet {
                id: switches
                width: 636
                height: 72 + 54 * Math.ceil(Switches.here.length / 2) + (speed.visible ? 52 : 0)
                shadow: root.t.dark.blue
                head: "switches"
                readonly property real minutes: parseFloat(uptime.text()) / 60 + 0 * clock.minutes
                // What the last press did, or whose machine this is.
                fact: Switches.said ? `<font color="${root.c.accText}"><b>${Switches.said.replace(/[&<]/g, "")}</b></font>`
                    : `<font color="${root.c.accText}"><b>${Quickshell.env("USER")}</b></font> · up ` + (minutes >= 1440 ? Math.floor(minutes / 1440) + " d " : "") + (minutes >= 60 ? Math.floor(minutes / 60) % 24 + " h" : Math.floor(minutes) + " min")
                Grid {
                    columns: 2
                    columnSpacing: 20; rowSpacing: 8
                    Repeater {
                        model: Switches.here
                        Tile {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            t: root.t; c: root.c
                            one: modelData
                            width: 284
                            opens: behind !== ""
                            onMore: root.more(behind, tile)
                        }
                    }
                }
                Item {
                    id: speed
                    visible: Switches.profiles.length > 0 && !root.guest
                    y: 54 * Math.ceil(Switches.here.length / 2) + 8
                    width: parent.width; height: 34
                    Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "speed"; color: root.c.muted; font.pixelSize: 15 }
                    Row {
                        x: 79
                        spacing: 14
                        Repeater {
                            model: Switches.profiles
                            Button { required property var modelData; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                        }
                    }
                }
            }

            Sheet {
                id: levels
                anchors { top: switches.bottom; topMargin: 30 }
                readonly property bool light: Switches.tools.includes("ddcutil") && (!root.guest || Brightness.here)     // a guest does not ask the monitor
                width: 636; height: light ? 204 : 166
                shadow: root.t.dark.pink
                head: "levels"
                Mono {
                    parent: levels
                    t: root.t
                    anchors { right: parent.right; rightMargin: 24 }
                    y: 20
                    width: Math.min(implicitWidth, 430)
                    text: (Audio.name(Audio.speaker) || "no output").toLowerCase() + " ›"
                    color: out.containsMouse ? root.c.fg : root.c.accText
                    font { pixelSize: 14; bold: true; underline: out.containsMouse }
                    MouseArea { id: out; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: root.more("Outputs", levels) }
                }
                Column {
                    y: -3
                    width: parent.width
                    Mixer { t: root.t; c: root.c; node: Audio.speaker; label: "sound" }
                    Mixer { t: root.t; c: root.c; node: Audio.microphone; label: "mic"; tone: root.t.dark.pink }
                    Level { visible: levels.light; t: root.t; c: root.c; label: "screen"; value: Brightness.value; tone: root.t.dark.cream; note: Brightness.note ?? ""; onMoved: v => Brightness.put(v) }
                }
            }

            Sheet {
                id: focus
                anchors { top: levels.bottom; topMargin: 30 }
                width: Updates.here ? 300 : 636; height: 240
                shadow: root.t.dark.acc
                head: Pomodoro.resting ? "a break" : "focus"
                fact: Pomodoro.today ? Pomodoro.today + " today" : ""
                readonly property bool begun: Pomodoro.running || Pomodoro.resting || Pomodoro.left < Pomodoro.work
                readonly property real part: Math.max(0.001, Math.min(0.999, Pomodoro.left / (Pomodoro.resting ? Pomodoro.rest : Pomodoro.work)))
                Rectangle { width: 84; height: 84; radius: 42; color: root.c.bg; border { width: 4; color: root.c.edge } }
                Rectangle { visible: focus.part > 0.99; x: 8; y: 8; width: 68; height: 68; radius: 34; color: root.t.dark.acc; border { width: 2; color: root.c.ink } }
                Shape {
                    visible: focus.part <= 0.99
                    width: 84; height: 84
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: root.c.ink; strokeWidth: 2
                        joinStyle: ShapePath.RoundJoin
                        fillColor: Pomodoro.resting ? root.t.dark.blue : root.t.dark.acc
                        startX: 42; startY: 42
                        PathLine { x: 42; y: 8 }
                        PathArc { x: 42 + 34 * Math.sin(2 * Math.PI * focus.part); y: 42 - 34 * Math.cos(2 * Math.PI * focus.part); radiusX: 34; radiusY: 34; useLargeArc: focus.part > 0.5 }
                        PathLine { x: 42; y: 42 }
                    }
                }
                Mono { t: root.t; x: 98; y: 12; text: Pomodoro.time; color: root.c.fg; font { pixelSize: 38; bold: true } }
                Small { x: 99; y: 58; text: Pomodoro.resting ? "stand up, look far" : "of 25:00" }
                Row {
                    x: 3; y: 108
                    spacing: 14
                    Button { text: Pomodoro.running ? "pause" : "start"; on: true; onClicked: Pomodoro.toggle() }
                    Button { visible: focus.begun; text: "again"; onClicked: Pomodoro.reset() }
                }
            }
            Sheet {
                id: updates
                visible: Updates.here
                anchors { top: levels.bottom; topMargin: 30 }
                x: 336; width: 300; height: 240
                shadow: root.t.dark.blue
                head: "updates"
                readonly property var list: Updates.list
                fact: list.length ? `<font color="${root.c.accText}"><b>${list.length}</b></font>` : ""
                Column {
                    width: parent.width
                    spacing: 5
                    Repeater {
                        model: updates.list.slice(0, 2)
                        Mono { required property var modelData; t: root.t; width: parent.width; textFormat: Text.StyledText; text: `<b>${modelData.name.replace(/[&<]/g, "")}</b> ` + modelData.to.replace(/[&<]/g, ""); color: root.c.fg; font.pixelSize: 15 }
                    }
                    Small { visible: updates.list.length > 2; height: 20; text: `and ${updates.list.length - 2} more` }
                    Mono { t: root.t; visible: !updates.list.length; text: Updates.busy ? "looking…" : Updates.state === "failed" ? "no answer" : Updates.state ? "all new" : "who knows"; color: root.c.fg; font { pixelSize: 22; bold: true } }
                    Small { visible: !updates.list.length; width: parent.width; text: Updates.busy ? "asking the mirrors" : Updates.state === "failed" ? "is the network there?" : Updates.state ? "nothing to install" : "super + x asks" }
                }
                Blink { visible: !updates.list.length; t: root.t; light: Look.light; x: 160; y: 66; width: 92; mood: Updates.busy ? "busy" : Updates.state === "failed" ? "sad" : "idle" }
                Row {
                    visible: updates.list.length > 0
                    x: 3; y: 108
                    spacing: 14
                    Button { text: "update"; on: true; onClicked: { Updates.install(); if (root.guest) Command.done() } }
                    Button { text: "list"; onClicked: root.more("Pending", updates) }
                }
            }

            Sheet {
                id: keys
                anchors { top: focus.bottom; topMargin: 30 }
                width: 636; height: 154
                shadow: root.t.dark.pink
                head: "keys you forget"
                Mono {
                    parent: keys
                    t: root.t
                    anchors { right: parent.right; rightMargin: 24 }
                    y: 20
                    text: "all of them ›"
                    color: every.containsMouse ? root.c.fg : root.c.accText
                    font { pixelSize: 14; bold: true; underline: every.containsMouse }
                    MouseArea { id: every; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: { root.leave(); if (root.guest) Command.show("keys"); else Hyprland.dispatch('hl.dsp.event("aryshell command keys")') } }
                }
                Grid {
                    columns: 2
                    columnSpacing: 18; rowSpacing: 10
                    Repeater {
                        model: [["super", "letter", "go to that app"], ["super", "v", "clipboard"], ["super", "tab", "every window"], ["super", "a", "notes"]]
                        Row {
                            id: one
                            required property var modelData
                            width: 285; height: 33
                            spacing: 8
                            Key { t: root.t; text: one.modelData[0] }
                            Key { t: root.t; text: one.modelData[1] }
                            Mono { t: root.t; height: 30; verticalAlignment: Text.AlignVCenter; text: one.modelData[2]; color: root.c.fg; font.pixelSize: 15 }
                        }
                    }
                }
            }

            Row {
                id: buttons
                anchors { top: keys.bottom; topMargin: 34 }
                x: 3
                spacing: 18
                Repeater {
                    model: [["lock", ""], ["sleep", "suspend"], ["restart", "reboot"], ["power off", "poweroff"]]
                    Button {
                        required property var modelData
                        width: 144; height: 52
                        size: 15
                        text: modelData[0]
                        on: modelData[1] === "poweroff"
                        tone: root.t.dark.pink
                        onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); if (root.guest) Command.done(); Switches.lock() }
                    }
                }
            }
        }

        // what is behind a line
        Sheet {
            id: behind
            visible: root.drawer
            x: column.x - 528
            y: Math.max(24, Math.min(1190 - height, root.drawerY - 24))
            width: 496
            height: inside.height + 76
            shadow: root.t.dark.acc
            head: ({ Networks: "network", Devices: "bluetooth", Outputs: "sound", Pending: "updates" })[root.drawer] ?? ""
            Loader {
                id: inside
                width: 448
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.t, c: Qt.binding(() => root.c), width: 448 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; x: column.x - 560; y: 760; width: 520 }
    }
}
