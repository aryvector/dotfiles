import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services

// One row on the lower edge, where a tape keeps its noise. An empty screen has no bar: the picture says the same things.
// It comes when the pointer goes down there, and while the screen is recorded. The upper 8 of its 64 lie over the gap below the windows.
Item {
    id: root
    required property var t
    property var bar: null                  // its window
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property string screenName: bar?.screen?.name ?? ""
    readonly property bool away: Windows.bare.includes(screenName) && !Film.on && !hover.hovered && !trayMenu.visible && !list.visible && !offer.visible && !networks.visible && !devices.visible && !profiles.visible && !Busy.looking
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.frontOn(screenName)
    readonly property bool small: width < 2400       // a screen that is not wide: the window keeps its title
    height: 64

    HoverHandler { id: hover }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // For a window: what a right click on its name offers.
    function ask(item, w) {
        const same = offer.w === w && offer.visible;
        offer.visible = false;
        if (same || !w) return;
        offer.w = w;
        offer.toggle(item);
    }
    function enter(id) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`) }

    // Quickshell asks for the state of a window only when it opens.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "changefloatingmode" || event.name === "pin") Hyprland.refreshToplevels();
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.screenName === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    component Word: Dot { t: root.t; height: 56; color: root.c.onTape }
    component Burnt: Dot { t: root.t; height: 56; color: root.c.ink; cast: root.light ? 0 : 3 }
    component Meter: Item {
        id: meter
        width: words.width; height: 56
        property alias mark: sign.sourceComponent       // a sign in place of the label
        property string label
        property string value
        property bool strong: true
        property bool warns: false
        signal clicked(var event)
        signal wheel(var event)
        Row {
            id: words
            Loader { id: sign; anchors.verticalCenter: parent.verticalCenter }
            Word { text: meter.label + " "; color: root.c.grey }
            Word { text: meter.value; color: meter.warns ? root.c.alarm : meter.strong ? root.c.onTape : root.c.grey }
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => meter.clicked(event); onWheel: event => { event.accepted = false; meter.wheel(event) } }
    }

    Item {
        visible: !root.away
        y: 8
        width: parent.width; height: 56
        Rectangle { y: -6; width: parent.width; height: 6; color: root.light ? root.c.tape : "#010101" }
        Rip { t: root.t; dark: root.light; y: -6; width: parent.width; from: 200; row: 4 }
        Slab { t: root.t; c: root.c; anchors.fill: parent }

        Row {
            id: left
            Rectangle {
                width: name.width + 42; height: 56
                color: root.c.void
                Row {
                    id: name
                    x: 20
                    Burnt { text: Quickshell.env("USER") + "/index"; font.pixelSize: 32 }
                    Burnt { text: "_"; color: root.c.acid; font.pixelSize: 32 }
                }
                TapHandler { onTapped: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
            }
            Item { width: 14; height: 1 }
            Repeater {
                // One to nine always, and any other that exists. Yours slid out of the row.
                model: [...Array.from({ length: 9 }, (_, i) => i + 1), ...Windows.teams.map(s => s.id).filter(id => id > 9 || id < 0)]
                Item {
                    id: space
                    required property int modelData
                    readonly property var team: Windows.teams.find(s => s.id === modelData) ?? null
                    readonly property int many: team?.windows.length ?? 0
                    readonly property bool on: !!team && team === Windows.teams[Windows.currentOn(root.screenName)]
                    readonly property color ink: on ? root.light ? "#ffffff" : root.c.void : many ? root.c.onTape : root.c.faint
                    width: Math.max(46, digit.implicitWidth + 16); height: 56
                    Rectangle { visible: space.on; x: 6; y: -2; width: parent.width; height: 56; color: root.c.hot }
                    Rectangle { visible: space.on; y: -8; width: parent.width; height: 56; color: root.c.plate }
                    Dot { id: digit; t: root.t; y: space.on ? -8 : 0; width: parent.width; height: 44; horizontalAlignment: Text.AlignHCenter; text: space.modelData > 0 ? space.modelData : space.team?.name ?? ""; color: space.ink; font.pixelSize: 32 }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: space.on ? 36 : 44
                        spacing: 3
                        Repeater { model: Math.min(5, space.many); Rectangle { width: 6; height: 6; color: space.ink } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (space.modelData > 0) root.enter(space.modelData); else Windows.enter(space.team)
                    }
                }
            }
            Item { width: 26; height: 1 }
            Row {
                id: titled
                visible: !!root.front
                spacing: 12
                TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: Windows.close(root.front) }
                TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.ask(titled, root.front) }
                Emblem { t: root.t; w: root.front; anchors.verticalCenter: parent.verticalCenter; on: root.light }
                Word { text: root.front ? Apps.of(root.front).name : "" }
                Word { text: Apps.title(root.front); color: root.c.grey; width: Math.max(0, Math.min(implicitWidth, right.x - 30 - parent.x - x)) }
            }
        }

        Row {
            id: right
            anchors { right: time.left; rightMargin: 24 }
            spacing: 24
            // A round dot in the cells of the tape. First in the row, so that nothing beside it moves when it comes.
            Meter {
                visible: Film.on
                mark: Item { width: 20; height: 20; Rectangle { x: 4; width: 12; height: 20; color: root.c.hot } Rectangle { y: 4; width: 20; height: 12; color: root.c.hot } }
                value: Film.time
                onClicked: Film.toggle()
            }
            // Paused it stays there for a while, dimmed. It is short: the title of the window needs the room.
            Row {
                visible: Media.here
                opacity: Media.playing ? 1 : 0.6
                spacing: 12
                Word { text: Media.playing ? "▸" : "▯"; font.pixelSize: Media.playing ? 15 : 24 }
                Word { text: Media.title; width: Math.min(implicitWidth, root.small ? 170 : 220) }
                Vu { visible: Media.playing && !root.small; anchors.verticalCenter: parent.verticalCenter; c: root.c }
                TapHandler { onTapped: Media.toggle() }
            }
            // Lit while the computer is kept awake. A click opens the panel with the switch: one wrong click must not end a night of downloads.
            Rectangle {
                visible: Switches.here.some(s => s.name === "awake" && s.on)
                anchors.verticalCenter: parent.verticalCenter
                width: kept.implicitWidth + 20; height: 32
                color: root.c.plate
                Dot { id: kept; t: root.t; x: 10; height: 32; text: "awake"; color: root.c.onPlate }
                MouseArea { anchors { fill: parent; topMargin: -8; bottomMargin: -8 } onClicked: Busy.toggle("config") }
            }
            Meter {
                visible: Pomodoro.begun
                label: Pomodoro.name; value: Pomodoro.time; strong: Pomodoro.running
                onClicked: event => event.button === Qt.RightButton ? Pomodoro.reset() : Pomodoro.toggle()
            }
            Meter {
                visible: Battery.here
                label: "bat"; value: Battery.level + "%" + (Battery.charging ? " +" : ""); warns: Battery.low
                onClicked: Busy.toggle("config")
            }
            Meter {
                visible: !!Audio.speaker
                label: "vol"; value: Audio.muted ? "off" : String(Audio.volume); strong: !Audio.muted
                onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
                onWheel: event => Audio.wheel(event)
            }
            Meter {
                visible: Net.cards.length > 0
                // A fixed width, so the bar does not twitch with every digit.
                mark: NetMark { size: 18; thick: 2; square: true; ink: root.c.onTape }
                value: Net.online ? "↓" + Net.rate.padStart(5) + (root.small ? "" : " mb/s") : "off"; strong: Net.online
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
                visible: !!one && !root.small
                label: "bt"; value: one?.on ? "on" : "off"; strong: one?.linked.length > 0
                onClicked: devices.toggle(this)
            }
            Meter {
                visible: Switches.profile !== "" && !root.small
                label: "pwr"; value: ({ saver: "low", balanced: "mid", fast: "max" })[Switches.profile] ?? ""
                onClicked: profiles.toggle(this)
            }
            Row {
                id: tray
                visible: icons.count > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Repeater {
                    id: icons
                    model: SystemTray.items
                    Emblem {
                        id: icon
                        required property var modelData
                        readonly property bool calls: modelData.status === Status.NeedsAttention
                        t: root.t
                        app: Apps.ofTray(modelData)
                        visible: modelData.status !== Status.Passive
                        on: root.light
                        Rectangle { visible: icon.calls; z: -1; anchors { fill: parent; margins: -4 } color: root.c.void }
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
            // A plate of light with something new in it, an outline without.
            Rectangle {
                id: bell
                readonly property bool lit: Notifs.unread > 0 && !Notifs.quiet
                anchors.verticalCenter: parent.verticalCenter
                width: count.implicitWidth + 20; height: 32
                color: lit ? root.c.plate : "transparent"
                border { width: lit ? 0 : 2; color: root.c.rim }
                Dot { id: count; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: 32; text: `${Notifs.unread} ${Notifs.quiet ? "quiet" : "new"}`; color: bell.lit ? root.c.onPlate : root.c.grey }
                MouseArea {
                    anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
                }
            }
        }
        Rectangle {
            id: time
            anchors.right: parent.right
            width: digits.x + digits.implicitWidth + 22; height: 56
            color: root.c.void
            Burnt { id: day; x: 20; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.dim }
            Burnt { id: digits; x: sign.x + sign.width + 12; text: Settings.time(clock.date); font.pixelSize: 40 }
            MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
            // The way to config stands right before the time, whatever comes and goes on the left.
            Emblem {
                id: sign
                readonly property bool lit: Busy.sheet === "config"
                x: day.x + day.implicitWidth + 20
                anchors.verticalCenter: parent.verticalCenter
                t: root.t
                app: ({ emblem: "settings", name: "config" })
                on: lit !== root.light
                Rectangle { visible: sign.lit; z: -1; anchors { fill: parent; margins: -4 } color: root.c.ink }
                MouseArea { anchors { fill: parent; margins: -10 } onClicked: Busy.toggle("config") }
            }
        }
    }

    // Lists that are only there while they are open: they search for networks and devices.
    component Lists: Popout {
        id: lists
        property string what
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        wide: 500
        onVisibleChanged: if (visible && what) one.setSource(what + ".qml", { t: Object.assign({}, root.t, { dark: Object.assign({}, root.c, { fg: root.c.onTape, muted: root.c.grey, card: root.c.tape, cast: 0 }) }), width: 456 }); else { one.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(one.height + 26, Switches.ask ? what ? 460 : 200 : 0)
            Loader { id: one; x: 20; y: 12 }
            Ask { t: Object.assign({}, root.t, { dark: root.c }); small: true; y: lists.what ? 218 : 0; width: parent.width; height: parent.height - y }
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
            onMenuChanged: if (menu) setSource("../menu/TrayMenu.qml", { t: { dark: Object.assign({}, root.c, { fg: root.c.onTape, muted: root.c.grey, acc: root.c.plate, bg: root.c.onPlate, line: root.c.rim }), fonts: root.t.fonts }, menu }); else source = ""
            onLoaded: item.done.connect(() => trayMenu.visible = false)
        }
    }
    Popout {
        id: offer
        property var w: null
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        wide: 380
        name: w ? Apps.of(w).name : ""
        Column {
            x: 13; topPadding: 12
            width: parent.width - 26
            spacing: 6
            Repeater {
                model: Windows.choices(offer.w)
                Pick { required property var modelData; t: Object.assign({}, root.t, { dark: Object.assign({}, root.c, { fg: root.c.onTape, muted: root.c.grey }) }); text: modelData.name; onClicked: { const run = modelData.run; offer.visible = false; run() } }
            }
        }
    }
    Popout {
        id: list
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        wide: 640
        name: "notifications"
        onPressed: event => Notifs.key(event)
        note: Notifs.all.length || ""
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            topPadding: 14
            bottomPadding: 6
            Row {
                x: 18
                spacing: 14
                Key { t: root.t; ink: root.c.onTape; back: root.c.tape; size: 22; button: true; on: Notifs.quiet; text: Notifs.quiet ? "quiet: on" : "quiet: off"; onClicked: Notifs.toggleQuiet() }
                Key { t: root.t; ink: root.c.onTape; back: root.c.tape; size: 22; button: true; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
            }
            Dot { t: root.t; visible: !Notifs.all.length; x: 18; height: 64; text: "no notifications"; color: root.c.grey }
            ListView {
                id: notes
                x: 20; width: 600
                height: Math.min(contentHeight, 1080)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // The notes themselves, group after group, so that one stays the same thing when another comes.
                model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                delegate: Column {
                    id: entry
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null      // it begins one
                    Dot { visible: !!entry.group?.first; t: root.t; topPadding: 10; height: 44; text: entry.group ? entry.group.day.toLowerCase() : ""; color: root.c.grey }
                    Notice { t: root.t; c: root.c; light: root.light; note: entry.modelData; dated: true; leads: !!entry.group; many: entry.group?.notes.length ?? 0 }
                }
                Connections { target: Notifs; function onChosenChanged() { const at = notes.model.values.indexOf(Notifs.chosen); if (at >= 0) notes.positionViewAtIndex(at, ListView.Contain) } }
            }
        }
    }
}
