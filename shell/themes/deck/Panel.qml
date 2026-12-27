import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// Control: what is changed from day to day, as one readout at the right. Super+X, or a click in the status line. What
// is behind a line opens beside it. Esc or a click elsewhere closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
    readonly property real wide: screen.width / unit
    readonly property bool guest: Busy.sheet !== "config"
    property string drawer: ""           // network, bluetooth, sound or updates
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
    Region { id: column; item: frame }

    FileView { id: uptime; path: root.guest ? "/proc/uptime" : ""; blockLoading: true }
    readonly property string up: {
        const minutes = Math.floor(parseFloat(uptime.text()) / 60), d = Math.floor(minutes / 1440), h = Math.floor(minutes / 60) % 24;
        return "up " + (d ? `${d} d ${h} h` : h ? `${h} h` : `${minutes} min`);
    }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 48 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: true } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: root.leave() }

    component M: Mono { k: root.k }
    // The line over a group: its name, what is so now, and the word that opens the list behind it.
    component Head: Item {
        id: head
        property string text
        property string note
        property string opens            // what is behind it
        property real tail: 0            // room for buttons at the end
        width: parent?.width ?? 0
        height: root.guest ? 40 : 50
        M { y: parent.height - 27; text: "// " + head.text; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.12 } }
        Row {
            anchors { right: parent.right; rightMargin: head.tail }
            y: parent.height - 27
            spacing: 14
            M { width: Math.min(implicitWidth, 300); text: head.note; color: root.c.muted; font.pixelSize: 14 }
            M { visible: head.opens; text: root.drawer === head.opens ? "close" : "list"; color: root.c.accText; font { pixelSize: 14; bold: true; underline: word.containsMouse } }
        }
        MouseArea { id: word; enabled: head.opens; anchors.fill: parent; hoverEnabled: true; onClicked: root.more(head.opens, head) }
    }

    Item {
        id: sheet
        y: -48 * root.unit
        width: root.wide
        height: root.screen.height / root.unit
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
            id: frame
            k: root.k
            x: root.wide - width - 56
            y: 104
            width: 584
            height: Math.max(lines.height + 80, 1236)
            color: root.c.bg
            border.color: root.c.edge
            title: "// control"
            lead: root.guest ? root.up + " ·" : ""
            // What the last press did takes the place of the key.
            strong: Switches.said || "super+x"
            NumberAnimation on opacity { running: Look.motion === "full"; from: 0.3; to: 1; duration: 120 }
            Btn { parent: frame; k: root.k; x: 128; y: 9; height: 30; text: "settings"; onClicked: { root.leave(); if (root.guest) Command.done(); Settings.show() } }
            MouseArea { parent: frame; anchors.fill: parent; z: -1 }    // a click beside a button is not a click elsewhere

            Column {
                id: lines
                width: parent.width

                Grid {
                    columns: 2
                    spacing: 8
                    Repeater {
                        model: Switches.here
                        Rectangle {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ wifi: "network", bluetooth: "bluetooth" })[modelData.name] ?? ""
                            width: 267; height: 62
                            color: over.containsMouse ? root.c.card : "transparent"
                            border { width: 1; color: over.containsMouse ? root.c.muted : root.c.line }
                            Rectangle { visible: tile.modelData.on; width: 4; height: parent.height; color: root.c.acc }
                            M { x: 16; y: 9; text: tile.modelData.label; color: root.c.muted }
                            M { x: 16; y: 31; width: parent.width - 32; text: Switches.pressed === tile.modelData ? "…" : tile.modelData.detail; color: tile.modelData.on ? root.c.accText : root.c.fg; font { pixelSize: 16; bold: true } }
                            MouseArea {
                                id: over
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: event => event.button === Qt.RightButton && tile.behind ? root.more(tile.behind, tile) : Switches.press(tile.modelData.name)
                            }
                            M {
                                visible: tile.behind
                                anchors { right: parent.right; rightMargin: 14 }
                                y: 9
                                text: root.drawer === tile.behind ? "close" : "list"
                                color: root.c.accText
                                font { pixelSize: 14; bold: true; underline: mark.containsMouse }
                                MouseArea { id: mark; anchors { fill: parent; margins: -12 } hoverEnabled: true; onClicked: root.more(tile.behind, tile) }
                            }
                        }
                    }
                }

                Head { text: "levels"; note: Audio.name(Audio.speaker) || "no output"; opens: Audio.speakers.length + Audio.microphones.length ? "sound" : "" }
                Level { visible: !!Audio.speaker; k: root.k; node: Audio.speaker; side: root.guest ? 66 : 112; label: "vol" }
                Level { visible: !!Audio.microphone; k: root.k; node: Audio.microphone; side: root.guest ? 66 : 112; label: "mic" }
                Level { visible: Switches.tools.includes("ddcutil"); k: root.k; side: root.guest ? 66 : 112; label: "light"; value: Brightness.value; note: Brightness.note; onMoved: v => Brightness.put(v) }
                // The programs that play. The room is set once: a short sound must not move what is under the pointer.
                ListView {
                    visible: !root.guest
                    property int room: 1
                    Component.onCompleted: room = Math.max(1, Math.min(3, Audio.programs.length))
                    width: parent.width
                    height: room * 36
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: Audio.programs }
                    delegate: Level { required property var modelData; k: root.k; node: modelData; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() }
                    M { visible: !parent.count; anchors.verticalCenter: parent.verticalCenter; text: "no app is playing"; color: root.c.muted }
                }

                Head { visible: !!Media.player; text: "audio"; note: (Media.playing ? "" : "paused · ") + (Media.artist || "a song").toLowerCase() }
                Item {
                    visible: !!Media.player
                    width: parent.width; height: 34
                    M { anchors.verticalCenter: parent.verticalCenter; width: parent.width - deck.width - 16; text: Media.title.toLowerCase(); font { pixelSize: 16; bold: true } }
                    Row {
                        id: deck
                        anchors.right: parent.right
                        spacing: 8
                        Btn { k: root.k; text: "prev"; visible: Media.canPrevious; onClicked: Media.previous() }
                        Btn { k: root.k; text: Media.playing ? "pause" : "play"; on: true; onClicked: Media.toggle() }
                        Btn { k: root.k; text: "next"; visible: Media.canNext; onClicked: Media.next() }
                    }
                }

                Head { visible: Switches.profiles.length > 0 && !root.guest; text: "power profile"; note: Switches.profiles.find(p => p.name === Switches.profile)?.text ?? "" }
                Row {
                    spacing: 8
                    topPadding: root.guest ? 10 : 0
                    Repeater {
                        model: Switches.profiles
                        Btn { required property var modelData; k: root.k; width: (542 + 8) / Switches.profiles.length - 8; text: modelData.name; on: modelData.name === Switches.profile; onClicked: Switches.setProfile(modelData.name) }
                    }
                }

                Head { text: month.name; tail: pages.width + 14; note: month.plan || "week " + month.week
                    Turns { id: pages; anchors.right: parent.right; y: parent.height - 32; k: root.k; month: month } }
                Month { id: month; k: root.k; width: parent.width; row: 31 }

                Head { visible: Updates.here; text: "updates"; opens: Updates.list.length ? "updates" : ""
                    note: Updates.busy ? "looking" : Updates.state === "failed" ? "could not look" : Updates.list.length ? Updates.list.length + " pending" : Updates.state ? "all up to date" : "" }
                Repeater {
                    model: root.guest ? Updates.list.slice(0, 2) : []
                    Item {
                        required property var modelData
                        width: lines.width; height: 34
                        M { anchors.verticalCenter: parent.verticalCenter; width: parent.width - news.width - 20; text: modelData.name; font.pixelSize: 16 }
                        M { id: news; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 330); text: modelData.from + " to " + modelData.to; color: root.c.muted; font.pixelSize: 14 }
                        Dash { k: root.k; anchors.bottom: parent.bottom; width: parent.width }
                    }
                }
                Item {
                    visible: Updates.here && Updates.list.length > 0
                    width: parent.width; height: root.guest ? 38 : 34
                    M { anchors.verticalCenter: parent.verticalCenter; width: parent.width - go.width - 16; color: root.guest ? root.c.muted : root.c.fg; text: root.guest ? (Updates.list.length > 2 ? `and ${Updates.list.length - 2} more` : "") : Updates.list.slice(0, 2).map(u => u.name).join(", ") + (Updates.list.length > 2 ? ` and ${Updates.list.length - 2} more` : "") }
                    Btn { id: go; k: root.k; anchors { right: parent.right; bottom: parent.bottom } on: true; text: root.guest ? "update all" : "u · update all"; onClicked: Updates.install() }
                }

                Head { text: "focus timer"; note: Pomodoro.today + " today" + (root.guest ? "" : " · ") + (root.guest ? "" : Pomodoro.about) }
                Item {
                    width: parent.width; height: 34
                    M { id: left; anchors.verticalCenter: parent.verticalCenter; text: Pomodoro.time; font { pixelSize: 26; bold: true } }
                    Seg { k: root.k; anchors.verticalCenter: parent.verticalCenter; x: left.width + 16; cells: 16; value: 1 - Pomodoro.left / Pomodoro.total }
                    Row {
                        anchors.right: parent.right
                        spacing: 8
                        Btn { k: root.k; visible: Pomodoro.begun; text: root.guest ? "reset" : "r · reset"; onClicked: Pomodoro.reset() }
                        Btn { k: root.k; on: Pomodoro.running; text: (root.guest ? "" : "space · ") + (Pomodoro.running ? "pause" : "start"); onClicked: Pomodoro.toggle() }
                    }
                }

                // What was copied last; a click copies it again. Not while others may see the screen.
                Head { visible: copied.count > 0; text: "clipboard"; note: Clipboard.items.length + " kept" }
                Repeater {
                    id: copied
                    model: root.guest && !Busy.on ? Command.clips.slice(0, Media.player ? 1 : 3) : []
                    MouseArea {
                        id: kept
                        required property var modelData
                        required property int index
                        width: lines.width; height: 36
                        hoverEnabled: true
                        onClicked: { modelData.run(); root.leave() }
                        Rectangle { visible: kept.containsMouse; anchors.fill: parent; color: root.c.card }
                        Key { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: kept.index + 1 }
                        M { x: 44; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 - long.width; text: kept.modelData.name }
                        M { id: long; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: kept.modelData.note; color: root.c.muted; font.pixelSize: 14 }
                        Dash { k: root.k; anchors.bottom: parent.bottom; width: parent.width }
                    }
                }

                // Beside the launcher the power stands at the foot, as far as there is room.
                Item { id: rest; visible: root.guest; width: 1; height: Math.max(16, 1160 - 44 - y) }
                Head { visible: !root.guest; text: "power"; note: "asks first" }
                Row {
                    spacing: 8
                    Repeater {
                        model: [["lock", ""], ["sleep", "suspend"], ["log out", "logout"], ["restart", "reboot"], ["shut down", "poweroff"]]
                        Btn { required property var modelData; k: root.k; width: 102; height: 44; text: modelData[0]; onClicked: if (modelData[1]) Switches.question(modelData[1]); else { root.leave(); Switches.lock() } }
                    }
                }
            }
        }

        // ---------- what is behind a line
        Repeater {
            model: root.drawer ? [root.drawer] : []
            Frame {
                id: behind
                required property string modelData
                k: root.k
                x: frame.x - width - 16
                y: Math.max(104, Math.min(1340 - height, root.drawerY - 20))
                width: 500
                height: Math.min(list.contentHeight, 1100) + 80
                color: root.c.bg
                border.color: root.c.edge
                title: "// " + modelData
                strong: "esc"
                MouseArea { parent: behind; anchors.fill: parent; z: -1 }
                PanelLists { id: lists; what: behind.modelData }
                ListView {
                    id: list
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
                        height: one.head ? 50 : 42
                        Head { visible: !!row.one.head; text: row.one.head ?? ""; note: String(row.one.note ?? "") }
                        Rectangle { visible: !!row.one.run && (hit.containsMouse || row.one.on); anchors.fill: parent; color: row.one.on ? root.c.lit : root.c.card }
                        Rectangle { visible: row.one.on ?? false; width: 3; height: parent.height; color: root.c.acc }
                        M { visible: !!row.one.text; x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42 - about.width; text: row.one.text ?? ""; font.bold: row.one.on ?? false }
                        M { id: about; visible: !row.one.head; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 270); text: String(row.one.note ?? ""); color: row.one.on ? root.c.accText : root.c.muted; font.pixelSize: 14 }
                        MouseArea { id: hit; enabled: !!row.one.run; anchors.fill: parent; hoverEnabled: true; onClicked: row.one.run() }
                        Loader {
                            active: !!row.one.ask
                            anchors.fill: parent
                            sourceComponent: Rectangle {
                                color: root.c.card
                                border { width: 1; color: root.c.acc }
                                TextInput {
                                    id: word
                                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    clip: true
                                    echoMode: TextInput.Password
                                    passwordMaskDelay: 0
                                    passwordCharacter: "■"
                                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                                    color: root.c.accText
                                    font { family: root.k.fonts.mono; pixelSize: 15 }
                                    Component.onCompleted: Qt.callLater(forceActiveFocus)      // the list takes the keys away while it makes its rows
                                    onAccepted: { row.one.ask.connectWithPsk(text); clear(); lists.asked = null }
                                    Keys.onEscapePressed: lists.asked = null
                                    Component.onDestruction: sheet.forceActiveFocus()
                                }
                                M { visible: !word.text; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "its password, then enter"; color: root.c.muted }
                            }
                        }
                        Dash { visible: !row.one.head; k: root.k; anchors.bottom: parent.bottom; width: parent.width }
                    }
                }
            }
        }

        // ---------- the second yes, away from the place that was clicked
        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Frame {
            id: ask
            readonly property var words: ({
                vpn: ["vpn off?", "Your real address becomes visible at once.", "turn it off"],
                suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "sleep"],
                logout: ["log out?", "Every program closes. What is not saved is lost.", "log out"],
                reboot: ["restart?", "What is not saved is lost, downloads stop.", "restart"],
                poweroff: ["shut down?", "What is not saved is lost, downloads stop.", "shut down"]
            })[Switches.ask] ?? ["", "", ""]
            visible: Switches.ask
            k: root.k
            warn: true
            x: frame.x - width - 16; y: 720
            width: 500; height: 236
            color: root.c.bg
            border.color: root.c.warn
            title: "// confirm"
            japanese: "確認"
            Bracket { parent: ask; anchors { fill: parent; margins: -9 } ink: root.c.warn }
            MouseArea { parent: ask; anchors.fill: parent; z: -1 }
            M { y: 6; text: ask.words[0]; font { pixelSize: 30; bold: true } }
            M { y: 54; text: ask.words[1]; color: root.c.muted }
            Row {
                y: 104
                spacing: 12
                Btn { k: root.k; warn: true; on: true; height: 44; text: "esc · no"; onClicked: Switches.answer(false) }
                Btn { k: root.k; warn: true; height: 44; text: "y · yes, " + ask.words[2]; onClicked: Switches.answer(true) }
            }
        }
    }
}
