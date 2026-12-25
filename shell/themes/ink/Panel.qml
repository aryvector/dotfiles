import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "hair.js" as Red
import "words.js" as Words

// Control: what is changed from day to day, on a strip of paper that the hair lets free. An open eye is on. Super+X, or a
// right click on the volume. What is behind a line opens beside it. Esc or a click elsewhere closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    // Paper by day and by night.
    readonly property var k: Object.assign({}, t, { c: Object.assign({}, t.dark, t.light) })
    readonly property var c: k.c
    readonly property real unit: screen.height / 1440
    readonly property real wide: screen.width / unit
    property string drawer: ""           // network, bluetooth, sound or updates
    property real drawerY: 0
    property real openedAt: Date.now()

    // Beside the launcher it stands on the paper of that one. The keys are the launcher's then: what opens a list or asks
    // something makes a panel of it first.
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
    margins.top: bare ? 0 : 40 * unit    // the bar stays in view
    readonly property bool bare: Windows.bare.includes(screen.name)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: keyed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: guest ? column : null
    Region { id: column; x: Math.floor((root.wide - 500) * root.unit); width: root.screen.width; height: root.screen.height }
    WlrLayershell.namespace: "aryshell-panel"
    HyprlandFocusGrab { active: root.keyed; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: root.leave() }

    component M: Mono { k: root.k }
    // The line over a group: its name, and what is so now.
    component Dim: Mono { k: root.k; color: root.c.muted; font.pixelSize: 14 }
    component Head: Item {
        id: head
        property string text
        property string note
        width: parent?.width ?? 0
        height: 30
        Dim { text: "// " + head.text }
        property alias room: note.anchors.rightMargin      // for what stands at the right of it
        Dim { id: note; anchors.right: parent.right; width: Math.min(implicitWidth, 230 - anchors.rightMargin); text: head.note }
    }
    // A name with the list of the others behind it.
    component Opens: Item {
        id: opens
        property string what
        property alias text: name.text
        height: parent?.height ?? 0
        M { id: name; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - 24); font { pixelSize: 14; underline: word.containsMouse } }
        M { x: name.width + 10; anchors.verticalCenter: parent.verticalCenter; text: root.drawer === opens.what ? "-" : "+"; font { pixelSize: 14; bold: true } }
        MouseArea { id: word; anchors.fill: parent; hoverEnabled: true; onClicked: root.more(opens.what, opens) }
    }
    // A sheet of its own beside the strip.
    component Leaf: Rectangle {
        id: leaf
        property string title
        property string side
        default property alias content: hold.data
        color: root.c.bg
        border { width: 2; color: root.c.fg }
        MouseArea { anchors.fill: parent }
        Rectangle { width: parent.width; height: 4; color: root.c.deep }
        Dim { x: 24; y: 20; text: leaf.title }
        Dim { anchors { right: parent.right; rightMargin: 24 } y: 20; text: leaf.side }
        Item { id: hold; x: 24; y: 46; width: parent.width - 48; height: parent.height - 66 }
    }

    Item {
        id: sheet
        y: -root.margins.top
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

        Item {
            id: frame
            x: root.wide - 636
            width: 660; height: 1440
            Image { visible: !root.guest; source: root.k.dir + "art/sheet.png" }
            // The hair between the launcher and this: how much of the night is over, or of the day.
            Hair {
                visible: root.guest
                width: 200; height: 1440
                path: {
                    const at = Weather.now?.daily, now = clock.date;
                    if (!root.guest || !at?.sunrise?.[1]) return [];
                    const rise = new Date(at.sunrise[0]), set = new Date(at.sunset[0]), next = new Date(at.sunrise[1]);
                    const [from, to] = now < rise ? [new Date(set - 86400000), rise] : now < set ? [rise, set] : [set, next];
                    return Red.hang(122, -20, 40 + 1360 * (now - from) / (to - from));
                }
            }
            // A click beside a button is not a click elsewhere.
            MouseArea { anchors { fill: parent; leftMargin: 60; rightMargin: 50 } }

            Item {
                x: 160
                width: 380; height: 1440
                Row {
                    y: 62
                    M { text: Quickshell.env("USER") + "/index"; font.pixelSize: 16 }
                    Rectangle { width: 10; height: 21; color: root.c.acc; M { anchors.centerIn: parent; text: "_"; font.pixelSize: 16 } }
                }
                // What the last press did.
                M { anchors.right: parent.right; y: 62; width: Math.min(implicitWidth, 250); text: Switches.said; font { pixelSize: 14; bold: true } }
                M { y: 93; text: Settings.time(clock.date); font { pixelSize: 42; bold: true; letterSpacing: -1 } }
                Btn { k: root.k; anchors.right: parent.right; y: 104; text: "settings"; onClicked: Settings.show() }
                Dim {
                    readonly property var sun: { const at = Weather.now?.daily; return !at ? "" : clock.date < new Date(at.sunrise[0]) ? " · sun up " + Settings.time(new Date(at.sunrise[0])) : clock.date < new Date(at.sunset[0]) ? " · sun down " + Settings.time(new Date(at.sunset[0])) : at.sunrise[1] ? " · sun up " + Settings.time(new Date(at.sunrise[1])) : "" }
                    y: 152
                    width: parent.width
                    text: Settings.date(clock.date, "ddd d MMM").toLowerCase() + (Weather.now ? ` · ${Weather.name(Weather.now.current.weather_code)} ${Math.round(Weather.now.current.temperature_2m)}°` : "") + sun
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12
                    font.pixelSize: 16
                }
                SystemClock { id: clock; precision: SystemClock.Minutes }

                // The groups fill the height between the time and the power, like the lines of a page.
                Column {
                    id: lines
                    y: 206
                    width: parent.width
                    spacing: {
                        let used = 0, many = 0;
                        for (const group of children) if (group.visible && group.height) { used += group.height; many++ }
                        return Math.max(10, Math.min(40, (1282 - y - used) / Math.max(1, many - 1)));
                    }

                    Column {
                        width: parent.width
                        Head { text: "sound"; note: !Audio.speaker ? "no output" : Audio.muted ? "muted" : String(Audio.volume) }
                        Level { visible: !!Audio.speaker; k: root.k; node: Audio.speaker }
                        Item {
                            visible: Audio.speakers.length + Audio.microphones.length > 0
                            width: parent.width; height: 26
                            Opens { id: out; what: "sound"; width: 230; text: Audio.name(Audio.speaker) || "choose an output" }
                            Dim {
                                visible: !!Audio.microphone
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                text: "microphone " + (Audio.deaf ? "off" : "on")
                                font.underline: mic.containsMouse
                                MouseArea { id: mic; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: Audio.microphone.audio.muted = !Audio.microphone.audio.muted }
                            }
                        }
                        Level { visible: Switches.tools.includes("ddcutil"); k: root.k; label: "light"; value: Brightness.value; note: Brightness.note; onMoved: v => Brightness.put(v) }
                    }
                    Column {
                        visible: !!Media.player
                        width: parent.width
                        Head { text: "song"; note: Media.artist.toLowerCase() }
                        Item {
                            width: parent.width; height: 26
                            M { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - does.width - 12); text: Media.title.toLowerCase(); opacity: Media.playing ? 1 : 0.5 }
                            Row {
                                id: does
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 16
                                Repeater {
                                    model: [Media.playing ? "pause" : "play", Media.canNext ? "next" : ""]
                                    Dim { id: does1; required property string modelData; visible: modelData; text: modelData; color: root.c.fg; font { bold: true; underline: press.containsMouse }
                                        MouseArea { id: press; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: if (does1.modelData === "next") Media.next(); else Media.toggle() } }
                                }
                            }
                        }
                    }
                    Column {
                        width: parent.width
                        Head { text: "net"; note: Net.online ? `↓${Net.rate}${Net.up ? " ↑" + Net.up : ""} mb/s` : "offline" }
                        Repeater {
                            model: Switches.here
                            Item {
                                id: tile
                                required property var modelData
                                readonly property string behind: ({ wifi: "network", bluetooth: "bluetooth" })[modelData.name] ?? ""
                                readonly property string also: !modelData.on ? "" : modelData.name === "vpn" ? Vpn.place : modelData.detail === "on" ? "" : modelData.detail
                                width: lines.width; height: 30
                                Rectangle { visible: over.containsMouse; anchors { fill: parent; leftMargin: -8; rightMargin: -8 } color: root.c.ghost }
                                M { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 130; text: (tile.modelData.name === "ethernet" ? "wired" : tile.modelData.label) + (tile.also ? " · " + tile.also : "") }
                                Dim { anchors { right: parent.right; rightMargin: tile.behind ? 24 : 0; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 220); text: Switches.pressed === tile.modelData ? "…" : tile.modelData.on ? "on" : /^off/.test(tile.modelData.detail) || !tile.modelData.detail ? "off" : tile.modelData.detail; font.pixelSize: 15 }
                                MouseArea {
                                    id: over
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: event => event.button === Qt.RightButton && tile.behind ? root.more(tile.behind, tile) : Switches.press(tile.modelData.name)
                                }
                                M {
                                    visible: tile.behind
                                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                    text: root.drawer === tile.behind ? "-" : "+"
                                    font { pixelSize: 14; bold: true; underline: mark.containsMouse }
                                    MouseArea { id: mark; anchors { fill: parent; margins: -7 } hoverEnabled: true; onClicked: root.more(tile.behind, tile) }
                                }
                            }
                        }
                        // One press takes the next of them.
                        Item {
                            visible: Switches.profiles.length > 0
                            width: parent.width; height: 30
                            Rectangle { visible: speed.containsMouse; anchors { fill: parent; leftMargin: -8; rightMargin: -8 } color: root.c.ghost }
                            M { anchors.verticalCenter: parent.verticalCenter; text: "power profile" }
                            Dim { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Switches.profile; font.pixelSize: 15 }
                            MouseArea { id: speed; anchors.fill: parent; hoverEnabled: true; onClicked: { const all = Switches.profiles.map(p => p.name); Switches.setProfile(all[(all.indexOf(Switches.profile) + 1) % all.length]) } }
                        }
                    }
                    Column {
                        width: parent.width
                        Head { text: "the hair at night"; note: "this theme" }
                        Row {
                            topPadding: 2
                            spacing: 8
                            Repeater {
                                model: [["off", "none"], ["quiet", "less"], ["full", "full"]]
                                Btn { required property var modelData; k: root.k; width: 364 / 3; text: modelData[0]; on: Look.motion === modelData[1]; onClicked: Choice.set({ motion: modelData[1] }) }
                            }
                        }
                        Dim { topPadding: 8; width: parent.width; text: "it grows only on an empty desktop, never while a window is open."; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 21; lineHeightMode: Text.FixedHeight }
                    }
                    Column {
                        width: parent.width
                        Head { text: month.turn ? month.name : month.name.split(" ")[0]; note: month.plan || "week " + month.week; room: 60
                            Turn { k: root.k; month: month; anchors.right: parent.right; y: -5 } }
                        Month { id: month; k: root.k; x: -6; width: parent.width + 12; high: 32; brief: true }
                        Item {
                            visible: !!Todo.next
                            width: parent.width; height: 32
                            M { anchors.verticalCenter: parent.verticalCenter; width: parent.width - soon.width - 12; text: Todo.next ? Todo.next.what + (Todo.next.time ? " at " + Settings.time(Todo.next.when) : "") : ""; font.pixelSize: 14 }
                            Wait { id: soon; k: root.k; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Todo.next ? Words.until(Todo.next, clock.date, Settings) : "" }
                        }
                    }
                    Column {
                        width: parent.width
                        Head { text: Pomodoro.name; note: Pomodoro.today ? Pomodoro.today + " today" : "" }
                        Item {
                            width: parent.width; height: 34
                            Brush { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: Pomodoro.time; font.pixelSize: 31 }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                Dim { text: (Pomodoro.running ? "running" : Pomodoro.resting ? "a break" : Pomodoro.left < Pomodoro.work ? "it waits" : "not running") + ` · ${root.guest ? "click" : "space"} ${Pomodoro.running ? "stops it" : "starts"}`; font.underline: go.containsMouse; MouseArea { id: go; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: Pomodoro.toggle() } }
                                Dim { visible: Pomodoro.begun; leftPadding: 14; text: root.guest ? "again" : "r again"; font.underline: anew.containsMouse; MouseArea { id: anew; anchors.fill: parent; hoverEnabled: true; onClicked: Pomodoro.reset() } }
                            }
                        }
                    }
                    Column {
                        visible: Updates.here
                        width: parent.width
                        Head { text: "updates"; note: Updates.busy ? "looking" : Updates.state === "failed" ? "could not look" : Updates.list.length ? Updates.list.length + " waiting" : Updates.state ? "all up to date" : "" }
                        Item {
                            visible: Updates.list.length > 0
                            width: parent.width; height: 30
                            Opens { what: "updates"; width: 320; text: Updates.list.slice(0, 2).map(u => u.name).join(", ") + (Updates.list.length > 2 ? `, ${Updates.list.length - 2} more` : "") }
                            Dim { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.guest ? "run" : "u · run"; font { pixelSize: 15; underline: install.containsMouse } MouseArea { id: install; anchors { fill: parent; margins: -7 } hoverEnabled: true; onClicked: Updates.install() } }
                        }
                    }
                }
                Column {
                    y: 1312
                    width: parent.width
                    Head { text: "power"; note: "asks first" }
                    Row {
                        topPadding: 2
                        spacing: 7
                        Repeater {
                            model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                            Btn { id: act; required property var modelData; k: root.k; width: implicitWidth - 16; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); Switches.lock() } }
                        }
                    }
                }
            }
        }

        // ---------- what is behind a line
        Repeater {
            model: root.drawer ? [root.drawer] : []
            Leaf {
                id: behind
                required property string modelData
                x: frame.x - width + 40
                y: Math.max(60, Math.min(1400 - height, root.drawerY - 20))
                width: 460
                height: Math.min(list.contentHeight, 1100) + 66 + programs.height
                title: "// " + modelData
                side: "esc"
                PanelLists { id: lists; what: behind.modelData }
                // The programs that play.
                Column {
                    id: programs
                    width: parent.width
                    Repeater { model: ScriptModel { values: behind.modelData === "sound" ? Audio.programs : [] } Level { required property var modelData; k: root.k; node: modelData; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() } }
                    Level { visible: behind.modelData === "sound" && !!Audio.microphone; k: root.k; node: Audio.microphone; label: "mic" }
                }
                ListView {
                    id: list
                    y: programs.height
                    width: parent.width
                    height: Math.min(contentHeight, 1100)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: lists.rows.length      // a number, so that a row stays the same thing while its words change
                    delegate: Item {
                        id: row
                        required property int index
                        readonly property var one: lists.rows[index] ?? ({})
                        width: ListView.view.width
                        height: one.head ? 64 : 36
                        Head { y: 34; visible: !!row.one.head; text: row.one.head ?? ""; note: String(row.one.note ?? "") }
                        Rectangle { visible: !!row.one.run && (hit.containsMouse || row.one.on); anchors.fill: parent; color: row.one.on ? root.c.fg : root.c.ghost }
                        M { visible: !!row.one.text; x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42 - about.width; text: row.one.text ?? ""; color: row.one.on ? root.c.bg : root.c.fg }
                        M { id: about; visible: !row.one.head; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 270); text: String(row.one.note ?? ""); color: row.one.on ? root.k.dark.muted : root.c.muted; font.pixelSize: 14 }
                        MouseArea { id: hit; enabled: !!row.one.run; anchors.fill: parent; hoverEnabled: true; onClicked: row.one.run() }
                        Loader {
                            active: !!row.one.ask
                            anchors.fill: parent
                            sourceComponent: Rectangle {
                                color: root.c.card
                                border { width: 2; color: root.c.fg }
                                TextInput {
                                    id: word
                                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    clip: true
                                    echoMode: TextInput.Password
                                    passwordMaskDelay: 0
                                    passwordCharacter: "■"
                                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                                    color: root.c.fg
                                    font { family: root.k.fonts.mono; pixelSize: 15 }
                                    Component.onCompleted: Qt.callLater(forceActiveFocus)      // the list takes the keys away while it makes its rows
                                    onAccepted: { row.one.ask.connectWithPsk(text); clear(); lists.asked = null }
                                    Keys.onEscapePressed: lists.asked = null
                                    Component.onDestruction: sheet.forceActiveFocus()
                                }
                                M { visible: !word.text; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "its password, then enter"; color: root.c.muted }
                            }
                        }
                    }
                }
            }
        }

        // ---------- the second yes, away from the place that was clicked
        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Leaf {
            id: ask
            readonly property var words: ({
                vpn: ["Vpn off?", "Your real address becomes visible at once.", "turn it off"],
                suspend: ["Sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "sleep"],
                reboot: ["Restart?", "What is not saved is lost, downloads stop.", "restart"],
                logout: ["Log out?", "Every program closes. What is not saved is lost.", "log out"],
                poweroff: ["Shut down?", "What is not saved is lost, downloads stop.", "shut down"]
            })[Switches.ask] ?? ["", "", ""]
            visible: Switches.ask
            x: frame.x - width + 40; y: 760
            width: 460; height: 220
            title: "// are you sure"
            Brush { k: root.k; y: 6; text: ask.words[0]; font.pixelSize: 38 }
            M { y: 62; text: ask.words[1]; color: root.c.muted }
            Row {
                y: 104
                spacing: 12
                Btn { k: root.k; on: true; height: 40; text: "esc · no"; onClicked: Switches.answer(false) }
                Btn { k: root.k; height: 40; text: "y · yes, " + ask.words[2]; onClicked: Switches.answer(true) }
            }
        }
    }
}
