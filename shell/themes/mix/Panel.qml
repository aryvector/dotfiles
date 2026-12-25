import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// "config": what is changed from day to day. Super+X or its mark in the bar opens it; Esc or a click elsewhere closes it.
// What is behind a line opens beside it. It also stands in her hair on the right while the launcher stands on the left.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: screen.height / 1440
    readonly property real wide: screen.width / unit
    readonly property bool low: t.bar.edge === "bottom"      // which end of the screen the bar is at
    readonly property real top_: low ? 0 : 64
    property string drawer: ""           // Networks, Devices, Outputs or Pending
    property real drawerY: 0
    property real openedAt: Date.now()

    // The launcher has the keys then. What opens a card or asks something needs them, so it closes the launcher first.
    readonly property bool guest: Busy.sheet !== "config"
    // In the place of the launcher it asks for the keys when that one is off the screen: the end of its grab would end this
    // one too. And it comes anew, because Hyprland gives the keys to a window that comes, wherever the pointer is.
    property bool keyed: Busy.sheet === "config"
    onGuestChanged: { Busy.guest = guest ? root : null; if (guest) keyed = false; else gone.start() }
    Timer { id: gone; interval: 50; onTriggered: if (!root.guest) { root.visible = false; root.keyed = true; root.visible = true } }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }

    function more(name, item) {
        if (guest) Busy.toggle("config");
        drawerY = item.mapToItem(sheet, 0, 0).y;
        drawer = drawer === name ? "" : name;
    }
    function leave() { if (Busy.beside) Command.done(); else if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: { if (guest) Busy.guest = root; Updates.look(); Brightness.look() }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: top_ * unit; bottom: (64 - top_) * unit }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: keyed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: guest ? column : null
    Region { id: column; x: Math.floor(frame.x * root.unit); y: Math.floor((frame.y - root.top_) * root.unit); width: Math.ceil(frame.width * root.unit); height: Math.ceil(frame.height * root.unit) }
    WlrLayershell.namespace: "aryshell-panel"
    HyprlandFocusGrab { active: root.keyed; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Process {
        running: true
        command: ["cut", "-d.", "-f1", "/proc/uptime"]
        stdout: StdioCollector { onStreamFinished: { const h = Math.floor(text / 3600); power.more = "up " + (h > 23 ? `${Math.floor(h / 24)} d ${h % 24} h` : h ? h + " h" : Math.floor(text / 60) + " min") } }
    }

    Item {
        id: sheet
        y: -root.top_ * root.unit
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

        Rectangle {
            id: frame
            x: root.wide - width - 20; y: root.low ? 60 : 84
            width: 530; height: 1296
            color: root.c.bg
            border { width: 2; color: root.c.fg }
            MouseArea { anchors.fill: parent }      // a click beside a button is not a click elsewhere

            // "// sound", at the other end how it stands, over a dashed rule.
            component Sec: Item {
                id: sec
                property string text
                property string more
                property bool lit: false        // what stands at the other end is news
                property bool opens: false
                signal clicked
                width: lines.width
                height: 55
                Mono { t: root.t; y: 18; text: "// " + sec.text; color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
                Mono { id: says; t: root.t; y: 18; anchors.right: parent.right; width: Math.min(implicitWidth, parent.width - 130); text: sec.more + (sec.opens ? " >" : ""); color: sec.lit || over.containsMouse ? root.c.fg : root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
                MouseArea { id: over; enabled: sec.opens; anchors { fill: says; margins: -10 } hoverEnabled: true; onClicked: sec.clicked() }
                Dashes { y: 47; width: parent.width; height: 1; color: root.c.line }
            }
            component Switched: Line {
                id: sw
                required property var modelData
                readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                t: root.t; c: root.c
                name: modelData.label
                detail: Switches.pressed === modelData ? "…" : modelData.name === "vpn" && modelData.on ? Vpn.place || "on" : modelData.detail
                on: modelData.on
                opens: behind !== ""
                onClicked: Switches.press(modelData.name)
                onMore: root.more(behind, sw)
            }

            Column {
                id: lines
                x: 30; y: 2
                width: 470

                Sec { id: sound; text: "sound"; more: Audio.name(Audio.speaker) || "no output"; opens: Audio.speakers.length + Audio.microphones.length > 0; onClicked: root.more("Outputs", this) }
                Mixer { t: root.t; c: root.c; node: Audio.speaker; label: "out"; height: 36 }
                Mixer { t: root.t; c: root.c; node: Audio.microphone; label: "mic"; height: 36 }
                Item {
                    visible: Switches.tools.includes("ddcutil")
                    width: parent.width; height: 36
                    Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "light"; color: root.c.fg; font.pixelSize: 17 }
                    Track { visible: Brightness.here; t: root.t; c: root.c; x: 64; width: parent.width - x - 60; anchors.verticalCenter: parent.verticalCenter; value: Brightness.value; onMoved: v => Brightness.put(v) }
                    Mono { visible: !Brightness.here; t: root.t; x: 64; anchors.verticalCenter: parent.verticalCenter; text: Brightness.note; color: root.c.muted; font.pixelSize: 14 }
                    Mono { visible: Brightness.here; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(100 * Brightness.value); color: root.c.muted }
                }
                // The programs that play, three at a time. The size is set once: a short sound must not move the switches under the pointer.
                ListView {
                    property int room: 0
                    Component.onCompleted: room = Math.min(3, Audio.programs.length)
                    width: parent.width
                    height: room * 32
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Mixer {
                        required property var modelData
                        width: ListView.view.width
                        t: root.t; c: root.c
                        node: modelData
                        side: 150
                        label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
                    }
                }

                Sec { text: "network"; more: Net.online ? `↓ ${Net.rate}${Net.up ? " ↑ " + Net.up : ""} mb/s` : "offline" }
                Repeater { model: Switches.here.filter(s => ["ethernet", "wifi", "vpn", "bluetooth"].includes(s.name)); Switched {} }

                Sec { text: "page"; more: thumbs.model.length > 1 ? `${thumbs.at + 1} of ${thumbs.model.length}` : "" }
                FolderListModel { id: folder; folder: Themes.pictures + "mix"; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"] }
                Grid {
                    visible: thumbs.model.length > 1
                    columns: 3
                    columnSpacing: 13; rowSpacing: 12
                    topPadding: 4; bottomPadding: 14
                    Repeater {
                        id: thumbs
                        readonly property string hung: Choice.data.wallpaper.mix ?? root.t.picture
                        readonly property int at: model.indexOf(hung)
                        model: folder.status !== FolderListModel.Ready ? [] : Array.from({ length: folder.count }, (_, i) => folder.get(i, "fileName")).filter(file => !file.startsWith("preview.")).slice(0, 6)
                        Image {
                            id: thumb
                            required property string modelData
                            required property int index
                            width: 148; height: 83
                            source: Themes.pictures + "mix/" + encodeURIComponent(modelData)
                            sourceSize: Qt.size(296, 166)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            Rectangle { visible: thumb.index === thumbs.at || look.containsMouse; anchors { fill: parent; margins: -4 } color: "transparent"; border { width: 2; color: thumb.index === thumbs.at ? root.c.fg : root.c.muted } }
                            MouseArea { id: look; anchors.fill: parent; hoverEnabled: true; onClicked: Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { mix: thumb.modelData }) }) }
                        }
                    }
                }
                Seg {
                    t: root.t; c: root.c
                    words: ["dark", "light", "by the sun"]
                    on: Choice.data.sun ? 2 : Look.light ? 1 : 0
                    onChosen: i => Choice.set(i === 2 ? { look: Sun.up ? "light" : "dark", sun: true } : { look: i ? "light" : "dark", sun: false })
                }

                Sec { text: "quiet"; more: Switches.said || `focus ${Pomodoro.time}`; lit: Switches.said || Pomodoro.running }
                Repeater { model: Switches.here.filter(s => ["quiet", "night", "awake"].includes(s.name)); Switched {} }
                Item {
                    width: parent.width; height: 38
                    Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: Pomodoro.resting ? "a break of 5 min" : "focus"; color: root.c.fg; font.pixelSize: 17 }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 16
                        Key { visible: Pomodoro.running || Pomodoro.resting || Pomodoro.left < Pomodoro.work; t: root.t; c: root.c; keys: ["r"]; label: "reset"; button: true; onClicked: Pomodoro.reset() }
                        Key { t: root.t; c: root.c; keys: ["space"]; label: Pomodoro.running ? "pause" : "start"; lit: Pomodoro.running; button: true; onClicked: Pomodoro.toggle() }
                    }
                }
                Line {
                    visible: Updates.here
                    t: root.t; c: root.c
                    switches: false
                    name: "updates"
                    detail: Updates.busy ? "checking" : Updates.state === "failed" ? "could not check" : Updates.list.length ? Updates.list.length + " wait" : Updates.state ? "all up to date" : ""
                    opens: Updates.list.length > 0
                    onClicked: if (opens) root.more("Pending", this)
                    onMore: root.more("Pending", this)
                }
            }
            Column {        // only while there is room above the power
                x: 30; y: lines.y + lines.height
                visible: y + height <= foot.y
                Sec { text: "keys"; more: "ctrl+k shows all" }
                Repeater {
                    model: [["super+tab", "every window, as koma"], ["super+1", "to", "9", "a workspace"], ["super+letter", "an app: there, or start"], ["super+l", "lock"]]
                    Row {
                        id: hint
                        required property var modelData
                        height: 32
                        spacing: 14
                        Repeater {
                            model: hint.modelData
                            Item {
                                required property string modelData
                                required property int index
                                width: index % 2 ? word.implicitWidth : cap.implicitWidth + 16; height: 32
                                Rectangle { visible: !(parent.index % 2); anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 26; color: "transparent"; border { width: 1; color: root.c.muted } Mono { id: cap; t: root.t; anchors.centerIn: parent; text: parent.parent.modelData; color: root.c.fg; font { pixelSize: 14; bold: true } } }
                                Mono { id: word; visible: parent.index % 2; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData; color: root.c.fg; font.pixelSize: 17 }
                            }
                        }
                    }
                }
            }
            Column {
                id: foot
                x: 30; y: parent.height - height - 28
                Sec { id: power; text: "power" }
                Row {
                    spacing: 10
                    bottomPadding: 10
                    visible: Switches.profiles.length > 0
                    Repeater {
                        model: Switches.profiles
                        Press { required property var modelData; t: root.t; c: root.c; calm: true; width: 480 / Switches.profiles.length - 10; height: 36; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                    }
                }
                Row {
                    spacing: 10
                    Repeater {
                        model: [["lock", ""], ["sleep", "suspend"], ["restart", "reboot"], ["off", "poweroff"]]
                        Press { required property var modelData; t: root.t; c: root.c; calm: true; width: 110; height: 44; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); Switches.lock() } }
                    }
                }
            }
        }

        // what is behind a line
        Frame {
            visible: root.drawer
            t: root.t; c: root.c
            x: frame.x - width - 36
            y: Math.max(60, Math.min((root.low ? 1356 : 1380) - height, root.drawerY - 20))
            width: 480
            Loader {
                id: inside
                width: parent.width
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { t: root.t, c: root.c, width: 440 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { t: root.t; c: root.c; x: frame.x - width - 36; y: 720; width: 480 }
    }
}
