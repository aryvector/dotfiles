import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.services
import "kit.js" as Kit

// The right side of the bar: what is only there now and then, the tray, the machine, the date, settings, the time.
Row {
    id: root
    required property var s
    property var bar: null

    component Cut: Item {
        width: 30; height: 52
        Lean { x: 5; y: 7; width: 20; height: 37; by: 18; fill: root.s.line }
    }
    // A sign, with words beside it if there are any.
    component Fact: MouseArea {
        id: fact
        property string sign
        property string value
        property color ink: root.s.fg
        width: 36 + (value ? words.implicitWidth + 8 : 0); height: 52
        enabled: !!root.bar
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        Sign { visible: !!fact.sign; x: 8; y: 16; width: 19; height: 19; name: fact.sign; ink: fact.containsMouse ? root.s.accText : fact.ink }
        Mono { id: words; x: 34; base: 33; s: root.s; elide: Text.ElideNone; color: fact.ink; font { pixelSize: 15; bold: true } text: fact.value }
    }

    // While the screen is recorded. A click stops it.
    Fact { visible: Film.on || !!Audio.listener; value: Film.on ? Film.time : ""; onClicked: if (Film.on) Film.toggle(); Rectangle { x: 10; y: 19; width: 14; height: 14; radius: 7; color: "#ff3b30" } }
    Fact { visible: Pomodoro.begun; sign: "clock"; value: Pomodoro.time; ink: Pomodoro.running ? root.s.gold : root.s.muted; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() }
    // Only while the computer is kept awake. A click opens control with the switch: one wrong click must not end a night of downloads.
    Fact { visible: Switches.here.some(one => one.name === "awake" && one.on); sign: "awake"; ink: root.s.gold; onClicked: Busy.toggle("config") }
    Fact { visible: Updates.list.length > 0; sign: "box"; value: Updates.list.length; onClicked: Busy.toggle("config", "updates") }
    Fact {
        id: battery
        visible: Battery.here
        sign: "battery"; value: Battery.level
        ink: Battery.low ? root.s.alarm : root.s.fg
        onClicked: Busy.toggle("config")
        Rectangle { visible: !Battery.charging; x: 11; y: 24; width: 10 * Battery.level / 100; height: 3; color: battery.ink }
        Sign { visible: Battery.charging; x: 9; y: 18; width: 14; height: 14; name: "bolt"; ink: root.s.sea }
    }
    Cut { visible: icons.count > 0 }
    Repeater {
        id: icons
        model: SystemTray.items
        Item {
            id: icon
            required property var modelData
            width: 34; height: 52
            visible: modelData.status !== Status.Passive
            TraySign { anchors.centerIn: parent; app: Apps.ofTray(icon.modelData); ink: root.s.fg; lit: root.s.acc; on: icon.modelData.status === Status.NeedsAttention }
            MouseArea {
                anchors.fill: parent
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
    Cut {}
    Fact {
        id: vpn
        visible: Vpn.state !== ""
        sign: Vpn.state === "connected" ? "vpn" : Vpn.state === "error" ? "vpnbad" : "vpnoff"       // whole, hollow, or hollow with a mark
        ink: Vpn.state === "connected" ? root.s.sea : Vpn.state === "error" ? root.s.alarm : root.s.rest
        // A click never switches it off: it would show the real address. It asks.
        onClicked: if (Vpn.state === "disconnected") Vpn.connect(); else if (off.toggle(vpn) !== false) Switches.question("vpn")
    }
    Fact { id: sound; visible: !!Audio.speaker; sign: Audio.muted ? "mute" : Audio.volume > 50 ? "vol" : Audio.volume > 0 ? "vol1" : "vol0"; ink: Audio.muted ? root.s.alarm : root.s.fg; onClicked: event => event.button === Qt.RightButton ? mixer.toggle(sound) : Audio.mute(); onWheel: event => Audio.wheel(event) }
    Fact {
        id: net
        visible: Net.cards.length > 0
        onClicked: networks.toggle(net)
        NetMark { anchors.centerIn: parent; ink: net.containsMouse ? root.s.accText : Net.online ? root.s.fg : root.s.alarm }
    }
    Fact {
        id: bell
        sign: Notifs.quiet ? "dnd" : "bell"
        ink: Notifs.quiet ? root.s.muted : root.s.fg
        onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
        Lean {
            visible: Notifs.unread > 0
            x: 19; y: 8; width: Math.max(20, many.implicitWidth + 12); height: 15; by: 4
            fill: root.s.acc; edge: root.s.bar; line: 2
            Mono { id: many; anchors.centerIn: parent; s: root.s; elide: Text.ElideNone; color: root.s.onRed; font { pixelSize: 13; bold: true } text: Notifs.unread }
        }
    }
    Cut {}
    Item {
        width: date.implicitWidth + 12; height: 52
        Mono { id: date; x: 4; base: 33; s: root.s; elide: Text.ElideNone; color: root.s.sub; font.pixelSize: 15; text: Settings.date(clock.date, "ddd d MMM").toLowerCase() }
        MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
    }
    Fact { sign: "gear"; ink: Busy.sheet === "config" ? root.s.accText : root.s.fg; onClicked: Busy.toggle("config") }
    Item {
        width: time.implicitWidth + 6; height: 52
        Mono { id: time; x: 6; base: 34; s: root.s; elide: Text.ElideNone; font { pixelSize: 20; bold: true } text: Settings.time(clock.date) }
        MouseArea { anchors { fill: parent; rightMargin: -26 } enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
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
        s: root.s; bar: root.bar
        title: "network"
        link: Switches.radio ? Switches.here.find(one => one.name === "wifi")?.on ? "wi-fi on" : "wi-fi off" : ""
        onLinked: Switches.press("wifi")
        onVisibleChanged: if (visible) near.setSource("Networks.qml", { s: root.s, width: 560 }); else { near.source = ""; Switches.ask = "" }
        Item {
            width: parent.width; height: Math.max(near.height, Switches.ask ? 330 : 0)
            Loader { id: near }
            Ask { s: root.s; x: 14; y: 60; width: 530 }
        }
    }
    Popout {
        id: mixer
        s: root.s; bar: root.bar
        title: "sound"
        link: "control"
        onLinked: { visible = false; Busy.toggle("config") }
        Loader { width: parent.width; active: mixer.visible; sourceComponent: Mixer { s: root.s } }
    }
    Popout {
        id: off
        s: root.s; bar: root.bar
        title: "vpn"
        onVisibleChanged: if (!visible) Switches.ask = ""
        Connections { target: Switches; function onAskChanged() { if (!Switches.ask) off.visible = false } }
        Item {
            width: parent.width; height: 270
            Ask { s: root.s; x: 14; y: 26; width: 530 }
        }
    }
    Popout {
        id: trayMenu
        property var item: null
        s: root.s; bar: root.bar
        wide: 380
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
        s: root.s; bar: root.bar
        wide: 640
        title: "notifications"
        link: Notifs.all.length ? "clear all" : ""
        onLinked: Notifs.clear()
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); if (!visible) Notifs.readAll(); else Qt.callLater(Notifs.readAll) }
        onKey: event => Notifs.key(event)
        Connections { target: Notifs; function onChosenChanged() { const i = notes.model.values.indexOf(Notifs.chosen); if (i >= 0) notes.positionViewAtIndex(i, ListView.Contain) } }
        Column {
            width: parent.width
            spacing: 10
            Column {
                visible: !Notifs.all.length
                width: parent.width
                topPadding: 20; bottomPadding: 30
                Big { width: parent.width; horizontalAlignment: Text.AlignHCenter; s: root.s; text: "all quiet" }
                Mono { width: parent.width; topPadding: 6; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.muted; text: "what programs say is kept here until you clear it" }
            }
            ListView {
                id: notes
                width: parent.width
                height: Math.min(contentHeight, 1020)
                visible: Notifs.all.length > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                // The name of the day where a new one begins.
                delegate: Column {
                    id: entry
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes.includes(modelData)) ?? null
                    readonly property bool head: group?.notes[0] === modelData
                    width: notes.width
                    Head { visible: entry.head && entry.group.first; width: parent.width; seam: false; s: root.s; text: entry.group?.day.toLowerCase() ?? "" }
                    Notice { width: parent.width; s: root.s; note: entry.modelData; row: true }
                }
            }
            Row {
                spacing: 12
                Repeater {
                    model: Switches.here.filter(one => ["quiet", "night", "awake"].includes(one.name)).slice(0, 2)
                    Tile { required property var modelData; width: (list.wide - 52) / 2; height: 70; s: root.s; one: modelData }
                }
            }
        }
    }
}
