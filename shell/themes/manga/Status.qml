import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.services

// The right side of the running head: tray, network, VPN, volume, bell, time.
Row {
    id: root
    required property var s
    required property var t
    property var bar: null
    spacing: 26

    component Meter: MouseArea {
        id: meter
        property string glyph           // none: NetMark
        property string value
        property bool strong: true
        signal wheeled(int by)
        readonly property color ink: strong ? root.s.fg : root.s.muted
        anchors.verticalCenter: parent.verticalCenter
        width: inside.width; height: 60
        enabled: !!root.bar
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onWheel: event => wheeled(event.angleDelta.y > 0 ? 1 : -1)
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
    // Only while the computer is kept awake. A click opens config with the switch: one wrong click must not end a night of downloads.
    Key { visible: Switches.here.some(s => s.name === "awake" && s.on); anchors.verticalCenter: parent.verticalCenter; s: root.s; size: 14; on: true; button: !!root.bar; text: "awake"; onClicked: Busy.toggle("config") }
    Meter { visible: Pomodoro.running; glyph: "clock"; value: Math.ceil(Pomodoro.left / 60) + (Pomodoro.resting ? " off" : " min"); onClicked: Busy.toggle("config") }
    Meter { visible: Updates.list.length > 0; glyph: "update"; value: Updates.list.length; onClicked: Busy.toggle("config") }
    Sticker {
        anchors.verticalCenter: parent.verticalCenter
        s: root.s
        app: ({ emblem: "settings", name: "config" })
        on: Busy.sheet === "config"
        MouseArea { anchors { fill: parent; topMargin: -16; bottomMargin: -14 } enabled: !!root.bar; onClicked: Busy.toggle("config") }
    }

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
                    onWheel: event => icon.modelData.scroll(event.angleDelta.y, false)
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
        onWheeled: by => Audio.step(2 * by)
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
    Dela {
        anchors.verticalCenter: parent.verticalCenter
        s: root.s
        font.pixelSize: 28
        text: Qt.formatTime(clock.date, "hh:mm")
        MouseArea { anchors { fill: parent; margins: -16; rightMargin: -40 } enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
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
                model: ScriptModel { values: list.visible ? Notifs.all : [] }
                delegate: Notice {
                    required property var modelData
                    width: notes.width
                    s: root.s
                    note: modelData
                    dated: true
                }
            }
        }
    }
}
