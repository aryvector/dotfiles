import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.services

// The instruments at the end of the wire: volume, network, VPN, the tray and what is new.
Row {
    id: root
    required property var t
    required property var c
    required property var bar       // the window it stands in
    spacing: 20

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
        Mono { id: name; t: root.t; width: meter.mark || implicitWidth; anchors.verticalCenter: parent.verticalCenter; text: meter.label; color: root.c.muted; font.pixelSize: 14 }
        TextMetrics { id: room; font: says.font; text: meter.widest }
        Mono { id: says; t: root.t; anchors { left: name.right; leftMargin: 8; verticalCenter: parent.verticalCenter } text: meter.value; color: meter.strong ? root.c.fg : root.c.muted; font.pixelSize: 14 }
        MouseArea {
            anchors { fill: parent; leftMargin: -10; rightMargin: -10 }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => meter.clicked(event)
            onWheel: event => meter.wheel(event.angleDelta.y > 0 ? 1 : -1)
        }
    }

    Row {
        visible: icons.count > 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Repeater {
            id: icons
            model: SystemTray.items
            Emblem {
                id: icon
                required property var modelData
                t: root.t; c: root.c
                width: 24; height: 24
                opacity: modelData.status === Status.NeedsAttention ? 1 : 0.8
                app: Apps.ofTray(modelData)
                visible: modelData.status !== Status.Passive
                Rectangle { visible: parent.modelData.status === Status.NeedsAttention; x: 20; y: -2; width: 6; height: 6; color: root.c.acc }
                MouseArea {
                    anchors { fill: parent; topMargin: -20; bottomMargin: -20; leftMargin: -4; rightMargin: -4 }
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
        NetMark { anchors.verticalCenter: parent.verticalCenter; ink: root.c.fg; square: true }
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
    Item {
        id: bell
        height: parent.height
        implicitWidth: 74
        readonly property bool some: Notifs.unread > 0 && !Notifs.quiet
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 26
            color: over.containsMouse ? root.c.ghost : "transparent"
            border { width: 1; color: bell.some ? root.c.tone : root.c.line }
            Mono { t: root.t; anchors.centerIn: parent; text: Notifs.quiet ? "quiet " + Notifs.unread : Notifs.unread + " new"; color: bell.some ? root.c.acc : root.c.muted; font.pixelSize: 14 }
        }
        MouseArea {
            id: over
            anchors.fill: parent
            hoverEnabled: true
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

    Emblem {
        anchors.verticalCenter: parent.verticalCenter
        t: root.t; c: root.c
        width: 24; height: 24
        app: ({ emblem: "settings", name: "config" })
        on: Busy.sheet === "config"
        Rectangle { z: -1; visible: parent.on; anchors { fill: parent; margins: -4 } color: root.c.acc }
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
        wide: 568
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            Item {
                width: parent.width
                height: 57
                Head { t: root.t; c: root.c; x: 20; width: parent.width - 40; text: "messages"; calm: true }
                Row {
                    anchors { right: parent.right; rightMargin: 20 }
                    y: 10
                    spacing: 10
                    Key { t: root.t; c: root.c; keys: [Notifs.quiet ? "quiet: on" : "quiet: off"]; lit: Notifs.quiet; button: true; onClicked: Notifs.toggleQuiet() }
                    Key { t: root.t; c: root.c; visible: Notifs.all.length > 0; keys: ["clear all"]; button: true; onClicked: Notifs.clear() }
                }
            }
            Mono { visible: !Notifs.all.length; t: root.t; x: 20; height: 48; topPadding: 6; text: "nothing new."; color: root.c.muted }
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
