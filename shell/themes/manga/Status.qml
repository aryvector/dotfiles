import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.services

// The right side of the running head: the song, tray, network, VPN, volume, bell, date, the sign of config and time.
Row {
    id: root
    required property var s
    required property var t
    property var bar: null
    property real room: 10000        // how wide it may get: the song takes what the rest leaves
    spacing: 26

    component Meter: MouseArea {
        id: meter
        property string glyph           // none: NetMark
        property string value
        property bool strong: true
        signal wheeled(var event)
        readonly property color ink: strong ? root.s.fg : root.s.muted
        anchors.verticalCenter: parent.verticalCenter
        width: inside.width; height: 60
        enabled: !!root.bar
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onWheel: event => { event.accepted = false; wheeled(event) }
        Row {
            id: inside
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Glyph { visible: meter.glyph; anchors.verticalCenter: parent.verticalCenter; name: meter.glyph; ink: meter.ink }
            Loader { active: !meter.glyph; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: NetMark { ink: meter.ink; size: 24 } }
            Mono { s: root.s; color: meter.ink; font.bold: true; text: meter.value }
        }
    }

    // The screen is being recorded. First in the row, so nothing moves when it comes; a click ends it.
    Item {
        visible: Film.on
        anchors.verticalCenter: parent.verticalCenter
        width: filmed.x + filmed.width + 18; height: 38
        readonly property real lean: 0.2493 * height / 2
        Poly { points: [[parent.lean + 1.5, 1.5], [parent.width + parent.lean - 1.5, 1.5], [parent.width - parent.lean - 1.5, 36.5], [1.5 - parent.lean, 36.5]]; stroke: root.s.fg; thick: 3 }
        Rectangle { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8; color: "#ff4033" }
        Mono { id: filmed; x: 44; anchors.verticalCenter: parent.verticalCenter; s: root.s; font.bold: true; text: Film.time }
        MouseArea { anchors { fill: parent; topMargin: -14; bottomMargin: -10 } enabled: !!root.bar; onClicked: Film.toggle() }
    }
    // A click pauses it.
    MouseArea {
        id: song
        readonly property real free: { let used = 0; for (const other of root.children) if (other !== song && other.visible && other.width) used += other.width + root.spacing; return root.room - used }
        visible: Media.here && free > 130
        anchors.verticalCenter: parent.verticalCenter
        width: sung.width; height: 60
        opacity: Media.playing ? 1 : 0.5
        enabled: !!root.bar
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle()
        Row {
            id: sung
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Dela { id: sign; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.accText; font.pixelSize: 24; text: "♪" }
            Mono { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, Math.min(song.free, 340) - sign.width - 8); s: root.s; font { bold: true; strikeout: !Media.playing } text: Media.title }
        }
    }

    // Only while the computer is kept awake. A click opens config with the switch: one wrong click must not end a night of downloads.
    Key { visible: Switches.here.some(s => s.name === "awake" && s.on); anchors.verticalCenter: parent.verticalCenter; s: root.s; size: 14; on: true; button: !!root.bar; text: "awake"; onClicked: Busy.toggle("config") }
    Meter { visible: Pomodoro.begun; glyph: "clock"; strong: Pomodoro.running; value: Math.ceil(Pomodoro.left / 60) + (Pomodoro.resting ? " off" : " min"); onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() }
    Meter { visible: Battery.here; glyph: "power"; value: Battery.level + "%" + (Battery.charging ? " ↑" : Battery.low ? " !" : ""); onClicked: Busy.toggle("config") }
    Meter { visible: Updates.list.length > 0; glyph: "update"; value: Updates.list.length; onClicked: Busy.toggle("config", "updates") }

    Row {
        visible: icons.count > 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Repeater {
            id: icons
            model: SystemTray.items
            Sticker {
                id: icon
                required property var modelData
                s: root.s
                app: Apps.ofTray(modelData)
                visible: modelData.status !== Status.Passive
                on: modelData.status === Status.NeedsAttention
                MouseArea {
                    anchors { fill: parent; topMargin: -16; bottomMargin: -14 }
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
    Meter {
        id: net
        visible: Net.cards.length > 0
        // A fixed width, so the head does not twitch with every digit.
        value: Net.online ? Net.rate.padStart(4) + " mb/s" : "offline".padEnd(9)
        strong: Net.online
        onClicked: networks.toggle(net)
    }
    Meter {
        id: vpn
        visible: Vpn.state !== ""
        glyph: Vpn.state === "connected" ? "vpn" : "open"
        value: ({ connected: Vpn.place || "vpn", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "no vpn"
        strong: Vpn.state === "connected"
        // A click never switches it off: it would show the real address. It asks.
        onClicked: if (Vpn.state === "disconnected") Vpn.connect(); else if (off.toggle(vpn) !== false) Switches.question("vpn")
    }
    Meter {
        visible: !!Audio.speaker
        glyph: Audio.muted ? "silent" : "sound"
        value: Audio.muted ? "off" : String(Audio.volume)
        strong: !Audio.muted
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
        onWheeled: event => Audio.wheel(event)
    }
    Item {
        id: bell
        anchors.verticalCenter: parent.verticalCenter
        width: 34; height: 24
        Glyph { name: Notifs.quiet ? "quiet" : "bell"; ink: Notifs.quiet ? root.s.muted : root.s.fg }
        Rectangle {
            visible: Notifs.unread > 0
            x: 13; y: -13
            width: Math.max(26, count.implicitWidth + 12); height: 26
            radius: 13
            color: Notifs.quiet ? root.s.muted : root.s.acc
            border { width: 2; color: root.s.black }
            Mono { id: count; anchors.centerIn: parent; s: root.s; color: root.s.black; font { pixelSize: 16; bold: true } text: Notifs.unread }
        }
        MouseArea {
            anchors { fill: parent; topMargin: -22; bottomMargin: -20; leftMargin: -10; rightMargin: -10 }
            enabled: !!root.bar
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
        }
    }
    Hour { anchors.verticalCenter: parent.verticalCenter; s: root.s; button: !!root.bar }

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
        wide: 500
        title: "network"
        onVisibleChanged: if (visible) list_.setSource("Networks.qml", { s: root.s, width: 446 }); else { list_.source = ""; Switches.ask = "" }
        Item {
            width: parent.width; height: Math.max(list_.height + 18, Switches.ask ? 560 : 0)
            Loader { id: list_; x: 22 }
            Ask { s: root.s; x: 14; y: 290; width: 462; tip: Qt.point(231, -30) }
        }
    }
    Popout {
        id: off
        s: root.s
        bar: root.bar
        wide: 500
        title: "vpn"
        onVisibleChanged: if (!visible) Switches.ask = ""
        Connections { target: Switches; function onAskChanged() { if (!Switches.ask) off.visible = false } }
        Item {
            width: parent.width; height: 296
            Ask { s: root.s; x: 14; y: 30; width: 462; tip: Qt.point(231, -30) }
        }
    }
    Popout {
        id: trayMenu
        property var item: null
        s: root.s
        bar: root.bar
        title: item ? Apps.ofTray(item).name : ""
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
        wide: 660
        title: "notifications · " + (Notifs.all.length || "none")
        onKey: event => Notifs.key(event)
        Connections { target: Notifs; function onChosenChanged() { const i = notes.model.values.indexOf(Notifs.chosen); if (i >= 0) notes.positionViewAtIndex(i, ListView.Contain) } }
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            Item {
                width: parent.width
                height: 48
                Row {
                    anchors { right: parent.right; rightMargin: 16 }
                    spacing: 10
                    Key { s: root.s; text: Notifs.quiet ? "quiet: on" : "quiet: off"; on: Notifs.quiet; button: true; onClicked: Notifs.toggleQuiet() }
                    Key { s: root.s; visible: Notifs.all.length > 0; text: "clear all"; button: true; onClicked: Notifs.clear() }
                }
            }
            Column {
                visible: !Notifs.all.length
                width: parent.width
                bottomPadding: 20
                Inked { anchors.horizontalCenter: parent.horizontalCenter; s: root.s; size: 84; edge: 3; fill: root.s.bg; ink: root.s.fg; text: "シーン" }
                Serif { width: parent.width; topPadding: 14; horizontalAlignment: Text.AlignHCenter; s: root.s; font.pixelSize: 24; text: "No notifications." }
            }
            ListView {
                id: notes
                x: 12
                width: parent.width - 24
                height: Math.min(contentHeight, 1100)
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
                    Dela { visible: entry.head && !!entry.group?.first; x: 10; topPadding: 6; bottomPadding: 4; s: root.s; font.pixelSize: 24; text: entry.group?.day.toLowerCase() ?? "" }
                    Item {
                        visible: entry.head
                        width: parent.width; height: 40
                        Sticker { x: 10; y: 4; width: 32; height: 32; s: root.s; app: entry.group?.who ?? ({ emblem: "", name: " " }) }
                        Mono { x: 52; height: 40; verticalAlignment: Text.AlignVCenter; s: root.s; font { pixelSize: 16; bold: true } text: "// " + (entry.group?.app.toLowerCase() ?? "") + (entry.group?.notes.length > 1 ? " · " + entry.group.notes.length : "") }
                    }
                    Notice { width: parent.width; s: root.s; note: entry.modelData; dated: true }
                }
            }
        }
    }
}
