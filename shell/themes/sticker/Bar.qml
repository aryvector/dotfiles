import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services
import "Words.js" as Words

// Islands along the top edge, and the dock at the bottom: a window of its own, made here because it belongs to the bar.
// Between the islands the mouse goes through to whatever is there.
Item {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool bare: !!bar && Windows.bare.includes(bar.screen?.name)
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.front
    // The machine is only measured while the desktop is empty or the panel is open.
    readonly property bool measured: Windows.bare.length > 0 || Busy.looking
    property bool picking: false          // the stickers fan out
    property bool byMouse: false          // after a click in the dock, not with Super held

    function enter(team) {
        if (team) Windows.enter(team);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            if (event.data === "aryshell open") { root.byMouse = false; held.restart() }
            else if (event.data.startsWith("aryshell stickers ") && !Busy.on) root.picking = root.byMouse = true;
            else if (["aryshell go", "aryshell leave"].includes(event.data)) { held.stop(); root.picking = false }
            else if (event.data === "aryshell notices" && !Busy.on && root.bar?.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }
    Timer { id: held; interval: 100; onTriggered: root.picking = true }

    Region {
        id: islands
        readonly property real unit: root.bar?.unit ?? 1
        x: Math.floor(west.x * unit); y: Math.floor(16 * unit); width: Math.ceil(west.width * unit); height: Math.ceil(64 * unit)
        Region { x: Math.floor(east.x * islands.unit); y: Math.floor(16 * islands.unit); width: Math.ceil(east.width * islands.unit); height: Math.ceil(64 * islands.unit) }
    }
    onVisibleChanged: if (visible && bar) bar.mask = islands
    Component.onCompleted: if (visible && bar) bar.mask = islands
    Component.onDestruction: if (bar?.mask === islands) bar.mask = null

    component Island: Item {
        id: island
        default property alias content: inside.data
        property real gap: 12
        width: inside.implicitWidth + 32; height: 60
        Rectangle { visible: Look.light; x: 4; y: 4; width: parent.width; height: 60; radius: 20; color: root.c.ink }
        Rectangle { anchors.fill: parent; radius: 20; color: root.c.card; border { width: 3; color: root.c.edge } }
        Row { id: inside; x: 16; height: 60; spacing: island.gap }
    }
    component Word: Mono { t: root.t; anchors.verticalCenter: parent?.verticalCenter; color: root.c.fg }
    // A word that can be pressed, a little larger than it looks.
    component Press: MouseArea {
        anchors { fill: parent; topMargin: -18; bottomMargin: -18; leftMargin: -6; rightMargin: -6 }
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }

    Row {
        id: west
        x: 24; y: 16
        spacing: 14
        Island {
            id: teams
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: mark.implicitWidth + 24; height: 36
                radius: 10
                color: root.t.dark.acc
                border { width: 2; color: root.c.ink }
                Mono { id: mark; t: root.t; anchors.centerIn: parent; text: Quickshell.env("USER") + "/index_"; color: root.c.ink; font { pixelSize: 18; bold: true } }
                MouseArea { anchors { fill: parent; margins: -10 } onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
            }
            Repeater {
                model: Windows.teams
                Item {
                    id: team
                    required property var modelData
                    required property int index
                    readonly property bool on: index === Windows.current
                    readonly property bool full: modelData.windows.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(34, label.implicitWidth + (on ? 28 : 16)); height: 34
                    Rectangle { visible: team.on; anchors { fill: parent; margins: -3 } radius: 20; color: root.c.edge }
                    Rectangle {
                        anchors.fill: parent
                        radius: 17
                        color: team.on ? root.t.dark.acc : over.containsMouse ? root.c.raised : root.c.card
                        border { width: 3; color: team.on ? root.c.ink : team.full ? root.c.edge : root.t.dark.faint }
                    }
                    Mono { id: label; t: root.t; anchors.centerIn: parent; text: team.modelData.mark + (team.on && team.modelData.name !== team.modelData.mark ? " " + team.modelData.name : ""); color: team.on ? root.c.ink : team.full ? root.c.fg : root.c.muted; font { pixelSize: 15; bold: true } }
                    MouseArea {
                        id: over
                        anchors { fill: parent; topMargin: -13; bottomMargin: -13; leftMargin: -5; rightMargin: -5 }
                        hoverEnabled: true
                        onClicked: root.enter(team.modelData)
                        onWheel: event => root.enter(Windows.teams[Windows.current + (event.angleDelta.y < 0 ? 1 : -1)])
                    }
                }
            }
        }
        Island {
            id: what
            // As long as the title, up to the islands on the right.
            readonly property real room: Math.min(620, root.width - 48 - teams.width - east.width - 28) - 32
            visible: room > 120
            Sticker { id: picture; visible: root.front && !root.picking; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; t: root.t; w: root.front }
            Word { id: app; text: root.picking ? "stickers" : Command.open ? "launcher" : root.front ? Apps.of(root.front).name.toLowerCase() : "desktop"; font.bold: true }
            Word {
                width: Math.min(implicitWidth, Math.max(0, what.room - app.width - 12 - (picture.visible ? 52 : 0)))
                visible: text
                text: root.picking ? root.byMouse ? "click a card, or esc" : "let go of super to go there" : Command.open ? "super + space" : root.front ? Apps.title(root.front) : "nothing open here"
                color: root.c.muted
            }
        }
    }

    Row {
        id: east
        x: root.width - 24 - width; y: 16
        spacing: 14
        // While the screen is recorded. It stands at the end that moves nothing else; a click stops it.
        Island {
            visible: Film.on
            gap: 10
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; color: "#ff3b30"; border { width: 2; color: root.c.ink } }
            Word { text: Film.time; font { pixelSize: 18; bold: true } Press { anchors.leftMargin: -44; anchors.rightMargin: -16; onClicked: Film.toggle() } }
        }
        Island {
            Blink {
                id: blink
                t: root.t; light: Look.light
                anchors.verticalCenter: parent.verticalCenter
                width: 46
                mood: root.picking || Command.open ? "look" : Notifs.shown.length ? "alert" : root.measured && Stats.cpu > 60 ? "busy" : Media.playing ? "music" : "idle"
                Press { onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "dashboard" : "config") }
            }
            Word {
                text: Command.open ? Command.text ? `looking for “${Command.text.slice(0, 16)}”` : "looking for what?" : ({ look: "which one?", alert: "something new", busy: "working hard", music: "listening", idle: "all calm" })[blink.mood]
                font.bold: true
                Press { onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "dashboard" : "config") }
            }
            Word { visible: root.measured && !isNaN(Stats.cpu); text: "cpu " + Math.round(Stats.cpu) + "%" + (isNaN(Stats.cpuHeat) ? "" : " · " + Math.round(Stats.cpuHeat) + "°"); color: root.c.muted
                // It comes when the panel opens and pushes blink away from the pointer: a second click still closes the panel.
                Press { onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "dashboard" : "config") }
            }
        }
        Island {
            id: lines
            visible: Net.cards.length > 0 || Vpn.state !== "" || !!Audio.speaker
            Row {
                visible: Net.cards.length > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9
                NetMark { anchors.verticalCenter: parent.verticalCenter; size: 20; ink: Net.online ? root.c.fg : root.c.muted }
                // Five letters wide, so the islands do not twitch with every number.
                Word { width: Net.online ? Math.max(48, implicitWidth) : implicitWidth; text: Net.online ? "↓ " + Net.rate : "off"; font.bold: true; Press { anchors.leftMargin: -40; anchors.rightMargin: -40; onClicked: networks.toggle(parent) } }
                Word { visible: Net.online; text: "mb/s"; color: root.c.muted }
            }
            Pill {
                visible: Vpn.state !== ""
                anchors.verticalCenter: parent.verticalCenter
                t: root.t; c: root.c
                height: 30
                text: "vpn " + (({ connected: Vpn.place || "on", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "off")
                on: Vpn.state === "error"
                tone: root.t.dark.pink
                line: Vpn.state === "connected" ? root.c.blueText : root.c.muted
                letters: line
                button: true
                // Never switches it off: one wrong click would show the real address.
                onClicked: Vpn.state === "disconnected" ? Vpn.connect() : Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")')
                onMore: networks.toggle(this)
            }
            Row {
                visible: !!Audio.speaker
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9
                Word { text: "vol"; color: root.c.muted }
                Word {
                    id: loud
                    width: 39
                    text: Audio.muted ? "off" : Audio.volume + "%"
                    color: Audio.muted ? root.c.muted : root.c.fg
                    font.bold: true
                    Press { anchors.leftMargin: -42; onClicked: event => event.button === Qt.RightButton ? outputs.toggle(loud) : Audio.mute(); onWheel: event => Audio.step(event.angleDelta.y > 0 ? 2 : -2) }
                }
            }
            Word { visible: Idle.awake; text: "awake"; color: root.c.accText; font.bold: true; Press { onClicked: Idle.setAwake(false) } }
        }
        Island {
            Repeater {
                model: SystemTray.items
                Sticker {
                    id: icon
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    t: root.t
                    width: 32; height: 32
                    app: Apps.ofTray(modelData)
                    visible: modelData.status !== Status.Passive
                    // It asks for something: a pink dot on it.
                    Rectangle { visible: icon.modelData.status === Status.NeedsAttention; x: 21; y: -3; width: 14; height: 14; radius: 7; color: root.t.dark.pink; border { width: 2; color: root.c.ink } }
                    MouseArea {
                        anchors { fill: parent; margins: -6 }
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: event => {
                            const item = icon.modelData;
                            if (event.button === Qt.MiddleButton) return item.secondaryActivate();
                            if (event.button === Qt.LeftButton && !item.onlyMenu) return item.activate();
                            if (!item.hasMenu) return;
                            const same = trayMenu.item === item;
                            trayMenu.visible = false;
                            if (same) return;
                            trayMenu.item = item;
                            trayMenu.toggle(icon);
                        }
                        onWheel: event => icon.modelData.scroll(event.angleDelta.y, false)
                    }
                }
            }
            // The bell: how many are new. Pink with something in it, crossed out while it is told to be quiet.
            Item {
                id: bell
                readonly property bool lit: Notifs.unread > 0 && !Notifs.quiet
                anchors.verticalCenter: parent.verticalCenter
                width: 34; height: 30
                Rectangle {
                    anchors.fill: parent
                    radius: 15
                    color: bell.lit ? root.t.dark.pink : "transparent"
                    border { width: bell.lit ? 2 : 0; color: root.c.ink }
                }
                Mono { t: root.t; visible: bell.lit; anchors.centerIn: parent; text: Math.min(99, Notifs.unread); color: root.c.ink; font { pixelSize: 15; bold: true } }
                Picto { visible: !bell.lit; anchors.centerIn: parent; width: 26; height: 26; color: root.c.fg; path: "M5 16V10a6 6 0 0 1 12 0v6l2 2H3zM9 19.500h4" + (Notifs.quiet ? "M3 3l16 16" : "") }
                Press { onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell) }
            }
        }
        Island {
            Word { text: Words.name(clock.date, "ddd d MMM"); color: root.c.muted }
            Word { text: Qt.formatTime(clock.date, "hh:mm"); font { pixelSize: 24; bold: true } Press { anchors.leftMargin: -120; anchors.rightMargin: -14; onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") } }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Dock { t: root.t; c: root.c; screen: root.bar?.screen ?? null; visible: root.visible && !!root.bar; hidden: root.picking }

    Popout {
        id: trayMenu
        property var item: null
        t: root.t
        bar: root.bar
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { t: root.t; c: trayMenu.c; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }

    // One list of the panel by itself.
    component Leaf: Popout {
        id: leaf
        property string what
        t: root.t
        bar: root.bar
        wide: 480
        onVisibleChanged: if (visible) inner.setSource(what + ".qml", { t: root.t, c: Qt.binding(() => leaf.c), width: 432 }); else { inner.source = ""; Switches.ask = "" }
        // The question comes below: the list grows downward, and no line may move under the mouse.
        Item {
            width: parent.width; height: inner.height + (ask.item?.visible ? ask.height + 20 : 0) + 44
            Loader { id: inner; x: 21; y: 18; width: 432 }
            Loader { id: ask; active: leaf.visible; x: 21; y: 34 + inner.height; sourceComponent: Ask { t: root.t; width: 432 } }
        }
    }
    Leaf { id: networks; what: "Networks" }
    Leaf { id: outputs; what: "Outputs" }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 580
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            Item {
                width: parent.width; height: 66
                Mono { t: root.t; x: 24; anchors.verticalCenter: parent.verticalCenter; text: "// notes"; color: list.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
                Mono { t: root.t; x: 112; anchors.verticalCenter: parent.verticalCenter; text: Notifs.all.length ? Notifs.all.length + " kept" : ""; color: list.c.accText; font { pixelSize: 14; bold: true } }
                Row {
                    anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                    spacing: 14
                    Pill { t: root.t; c: list.c; text: "quiet"; on: Notifs.quiet; tone: root.t.dark.pink; button: true; onClicked: Notifs.toggleQuiet() }
                    Pill { t: root.t; c: list.c; visible: Notifs.all.length > 0; text: "clear all"; button: true; onClicked: Notifs.clear() }
                }
            }
            Item {
                visible: !Notifs.all.length
                width: parent.width; height: 150
                Blink { t: root.t; light: Look.light; x: 24; y: 4; width: 112; mood: Notifs.quiet ? "sleep" : "idle" }
                Mono { t: root.t; x: 156; y: 34; text: Notifs.quiet ? "shh." : "no notes."; color: list.c.fg; font { pixelSize: 22; bold: true } }
                Serif { t: root.t; x: 156; y: 64; width: parent.width - 180; text: Notifs.quiet ? "only urgent ones get through." : "blink holds on to what comes in."; color: list.c.muted; font.pixelSize: 18 }
            }
            ListView {
                id: notes
                visible: Notifs.all.length > 0
                x: 21; width: 540
                height: visible ? Math.min(contentHeight, 1040) + 12 : 0
                bottomMargin: 12
                clip: true
                spacing: 18
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? Notifs.all : [] }
                delegate: Note {
                    required property var modelData
                    t: root.t
                    note: modelData
                    plain: true
                }
            }
        }
    }
}
