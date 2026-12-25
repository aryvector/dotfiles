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
    readonly property var front: Windows.frontOn(bar?.screen?.name)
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
            else if (event.data === "aryshell dock" && root.bar?.screen.name === Hyprland.focusedMonitor?.name)
                Choice.set({ hidden: Look.shows("dock") ? [...Choice.data.hidden, "dock"] : Choice.data.hidden.filter(w => w !== "dock") });
        }
    }
    Timer { id: held; interval: 100; onTriggered: root.picking = true }

    // The gap between the islands belongs to the bar too: the wheel goes through the workspaces there.
    Region {
        id: islands
        readonly property real unit: root.bar?.unit ?? 1
        width: root.bar?.width ?? 0; height: Math.ceil(80 * unit)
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
    // What can be done with a window: a right click on its sticker, here or in the dock.
    function offer(w, item, dock) {
        const same = offers.visible && offers.w === w;
        offers.visible = false;
        if (same || !w) return;
        offers.w = w;
        offers.over = dock ?? null;
        offers.toggle(item);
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
            readonly property bool named: root.width > 2400 && Windows.teams.length < 6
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
                    readonly property bool on: index === Windows.currentOn(root.bar?.screen?.name)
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
                    Mono { id: label; t: root.t; anchors.centerIn: parent; text: Windows.called(team.modelData, !team.on && !teams.named); color: team.on ? root.c.ink : team.full ? root.c.fg : root.c.muted; font { pixelSize: 15; bold: true } }
                    MouseArea {
                        id: over
                        anchors { fill: parent; topMargin: -13; bottomMargin: -13; leftMargin: -5; rightMargin: -5 }
                        hoverEnabled: true
                        onClicked: root.enter(team.modelData)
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
    MouseArea {
        enabled: !!root.front && !root.picking && !Command.open
        x: west.x + what.x; y: west.y - 12
        width: what.width; height: 80
        acceptedButtons: Qt.RightButton | Qt.MiddleButton
        onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.front) : root.offer(root.front, this)
    }

    // The song takes what the title of the window leaves, never the other way round. A click pauses.
    Island {
        id: song
        readonly property real room: Math.min(340, east.x - west.x - west.width - 28)
        visible: Media.here && room > 160 && !(root.bare && Look.shows("music") && Themes.sourceOf("Desktop", Themes.now) === "sticker")
        x: east.x - 14 - width; y: 16
        gap: 11
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 28; radius: 14
            color: root.c.ink
            border { width: 2; color: root.c.edge }
            Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: Media.playing ? root.t.dark.pink : root.t.dark.muted; border { width: 2; color: root.c.ink } }
        }
        Word { width: Math.min(implicitWidth, song.room - 32 - 39); text: Media.title.toLowerCase(); color: Media.playing ? root.c.fg : root.c.muted; font.bold: true; Press { anchors.leftMargin: -55; anchors.rightMargin: -16; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle() } }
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
        // The timer, while it runs or rests. A click pauses it.
        Island {
            visible: Pomodoro.begun
            gap: 10
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: !Pomodoro.running ? root.c.line : Pomodoro.resting ? root.t.dark.blue : root.t.dark.acc; border { width: 3; color: root.c.edge } }
            Word { width: Math.max(54, implicitWidth); text: Pomodoro.time; color: Pomodoro.running ? root.c.fg : root.c.muted; font { pixelSize: 18; bold: true } Press { anchors.leftMargin: -46; anchors.rightMargin: -16; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() } }
        }
        Island {
            Blink {
                id: blink
                t: root.t; light: Look.light
                anchors.verticalCenter: parent.verticalCenter
                width: 46
                mood: root.picking || Command.open ? "look" : Notifs.now.length ? "alert" : root.measured && Stats.cpu > 60 ? "busy" : Media.playing ? "music" : "idle"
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
            visible: Net.cards.length > 0 || Vpn.state !== "" || !!Audio.speaker || Battery.here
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
                    Press { anchors.leftMargin: -42; onClicked: event => event.button === Qt.RightButton ? outputs.toggle(loud) : Audio.mute(); onWheel: event => Audio.wheel(event) }
                }
            }
            Row {
                visible: Battery.here
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9
                Word { text: Battery.charging ? "bat +" : "bat"; color: root.c.muted }
                Word { width: Math.max(39, implicitWidth); text: Battery.level + "%"; color: Battery.low ? root.c.pinkText : root.c.fg; font.bold: true; Press { anchors.leftMargin: -60; onClicked: Busy.toggle("config") } }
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
            Word { text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.muted; Press { anchors.leftMargin: -16; anchors.rightMargin: -6; onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") } }
            // The sign for config, at the time: nothing that comes or goes moves it.
            Picto { anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; color: root.c.fg; path: "M3 7h7M16 7h3M3 15h3M12 15h7M10 7a3 3 0 1 0 6 0a3 3 0 1 0-6 0zM6 15a3 3 0 1 0 6 0a3 3 0 1 0-6 0z"; Press { anchors.leftMargin: -6; anchors.rightMargin: -6; onClicked: Busy.toggle("config") } }
            Word { text: Settings.time(clock.date); font { pixelSize: 24; bold: true } Press { anchors.leftMargin: -6; anchors.rightMargin: -16; onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") } }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Dock { t: root.t; c: root.c; screen: root.bar?.screen ?? null; visible: root.visible && !!root.bar && Look.shows("dock"); hidden: root.picking; onOffer: (w, item) => root.offer(w, item, this) }

    Popout {
        id: offers
        property var w: null
        t: root.t
        bar: root.bar
        wide: 340
        onVisibleChanged: if (!visible) w = null
        Column {
            x: 21; topPadding: 16; bottomPadding: 14
            width: 292
            Mono { t: root.t; width: parent.width; height: 34; text: offers.w ? Apps.title(offers.w) || Apps.of(offers.w).name.toLowerCase() : ""; color: offers.c.muted; font.pixelSize: 14 }
            Repeater {
                model: Windows.choices(offers.w)
                Entry { required property var modelData; t: root.t; c: offers.c; mark: false; text: modelData.name; onClicked: { const run = modelData.run; offers.visible = false; run() } }
            }
        }
    }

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
        keys: event => Notifs.key(event)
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
                boundsBehavior: Flickable.StopAtBounds
                readonly property var all: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : []
                model: ScriptModel { values: notes.all }
                Connections { target: Notifs; function onChosenChanged() { if (Notifs.chosen) notes.positionViewAtIndex(notes.all.indexOf(Notifs.chosen), ListView.Contain) } }
                // The first of a program and a day has a heading, the others lie close under it.
                delegate: Column {
                    id: kept
                    required property var modelData
                    required property int index
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null
                    width: notes.width
                    bottomPadding: 10
                    Item {
                        visible: !!kept.group && (kept.group.first || kept.group.notes.length > 1)
                        width: 532; height: 38
                        Pill { visible: kept.group?.first ?? false; y: 1; height: 30; t: root.t; c: list.c; on: true; text: (kept.group?.day ?? "").toLowerCase() }
                        Mono { t: root.t; visible: (kept.group?.notes.length ?? 0) > 1; anchors.right: parent.right; y: 8; text: (kept.group?.app ?? "").toLowerCase() + " · " + (kept.group?.notes.length ?? 0) + " notes"; color: list.c.muted; font.pixelSize: 14 }
                    }
                    Note { t: root.t; note: kept.modelData; plain: true; chosen: Notifs.chosen === kept.modelData }
                }
            }
        }
    }
}
