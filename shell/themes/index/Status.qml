import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.services

// The right side of the breadcrumb, in words: volume, network, VPN, tray, notes, date, the sign of control, time.
Row {
    id: root
    required property var s
    property var bar: null
    property real room: 10000        // how wide it may get: the song takes what the rest leaves
    spacing: 20

    component Fact: MouseArea {
        id: fact
        property string name
        property string value
        property color ink: root.s.fg
        property Component mark: null      // a picture in place of the name
        signal wheeled(var event)
        anchors.verticalCenter: parent.verticalCenter
        width: inside.width; height: 50
        enabled: !!root.bar
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onWheel: event => { event.accepted = false; wheeled(event) }
        Row {
            id: inside
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            Loader { visible: active; active: !!fact.mark; anchors.verticalCenter: parent.verticalCenter; sourceComponent: fact.mark }
            Mono { visible: text; s: root.s; color: root.s.muted; text: fact.name }
            Mono { s: root.s; color: fact.ink; text: fact.value }
        }
    }

    // While the screen is recorded. It stands at the end that moves nothing else; a click stops it.
    Fact {
        visible: Film.on
        mark: Rectangle { width: 13; height: 13; radius: 7; color: "#ff3b30" }
        value: Film.time
        onClicked: Film.toggle()
    }

    // The song, in the room that is left between the workspaces and the rest. A click pauses it.
    MouseArea {
        id: song
        readonly property real free: { let used = 0; for (const other of root.children) if (other !== song && other.visible && other.width) used += other.width + root.spacing; return root.room - used }
        visible: Media.here && free > 110
        anchors.verticalCenter: parent.verticalCenter
        width: note_.width; height: 50
        opacity: Media.playing ? 1 : 0.5
        enabled: !!root.bar
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle()
        Row {
            id: note_
            height: parent.height
            spacing: 9
            Mono { id: sign; height: parent.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; text: Media.playing ? "▸" : "‖" }
            Mono { height: parent.height; width: Math.min(implicitWidth, Math.min(song.free, 420) - sign.width - 9); verticalAlignment: Text.AlignVCenter; s: root.s; text: Media.title }
        }
    }

    // Only while the computer is kept awake. A click opens control with the switch: one wrong click must not end a night of downloads.
    Fact { visible: Switches.here.some(s => s.name === "awake" && s.on); name: "sleep"; value: "off"; ink: root.s.accText; onClicked: Busy.toggle("config") }
    Fact { visible: Pomodoro.begun; name: Pomodoro.name; value: Math.ceil(Pomodoro.left / 60) + " min"; ink: Pomodoro.running ? root.s.fg : root.s.muted; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() }
    Fact { visible: Updates.list.length > 0; name: "upd"; value: Updates.list.length; onClicked: Busy.toggle("config", "updates") }
    Fact { visible: Battery.here; name: "bat"; value: Battery.level + "%" + (Battery.charging ? " ↑" : ""); ink: Battery.low ? root.s.accText : root.s.fg; onClicked: Busy.toggle("config") }
    Fact {
        visible: !!Audio.speaker
        name: "vol"
        value: Audio.muted ? "off" : String(Audio.volume)
        ink: Audio.muted ? root.s.muted : root.s.fg
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
        onWheeled: event => Audio.wheel(event)
    }
    Fact {
        id: net
        visible: Net.cards.length > 0
        mark: NetMark { ink: net.ink }
        // A fixed width, so the bar does not twitch with every digit.
        value: Net.online ? "↓ " + Net.rate.padStart(4) + " mb/s" : "offline"
        ink: Net.online ? root.s.fg : root.s.muted
        onClicked: networks.toggle(net)
    }
    Fact {
        id: vpn
        visible: Vpn.state !== ""
        name: "vpn"
        value: ({ connected: Vpn.place || "on", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "off"
        ink: Vpn.state === "connected" ? root.s.accText : root.s.fg
        // A click never switches it off: it would show the real address. It asks.
        onClicked: if (Vpn.state === "disconnected") Vpn.connect(); else if (off.toggle(vpn) !== false) Switches.question("vpn")
    }
    Row {
        visible: icons.count > 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Repeater {
            id: icons
            model: SystemTray.items
            Tile {
                id: icon
                required property var modelData
                width: 26; height: 26
                s: root.s
                bare: true
                app: Apps.ofTray(modelData)
                visible: modelData.status !== Status.Passive
                on: modelData.status === Status.NeedsAttention
                MouseArea {
                    anchors { fill: parent; topMargin: -12; bottomMargin: -12 }
                    enabled: !!root.bar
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
    }
    Fact {
        id: bell
        name: "notes"
        value: Notifs.quiet ? "quiet" : String(Notifs.unread)
        ink: Notifs.quiet || !Notifs.unread ? root.s.muted : root.s.accText
        onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
    }
    Mono { anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.muted; text: Settings.date(clock.date, "ddd d MMM").toLowerCase()
        MouseArea { anchors { fill: parent; topMargin: -14; bottomMargin: -14 } enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
    }
    Tile {
        anchors.verticalCenter: parent.verticalCenter
        width: 26; height: 26
        s: root.s
        bare: true
        app: ({ emblem: "settings", name: "control" })
        on: Busy.sheet === "config"
        MouseArea { anchors { fill: parent; margins: -12; leftMargin: -10; rightMargin: -10 } enabled: !!root.bar; onClicked: Busy.toggle("config") }
    }
    Mono { anchors.verticalCenter: parent.verticalCenter; s: root.s; font.bold: true; text: Settings.time(clock.date)
        MouseArea { anchors { fill: parent; topMargin: -14; bottomMargin: -14; leftMargin: -10; rightMargin: -24 } enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Connections {
        target: Hyprland
        enabled: !!root.bar
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }
    // The networks are searched for only while they are open.
    Popout {
        id: networks
        s: root.s
        bar: root.bar
        wide: 520
        crumbs: [Quickshell.env("USER"), "network"]
        onVisibleChanged: if (visible) list_.setSource("Networks.qml", { s: root.s, width: 472 }); else { list_.source = ""; Switches.ask = "" }
        Item {
            width: parent.width; height: Math.max(list_.height + 24, Switches.ask ? 460 : 0)
            Loader { id: list_; x: 22; y: 16 }
            Ask { s: root.s; x: 22; y: 206; width: 472 }
        }
    }
    Popout {
        id: off
        s: root.s
        bar: root.bar
        wide: 520
        crumbs: [Quickshell.env("USER"), "vpn"]
        onVisibleChanged: if (!visible) Switches.ask = ""
        Connections { target: Switches; function onAskChanged() { if (!Switches.ask) off.visible = false } }
        Item {
            width: parent.width; height: 268
            Ask { s: root.s; x: 22; y: 18; width: 472 }
        }
    }
    Popout {
        id: trayMenu
        property var item: null
        s: root.s
        bar: root.bar
        crumbs: ["tray", item ? Apps.ofTray(item).name : ""]
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { s: root.s; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }
    Popout {
        id: list
        s: root.s
        bar: root.bar
        wide: 620
        crumbs: [Quickshell.env("USER"), "notes"]
        note: "super + a"
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        onKey: event => Notifs.key(event)
        Connections { target: Notifs; function onChosenChanged() { const i = notes.model.values.indexOf(Notifs.chosen); if (i >= 0) notes.positionViewAtIndex(i, ListView.Contain) } }
        Column {
            width: parent.width
            Item {
                width: parent.width; height: 62
                Section { x: 18; y: 22; width: parent.width - 36 - buttons.width - 16; s: root.s; title: "notes"; lit: Notifs.all.length > 0; count: Notifs.all.length ? Notifs.all.length + " kept" : "none" }
                Row {
                    id: buttons
                    anchors { right: parent.right; rightMargin: 18 }
                    y: 18
                    spacing: 10
                    Pill { s: root.s; text: Notifs.quiet ? "quiet: on" : "quiet: off"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                    Pill { s: root.s; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
                }
            }
            Column {
                visible: !Notifs.all.length
                width: parent.width
                topPadding: 14; bottomPadding: 34
                Serif { width: parent.width; horizontalAlignment: Text.AlignHCenter; s: root.s; font.pixelSize: 27; text: "no notes." }
                Mono { width: parent.width; topPadding: 6; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: "what programs say is kept here until you clear it" }
            }
            ListView {
                id: notes
                x: 18
                width: parent.width - 36
                height: Math.min(contentHeight + 12, 1100)
                visible: Notifs.all.length > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                // The first of a program has its name over it, and the day where a new one begins.
                delegate: Column {
                    id: entry
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes.includes(modelData)) ?? null
                    readonly property bool head: group?.notes[0] === modelData
                    width: notes.width
                    Serif { visible: entry.head && entry.group.first; topPadding: 6; bottomPadding: 6; s: root.s; font.pixelSize: 27; text: entry.group?.day.toLowerCase() ?? "" }
                    Item {
                        visible: entry.head
                        width: parent.width; height: 38
                        Tile { id: face; width: 26; height: 26; bare: true; s: root.s; app: entry.group?.who ?? ({ emblem: "", name: " " }) }
                        Mono { x: 36; height: 26; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: (entry.group?.app.toLowerCase() ?? "") + (entry.group?.notes.length > 1 ? " · " + entry.group.notes.length : "") }
                    }
                    Notice { width: parent.width; s: root.s; note: entry.modelData; dated: true }
                }
            }
        }
    }
}
