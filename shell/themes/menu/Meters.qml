import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.services

// The right side of the bar: the song, volume, network, VPN, tray, bell.
Row {
    id: root
    required property var t
    required property var bar       // the window it stands in
    property real room: 10000       // how wide it may get: the song takes what the rest leaves
    readonly property var c: t.now
    spacing: 18

    component Meter: Text {
        id: meter
        property string label
        property string value
        property string unit
        property bool strong: true
        signal clicked(var event)
        signal wheel(var event)
        anchors.verticalCenter: parent.verticalCenter
        text: `${label && label + " "}<font color="${strong ? root.c.fg : root.c.muted}">${value.replace(/ /g, "&nbsp;")}</font>${unit}`
        textFormat: Text.StyledText
        color: root.c.muted
        font { family: root.t.fonts.mono; pixelSize: 14 }
        MouseArea {
            anchors { fill: parent; topMargin: -16; bottomMargin: -16; leftMargin: -9; rightMargin: -9 }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => meter.clicked(event)
            onWheel: event => { event.accepted = false; meter.wheel(event) }
        }
    }

    // While the screen is recorded. It stands at the end that moves nothing else; a click stops it.
    Slant {
        visible: Film.on
        anchors.verticalCenter: parent.verticalCenter
        width: film.implicitWidth + 28
        height: 28
        Rectangle { anchors.fill: parent; antialiasing: true; color: "transparent"; border { width: 2; color: "#ff3b30" } }
        Slant {
            lean: -parent.lean
            anchors.fill: parent
            Row {
                id: film
                anchors.centerIn: parent
                spacing: 9
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: "#ff3b30" }
                Text { text: Film.time; color: root.c.fg; font { family: root.t.fonts.mono; pixelSize: 16; bold: true } }
            }
        }
        MouseArea { anchors { fill: parent; topMargin: -12; bottomMargin: -12 } onClicked: Film.toggle() }
    }
    // A click pauses it.
    MouseArea {
        id: song
        readonly property real free: { let used = 0; for (const other of root.children) if (other !== song && other.visible && other.width) used += other.width + root.spacing; return root.room - used }
        visible: Media.here && free > 110
        anchors.verticalCenter: parent.verticalCenter
        width: sung.width; height: 53
        opacity: Media.playing ? 1 : 0.5
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard", "media") : Media.toggle()
        Row {
            id: sung
            height: parent.height
            spacing: 8
            Text { id: sign; anchors.verticalCenter: parent.verticalCenter; text: "♪"; color: root.c.accText; font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 18 } }
            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, Math.min(song.free, 360) - sign.width - 8); elide: Text.ElideRight; lines: 1; text: Media.title; font.strikeout: !Media.playing }
        }
    }
    // Lit while the computer is kept awake. A click opens the panel with the switch: one wrong click must not end a night of downloads.
    Slant {
        visible: Switches.here.some(s => s.name === "awake" && s.on)
        anchors.verticalCenter: parent.verticalCenter
        width: kept.implicitWidth + 24
        height: 24
        Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc }
        Mono { id: kept; t: root.t; up: true; anchors.centerIn: parent; text: "awake"; color: root.c.black; font.bold: true }
        MouseArea { anchors { fill: parent; topMargin: -14; bottomMargin: -14 } onClicked: Busy.toggle("config") }
    }
    Meter {
        visible: Pomodoro.begun
        label: Pomodoro.name
        value: Math.ceil(Pomodoro.left / 60) + "m"
        strong: Pomodoro.running
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle()
    }
    Meter {
        visible: Battery.here
        label: "bat"
        value: Battery.level + "%" + (Battery.charging ? " ↑" : Battery.low ? " !" : "")
        onClicked: Busy.toggle("config")
    }
    Meter {
        visible: Updates.list.length > 0
        label: "upd"
        value: String(Updates.list.length)
        onClicked: Busy.toggle("config", "updates")
    }
    Meter {
        visible: !!Audio.speaker
        label: "vol"
        value: Audio.muted ? "off" : String(Audio.volume)
        strong: !Audio.muted
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
        onWheel: event => Audio.wheel(event)
    }
    Meter {
        id: net
        visible: Net.cards.length > 0
        leftPadding: 26
        NetMark { anchors.verticalCenter: parent.verticalCenter; ink: Net.online ? root.c.fg : root.c.muted }
        // A fixed width, so the bar does not twitch with every digit.
        value: Net.online ? "↓ " + Net.rate.padStart(4) : "off"
        unit: Net.online ? " mb/s" : ""
        strong: Net.online
        onClicked: networks.toggle(net)
    }
    Meter {
        id: vpn
        visible: Vpn.state !== ""
        label: "vpn"
        value: ({ connected: Vpn.place || "on", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "off"
        strong: Vpn.state === "connected"
        // A click never switches it off: it would show the real address. It asks.
        onClicked: if (Vpn.state === "disconnected") Vpn.connect(); else if (off.toggle(vpn) !== false) Switches.question("vpn")
    }
    Meter {
        id: blue
        readonly property var one: Switches.here.find(s => s.name === "bluetooth")
        visible: !!one
        label: "bt"
        value: one?.on ? "on" : "off"
        strong: one?.linked.length > 0
        onClicked: devices.toggle(blue)
    }
    Meter {
        id: power
        visible: Switches.profile !== ""
        label: "pwr"
        value: Switches.profile
        onClicked: profiles.toggle(power)
    }

    Row {
        id: tray
        visible: icons.count > 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
            id: icons
            model: SystemTray.items
            Emblem {
                id: icon
                required property var modelData
                t: root.t
                app: Apps.ofTray(modelData)
                visible: modelData.status !== Status.Passive
                on: modelData.status === Status.NeedsAttention
                MouseArea {
                    anchors.fill: parent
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

    // Chartreuse with something new in it, an outline without, crossed out while it is told to be quiet.
    Slant {
        id: bell
        readonly property bool lit: Notifs.unread > 0 && !Notifs.quiet
        anchors.verticalCenter: parent.verticalCenter
        width: count.implicitWidth + 24
        height: 24
        Rectangle {
            anchors.fill: parent
            antialiasing: true
            color: bell.lit ? root.c.acc : "transparent"
            border { width: bell.lit ? 0 : 2; color: root.c.muted }
        }
        Slant {
            lean: -parent.lean
            anchors.fill: parent
            Text {
                id: count
                anchors.centerIn: parent
                text: `<b>${Notifs.unread}</b> ${Notifs.quiet ? "quiet" : "new"}`
                textFormat: Text.StyledText
                color: bell.lit ? root.c.black : root.c.muted
                font { family: root.t.fonts.mono; pixelSize: 14 }
            }
        }
        MouseArea {
            anchors { fill: parent; topMargin: -14; bottomMargin: -14 }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    // Lists that are only there while they are open: they search for networks and devices.
    component Lists: Popout {
        id: lists
        property string what
        t: root.t
        bar: root.bar
        wide: 480
        onVisibleChanged: if (visible && what) list_.setSource(what + ".qml", { t: root.t, width: 418 }); else { list_.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(list_.height + 24, Switches.ask ? what ? 460 : 250 : 0)
            Loader { id: list_; x: 28; y: 14 }
            Ask { t: root.t; x: 34; y: lists.what ? 226 : 14; width: 400; small: true }
        }
    }
    Lists { id: networks; what: "Networks"; title: "network" }
    Lists { id: off; title: "vpn" }
    Lists { id: devices; what: "Devices"; title: "bluetooth" }
    Lists { id: profiles; what: "Profiles"; title: "power profile" }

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
            sourceComponent: TrayMenu { t: root.t; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 640
        onKey: event => Notifs.key(event)
        Connections { target: Notifs; function onChosenChanged() { const i = notes.model.values.indexOf(Notifs.chosen); if (i >= 0) notes.positionViewAtIndex(i, ListView.Contain) } }
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            Item {
                width: parent.width
                height: 40
                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "// notifications · " + (Notifs.all.length || "none")
                    color: root.c.muted
                    font { family: root.t.fonts.mono; pixelSize: 14; letterSpacing: 1.1 }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Chip {
                        t: root.t
                        key: Notifs.quiet ? "quiet: on" : "quiet: off"
                        fill: Notifs.quiet ? root.c.acc : root.c.fg
                        button: true
                        onClicked: Notifs.toggleQuiet()
                    }
                    Chip {
                        t: root.t
                        visible: Notifs.all.length > 0
                        key: "clear all"
                        button: true
                        onClicked: Notifs.clear()
                    }
                }
            }
            Item {
                width: parent.width
                height: notes.height
                clip: true
                ListView {
                    id: notes
                    x: 62               // room for the lean of an open one
                    width: 520
                    height: Math.min(contentHeight, 1100)
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                    // The first of a program has its name over it, and the day where a new one begins.
                    delegate: Column {
                        id: entry
                        required property var modelData
                        readonly property var group: Notifs.groups.find(group => group.notes.includes(modelData)) ?? null
                        readonly property bool head: group?.notes[0] === modelData
                        width: notes.width
                        Display { visible: entry.head && !!entry.group?.first; t: root.t; height: 44; verticalAlignment: Text.AlignVCenter; text: entry.group?.day ?? ""; color: root.c.fg; font.pixelSize: 32 }
                        Item {
                            visible: entry.head
                            width: parent.width; height: 48
                            Emblem { id: face; y: 8; t: root.t; app: entry.group?.who ?? ({ emblem: "", name: " " }) }
                            Display { x: 44; y: 12; t: root.t; text: (entry.group?.app ?? "") + (entry.group?.notes.length > 1 ? " · " + entry.group.notes.length : ""); color: root.c.fg; font.pixelSize: 24 }
                        }
                        Notice { t: root.t; note: entry.modelData; dated: true }
                    }
                }
            }
        }
    }
}
