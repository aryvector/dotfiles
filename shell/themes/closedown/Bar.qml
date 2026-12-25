import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services

// The lower edge. On an empty screen it is the card's own: the 24 hours of today. With windows it is a line of text and
// what can be pressed, and it is also that while the pointer is on it or the screen is recorded.
Item {
    id: root
    required property var t
    property var bar: null                  // its window
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property string screenName: bar?.screen?.name ?? ""
    readonly property bool card: Windows.bare.includes(screenName) && !Film.on && !hover.hovered && !trayMenu.visible && !list.visible && !networks.visible && !devices.visible && !profiles.visible && !Busy.looking && Look.shows("hours")
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.front
    readonly property var here: Windows.teams[Windows.current]?.windows ?? []
    height: 44

    HoverHandler { id: hover }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function enter(id) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`) }

    // Quickshell asks for the state of a window only when it opens.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "changefloatingmode" || event.name === "pin") Hyprland.refreshToplevels();
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.screenName === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    Hours { visible: root.card; t: root.t; c: root.c; width: parent.width }

    component Word: Mono { t: root.t; height: 39; color: root.c.muted }
    component Meter: Item {
        id: meter
        width: words.width; height: 39
        property alias mark: sign.sourceComponent       // a sign in place of the label
        property string label
        property string value
        property string unit
        property bool strong: true
        signal clicked(var event)
        signal wheel(int by)
        Row {
            id: words
            Loader { id: sign; anchors.verticalCenter: parent.verticalCenter }
            Word { text: meter.label + " " }
            Word { text: meter.value; color: meter.strong ? root.c.fg : root.c.muted; font.bold: meter.strong }
            Word { text: meter.unit }
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => meter.clicked(event); onWheel: event => meter.wheel(event.angleDelta.y > 0 ? 1 : -1) }
    }

    Rectangle {
        visible: !root.card
        y: 4
        width: parent.width; height: 40
        color: root.c.bg
        Rectangle { width: parent.width; height: 1; color: root.c.line }

        Row {
            id: left
            x: 14; y: 1
            spacing: 22
            Row {
                Word { text: Quickshell.env("USER") + "/index"; color: root.c.fg; font.bold: true }
                Word { text: "_"; color: root.c.accText; font.bold: true }
                TapHandler { onTapped: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Repeater {
                    // One to nine always, and any other that exists.
                    model: [...Array.from({ length: 9 }, (_, i) => i + 1), ...Windows.teams.map(s => s.id).filter(id => id > 9 || id < 0)]
                    Rectangle {
                        id: space
                        required property int modelData
                        readonly property var team: Windows.teams.find(s => s.id === modelData) ?? null
                        readonly property bool on: modelData === Windows.idOf(Hyprland.focusedWorkspace)
                        width: Math.max(30, digit.implicitWidth + 14); height: 24
                        color: on ? root.c.acc : team?.windows.length ? root.c.edge : root.c.ghost
                        Mono { id: digit; t: root.t; anchors.centerIn: parent; text: space.modelData > 0 ? space.modelData : space.team?.name ?? ""; color: space.on ? "#0a0a08" : space.team?.windows.length ? root.c.fg : root.c.muted; font { pixelSize: 15; bold: true } }
                        MouseArea {
                            anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                            onClicked: if (space.modelData > 0) root.enter(space.modelData); else Windows.enter(space.team)
                            onWheel: event => root.enter(event.angleDelta.y < 0 ? "'+1'" : "'-1'")
                        }
                    }
                }
            }
            Row {
                visible: !!root.front || Command.open
                spacing: 8
                Emblem { visible: !Command.open; t: root.t; w: root.front; width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter }
                Word { text: Command.open ? "command" : root.front ? Apps.of(root.front).name : ""; color: root.c.fg; font.bold: true }
                Word { text: Command.open || !Apps.title(root.front) ? "" : "· " + Apps.title(root.front); width: Math.max(0, Math.min(implicitWidth, right.x - left.x - 40 - (counts.visible ? counts.width + 22 : 0) - parent.parent.x - parent.x - x)) }
            }
            Word {
                id: counts
                readonly property int floats: root.here.filter(w => w.lastIpcObject.floating && !w.lastIpcObject.pinned).length
                readonly property int pins: root.here.filter(w => w.lastIpcObject.pinned).length
                visible: root.here.length > 1
                text: [root.here.length + " windows here", floats ? floats + " floating" : "", pins ? pins + " pinned" : ""].filter(x => x).join(" · ")
            }
        }

        Row {
            id: right
            anchors { right: parent.right; rightMargin: 14 }
            y: 1
            spacing: 22
            // The lamp of a camera that runs. First in the row, so that nothing beside it moves when it comes.
            Meter { visible: Film.on; mark: Rectangle { width: 16; height: 16; radius: 8; color: root.light ? "#c9251c" : "#ff5a4f" } value: Film.time; onClicked: Film.toggle() }
            Row {
                visible: Media.playing
                spacing: 8
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Rectangle { width: 5; height: 15; color: root.c.muted }
                    Rectangle { width: 5; height: 15; color: root.c.muted }
                }
                Word { text: Media.title; width: Math.min(implicitWidth, 260); color: root.c.fg; font.bold: true }
                Word { text: Media.player?.trackArtist ? "· " + Media.player.trackArtist : ""; width: Math.min(implicitWidth, 180) }
                TapHandler { onTapped: Media.player?.togglePlaying() }
            }
            // Lit while the computer is kept awake. A click opens the panel with the switch: one wrong click must not end a night of downloads.
            Rectangle {
                visible: Switches.here.some(s => s.name === "awake" && s.on)
                anchors.verticalCenter: parent.verticalCenter
                width: kept.implicitWidth + 16; height: 24
                color: root.c.acc
                Mono { id: kept; t: root.t; anchors.centerIn: parent; text: "awake"; color: "#0a0a08"; font.bold: true }
                MouseArea { anchors { fill: parent; topMargin: -8; bottomMargin: -8 } onClicked: Busy.toggle("config") }
            }
            Meter {
                visible: Pomodoro.running
                label: Pomodoro.resting ? "break" : "focus"; value: Math.ceil(Pomodoro.left / 60) + "m"
                onClicked: Busy.toggle("config")
            }
            Meter {
                visible: !!Audio.speaker
                label: "vol"; value: Audio.muted ? "off" : String(Audio.volume); strong: !Audio.muted
                onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
                onWheel: by => Audio.step(2 * by)
            }
            Meter {
                visible: Net.cards.length > 0
                mark: NetMark { size: 18; ink: root.c.fg }
                // A fixed width, so the bar does not twitch with every digit.
                value: Net.online ? "↓" + Net.rate.padStart(5) : "off"; unit: Net.online ? " mb/s" : ""; strong: Net.online
                onClicked: networks.toggle(this)
            }
            Meter {
                visible: Vpn.state !== ""
                label: "vpn"
                value: ({ connected: Vpn.place || "on", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "off"
                strong: Vpn.state === "connected"
                // A click never switches it off: it would show the real address. It asks.
                onClicked: if (Vpn.state === "disconnected") Vpn.connect(); else if (off.toggle(this) !== false) Switches.question("vpn")
            }
            Meter {
                readonly property var one: Switches.here.find(s => s.name === "bluetooth")
                visible: !!one
                label: "bt"; value: one?.on ? "on" : "off"; strong: one?.linked.length > 0
                onClicked: devices.toggle(this)
            }
            Meter {
                visible: Switches.profile !== ""
                label: "pwr"; value: ({ saver: "low", balanced: "mid", fast: "max" })[Switches.profile] ?? ""
                onClicked: profiles.toggle(this)
            }
            Row {
                id: tray
                visible: icons.count > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Repeater {
                    id: icons
                    model: SystemTray.items
                    Emblem {
                        id: icon
                        required property var modelData
                        t: root.t
                        width: 26; height: 26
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
                            onWheel: event => icon.modelData.scroll(event.angleDelta.y, false)
                        }
                    }
                }
            }
            // Chartreuse with something new in it, an outline without.
            Rectangle {
                id: bell
                readonly property bool lit: Notifs.unread > 0 && !Notifs.quiet
                anchors.verticalCenter: parent.verticalCenter
                width: count.implicitWidth + 16; height: 24
                color: lit ? root.c.acc : "transparent"
                border { width: lit ? 0 : 2; color: root.c.edge }
                Mono { id: count; t: root.t; anchors.centerIn: parent; text: `${Notifs.unread} ${Notifs.quiet ? "quiet" : "new"}`; color: bell.lit ? "#0a0a08" : root.c.muted; font.bold: true }
                MouseArea {
                    anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
                }
            }
            Emblem {
                anchors.verticalCenter: parent.verticalCenter
                t: root.t
                width: 26; height: 26
                app: ({ emblem: "settings", name: "config" })
                on: Busy.sheet === "config"
                MouseArea { anchors { fill: parent; margins: -8 } onClicked: Busy.toggle("config") }
            }
            Word {
                MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
                text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toLowerCase() + " · " + Qt.formatTime(clock.date, "hh:mm")
                color: root.c.fg; font.bold: true
            }
        }
    }

    // Lists that are only there while they are open: they search for networks and devices.
    component Lists: Popout {
        id: lists
        property string what
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        wide: 480
        onVisibleChanged: if (visible && what) one.setSource(what + ".qml", { t: Object.assign({}, root.t, { dark: root.c }), width: 442 }); else { one.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(one.height + 22, Switches.ask ? what ? 460 : 230 : 0)
            Loader { id: one; x: 16; y: 8 }
            Ask { t: root.t; small: true; x: 16; y: lists.what ? 214 : 12; width: 442; height: parent.height - y - 14 }
        }
    }
    Lists { id: networks; what: "Networks"; name: "network" }
    Lists { id: off; name: "vpn" }
    Lists { id: devices; what: "Devices"; name: "bluetooth" }
    Lists { id: profiles; what: "Profiles"; name: "power profile" }
    Popout {
        id: trayMenu
        property var item: null
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        name: item ? Apps.ofTray(item).name : ""
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        Loader {
            id: entries
            width: parent.width
            property var menu: trayMenu.item?.menu ?? null
            // The rows of the main menu's own tray menu, in the colours of this theme.
            onMenuChanged: if (menu) setSource("../menu/TrayMenu.qml", { t: { dark: root.c, fonts: root.t.fonts }, menu }); else source = ""
            onLoaded: item.done.connect(() => trayMenu.visible = false)
        }
    }
    Popout {
        id: list
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        wide: 560
        mark: Notifs.all.length || "0"
        name: "notifications"
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            topPadding: 12
            Row {
                x: 14
                spacing: 12
                Key { t: root.t; ink: root.c.fg; size: 16; button: true; on: Notifs.quiet; text: Notifs.quiet ? "quiet: on" : "quiet: off"; onClicked: Notifs.toggleQuiet() }
                Key { t: root.t; ink: root.c.fg; size: 16; button: true; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
            }
            Mono { t: root.t; visible: !Notifs.all.length; x: 14; height: 60; text: "no notifications"; color: root.c.muted }
            ListView {
                x: 17; width: 520
                height: Math.min(contentHeight, 1100)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? Notifs.all : [] }
                delegate: Notice {
                    required property var modelData
                    t: root.t; c: root.c; light: root.light
                    note: modelData
                    dated: true
                }
            }
        }
    }
}
