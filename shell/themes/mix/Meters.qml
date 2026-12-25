import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.services

// The right side of the bar: volume, network, VPN, the tray and what is new.
Row {
    id: root
    required property var t
    required property var c
    required property var bar       // the window it stands in
    spacing: 26

    component Meter: Item {
        id: meter
        property string label
        property real mark: 0               // the width of a picture in place of the label
        property string value
        property string widest: value       // so the bar does not twitch with every digit
        property bool strong: true
        signal clicked(var event)
        signal wheel(int by)
        height: parent.height
        implicitWidth: name.width + 8 + Math.max(room.width, says.implicitWidth)
        Mono { id: name; t: root.t; width: meter.mark || implicitWidth; anchors.verticalCenter: parent.verticalCenter; text: meter.label; color: root.c.muted }
        TextMetrics { id: room; font: says.font; text: meter.widest }
        Mono { id: says; t: root.t; anchors { left: name.right; leftMargin: 8; verticalCenter: parent.verticalCenter } text: meter.value; color: meter.strong ? root.c.fg : root.c.muted }
        MouseArea {
            anchors { fill: parent; leftMargin: -13; rightMargin: -13 }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => meter.clicked(event)
            onWheel: event => meter.wheel(event.angleDelta.y > 0 ? 1 : -1)
        }
    }

    Row {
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
                    anchors { fill: parent; topMargin: -16; bottomMargin: -16 }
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
        visible: !!Audio.speaker
        label: "vol"
        value: Audio.muted ? "off" : String(Audio.volume)
        widest: "100"
        strong: !Audio.muted
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
        onWheel: by => Audio.step(2 * by)
    }
    Meter {
        id: net
        visible: Net.cards.length > 0
        mark: 18
        value: Net.online ? `↓ ${Net.rate} mb/s` : "off"
        widest: Net.online ? "↓ 10.0 mb/s" : "off"
        strong: Net.online
        onClicked: networks.toggle(net)
        NetMark { anchors.verticalCenter: parent.verticalCenter; ink: root.c.fg }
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
        value: ({ saver: "low", balanced: "mid", fast: "max" })[Switches.profile] ?? ""
        onClicked: profiles.toggle(power)
    }
    Meter {
        visible: Pomodoro.running
        label: Pomodoro.resting ? "break" : "focus"
        value: Math.ceil(Pomodoro.left / 60) + "m"
        onClicked: Busy.toggle("config")
    }
    // Lit while the computer is kept awake. A click opens config with the switch: one wrong click must not end a night of downloads.
    Key {
        visible: Switches.here.some(s => s.name === "awake" && s.on)
        anchors.verticalCenter: parent.verticalCenter
        t: root.t; c: root.c
        keys: ["awake"]; lit: true; button: true
        onClicked: Busy.toggle("config")
    }
    Meter {
        id: bell
        label: Notifs.quiet ? "quiet" : "new"
        value: String(Notifs.unread)
        widest: "00"
        strong: Notifs.unread > 0
        onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
        Rectangle { visible: Notifs.unread > 0 && !Notifs.quiet; x: 0; y: 46; width: parent.width; height: 3; color: root.c.acc }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    Emblem {
        id: gear
        anchors.verticalCenter: parent.verticalCenter
        t: root.t
        app: ({ emblem: "settings", name: "config" })
        on: Busy.sheet === "config"
        MouseArea { anchors { fill: parent; margins: -10 } onClicked: Busy.toggle("config") }
    }
    // Lists that are only there while they are open: they search for networks and devices.
    component Lists: Popout {
        id: lists
        property string what
        t: root.t; c: root.c
        bar: root.bar
        wide: 480
        onVisibleChanged: if (visible && what) list_.setSource(what + ".qml", { t: root.t, c: root.c, width: 436 }); else { list_.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(list_.height + 32, Switches.ask ? what ? 430 : 260 : 0)
            Loader { id: list_; x: 20; y: 16 }
            Ask { t: root.t; c: root.c; x: 20; y: lists.what ? 180 : 20; width: 420 }
        }
    }
    Lists { id: networks; what: "Networks" }
    Lists { id: off }
    Lists { id: devices; what: "Devices" }
    Lists { id: profiles; what: "Profiles" }

    Popout {
        id: trayMenu
        property var item: null
        t: root.t; c: root.c
        bar: root.bar
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { t: root.t; c: root.c; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }

    Popout {
        id: list
        t: root.t; c: root.c
        bar: root.bar
        wide: 640
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            Item {
                width: parent.width
                height: 54
                Mono { t: root.t; x: 24; anchors.verticalCenter: parent.verticalCenter; text: "// notifications · " + (Notifs.all.length || "none"); color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
                Row {
                    anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Key { t: root.t; c: root.c; keys: [Notifs.quiet ? "quiet: on" : "quiet: off"]; lit: Notifs.quiet; button: true; onClicked: Notifs.toggleQuiet() }
                    Key { t: root.t; c: root.c; visible: Notifs.all.length > 0; keys: ["clear all"]; button: true; onClicked: Notifs.clear() }
                }
            }
            Serif { visible: !Notifs.all.length; t: root.t; x: 24; height: 60; text: "nothing new"; color: root.c.muted; font.italic: true }
            ListView {
                width: parent.width
                height: Math.min(contentHeight, 1100)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? Notifs.all : [] }
                delegate: Note { required property var modelData; width: ListView.view.width; t: root.t; c: root.c; note: modelData }
            }
        }
    }
}
