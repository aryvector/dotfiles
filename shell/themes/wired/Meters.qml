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
        signal wheel(var event)
        height: parent.height
        implicitWidth: name.width + (value ? 8 + Math.max(room.width, says.implicitWidth) : 0)
        Mono { id: name; t: root.t; width: meter.mark || implicitWidth; anchors.verticalCenter: parent.verticalCenter; text: meter.label; color: root.c.muted; font.pixelSize: 14 }
        TextMetrics { id: room; font: says.font; text: meter.widest }
        Mono { id: says; t: root.t; anchors { left: name.right; leftMargin: 8; verticalCenter: parent.verticalCenter } text: meter.value; color: meter.strong ? root.c.fg : root.c.muted; font.pixelSize: 14 }
        MouseArea {
            anchors { fill: parent; leftMargin: -10; rightMargin: -10 }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => meter.clicked(event)
            onWheel: event => { event.accepted = false; meter.wheel(event) }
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
                }
            }
        }
    }
    Meter {
        visible: !!Audio.speaker
        mark: 24
        onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
        onWheel: event => Audio.wheel(event)
        Sign { anchors.verticalCenter: parent.verticalCenter; size: 24; name: Audio.muted ? "mute" : "sound" + (Audio.volume < 1 ? 0 : Audio.volume < 50 ? 1 : 2); ink: Audio.muted ? root.c.muted : root.c.fg }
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
        mark: 24
        onClicked: devices.toggle(blue)
        // Bright with a device on it, crossed out while it is off.
        Sign { anchors.verticalCenter: parent.verticalCenter; size: 24; name: "bluetooth"; ink: blue.one?.linked.length > 0 ? root.c.fg : root.c.muted }
        Rectangle { visible: !blue.one?.on; anchors.centerIn: parent; width: 26; height: 3; rotation: -45; color: root.c.muted }
    }
    Meter {
        id: power
        visible: Switches.profile !== "" && Switches.profile !== "balanced"      // only what is not as usual
        mark: 20
        value: Switches.profile
        onClicked: profiles.toggle(power)
        Sign { anchors.verticalCenter: parent.verticalCenter; size: 24; name: "bolt"; ink: root.c.fg }
    }
    Meter {
        visible: Pomodoro.begun
        label: Pomodoro.name
        value: Pomodoro.time
        strong: Pomodoro.running
        onClicked: Busy.toggle("config")
    }
    Meter {
        visible: Battery.here
        mark: 26
        value: Battery.level + "%"
        widest: "100%"
        onClicked: Busy.toggle("config")
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 24; height: 14
            color: "transparent"
            border { width: 2; color: Battery.low ? root.c.acc : root.c.fg }
            Rectangle { x: 24; y: 4; width: 2; height: 6; color: parent.border.color }
            Rectangle { x: 4; y: 4; width: 16 * Battery.level / 100; height: 6; color: parent.border.color }
            Sign { visible: Battery.plugged; anchors.centerIn: parent; size: 12; name: "bolt"; ink: root.c.acc }
        }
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
        wide: 600
        keys: event => Notifs.key(event)
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); if (!visible) Notifs.readAll() }
        Loader { width: parent.width; active: list.visible; sourceComponent: Messages { t: root.t; c: root.c; most: Math.min(1100, (list.screen?.height ?? 1440) / list.unit - 180) } }
    }
}
