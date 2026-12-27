import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services

// A strip of label paper along the top edge. The workspace in use is a sticker with a corner that lifts, one with windows has a
// line under its number.
Item {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property string screen: bar?.screen?.name ?? ""
    readonly property bool narrow: width < 2300
    readonly property var front: Windows.frontOn(screen)

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.screen === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    // The mouse goes through beside the sticker, which hangs lower than the strip.
    Region { id: strip; width: root.bar?.width ?? 0; height: Math.ceil(46 * (root.bar?.unit ?? 1)) }
    onVisibleChanged: if (visible && bar) bar.mask = strip
    Component.onCompleted: if (visible && bar) bar.mask = strip
    Component.onDestruction: if (bar?.mask === strip) bar.mask = null
    RectangularShadow { width: root.width; height: 46; offset.y: 2; blur: 6; color: "#6614183a" }
    Rectangle { width: root.width; height: 46; color: root.c.paper }

    component Word: Txt { t: root.t; anchors.verticalCenter: parent?.verticalCenter; color: root.c.ink; font.pixelSize: 18 }
    component Mark: Sign { anchors.verticalCenter: parent?.verticalCenter; size: 23; color: root.c.ink }
    // A word that can be pressed, a little larger than it looks.
    component Press: MouseArea {
        anchors { fill: parent; margins: -8 }
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }
    // In the sign of a group: the whole group can be pressed, also when its number is not there.
    component Reach: Press { anchors.rightMargin: -8 - (parent.parent?.width ?? 0) + parent.width }
    component Group: Row { height: 46; spacing: 7 }

    // ---- the workspaces
    Row {
        id: west
        x: 20
        readonly property int current: Windows.teams[Windows.currentOn(root.screen)]?.id ?? 0
        readonly property int most: Math.max(root.narrow ? 5 : 9, current, ...Windows.teams.map(team => team.id))
        Repeater {
            model: ScriptModel { values: [...Array(west.most).keys()].map(i => i + 1).concat(Windows.teams.filter(team => team.id < 0).map(team => team.id)) }
            Item {
                id: place
                required property int modelData
                readonly property var team: Windows.teams.find(team => team.id === modelData) ?? null
                readonly property bool on: modelData === west.current
                readonly property bool open: (team?.windows.length ?? 0) > 0
                readonly property string word: modelData > 0 ? String(modelData) : (team?.name ?? "").toLowerCase()
                width: on ? Math.max(58, name.implicitWidth + 34) : Math.max(40, name.implicitWidth + 22); height: 60
                Rectangle { visible: place.on; anchors.fill: parent; color: Look.light ? root.c.orange : root.c.yellow; Lift { anchors { right: parent.right; bottom: parent.bottom } size: 22; ground: "transparent"; fold: "#d8ccb2" } }
                Rectangle { visible: !place.on && place.open; x: 10; y: 35; width: parent.width - 20; height: 4; color: root.c.dash }
                Rectangle { visible: !place.on && at.containsMouse; width: parent.width; height: 46; color: root.c.ink; opacity: 0.12 }
                Big { id: name; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: place.on ? 56 : 45; verticalAlignment: Text.AlignVCenter; text: place.word; color: place.on || place.open ? root.c.ink : root.c.soft; elide: Text.ElideNone; tight: 0; font { pixelSize: place.on ? place.modelData > 0 ? 25 : 19 : 17; weight: Font.ExtraBold } }
                MouseArea { id: at; anchors.fill: parent; hoverEnabled: true; onClicked: { if (place.modelData !== west.current) Windows.enter(place.team ?? { to: String(place.modelData) }) } }
            }
        }
    }

    // ---- the window in front, up to where the song begins
    Group {
        id: ahead
        x: Math.max(root.narrow ? 0 : 436, west.x + west.width + 28)
        spacing: 10
        readonly property real room: Math.max(0, (song.visible ? song.x : middle.x) - x - 32)
        clip: true
        Emblem { visible: !!root.front && ahead.room > 60; anchors.verticalCenter: parent.verticalCenter; width: 38; t: root.t; w: root.front }
        Word { id: called; readonly property string own: root.front ? Apps.title(root.front) : ""; visible: !!root.front && ahead.room > 90; width: Math.min(implicitWidth, ahead.room - 48 - (small.visible ? small.width + 10 : 0)); text: own || (root.front ? Apps.of(root.front).name.toLowerCase() : ""); font.weight: Font.ExtraBold }
        Word { id: small; visible: root.front ? !!called.own && ahead.room > 330 : ahead.room > implicitWidth; width: Math.min(implicitWidth, root.front ? 160 : 220); text: root.front ? Apps.of(root.front).name.toLowerCase() : "nothing open here"; color: root.c.soft }
    }

    MouseArea {      // a middle click closes it, a right click asks
        enabled: !!root.front
        x: ahead.x; width: ahead.width; height: 46
        acceptedButtons: Qt.MiddleButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.MiddleButton) return Windows.close(root.front);
            offers.w = root.front;
            offers.toggle(ahead);
        }
    }

    // ---- the song, in the middle while there is room. A click pauses.
    Group {
        id: song
        readonly property real most: Math.min(540, middle.x - 40 - (west.x + west.width + (root.front ? 260 : 60)))
        visible: Media.here && most > 160
        x: Math.max(west.x + west.width + (root.front ? 230 : 40), Math.min((root.width - width) / 2, middle.x - 40 - width))
        spacing: 10
        opacity: Media.playing ? 1 : 0.7
        Mark { name: "note" }
        Word { id: tune; width: Math.min(implicitWidth, song.most - 66 - (singer.visible ? 40 : 0)); text: Media.title.toLowerCase(); font.weight: Font.ExtraBold; Press { anchors.leftMargin: -36; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle() } }
        Word { id: singer; visible: !!Media.artist && song.most > 300 && tune.implicitWidth < song.most - 140; width: Math.min(implicitWidth, song.most - 76 - tune.width); text: Media.artist.toLowerCase(); color: root.c.soft; Press { onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle() } }
        Mark { name: Media.playing ? "pause" : "play"; size: 20; weight: 3; Press { onClicked: Media.toggle() } }
    }

    // ---- what the machine says, and at the end the sign for config, the date and the time
    Row {
        id: middle
        x: root.width - 22 - width
        height: 46
        spacing: 20
        // While the screen is recorded. A click stops it.
        Group {
            visible: Film.on || !!Audio.listener
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8; color: root.c.orange }
            Word { text: Film.on ? Film.time : Audio.listener; font.weight: Font.ExtraBold; Press { anchors.leftMargin: -32; onClicked: if (Film.on) Film.toggle() } }
        }
        // The timer while it runs or rests. A click pauses it.
        Group {
            visible: Pomodoro.begun
            opacity: Pomodoro.running ? 1 : 0.7
            Mark { name: Pomodoro.resting ? "cup" : "timer" }
            Word { width: Math.max(50, implicitWidth); text: Pomodoro.time; Press { anchors.leftMargin: -36; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() } }
        }
        Group { visible: Idle.awake; Mark { name: "cup"; Reach { onClicked: Idle.setAwake(false) } } }
        Group {
            visible: Battery.here
            Mark { name: "battery"
                Sign { visible: Battery.charging; anchors { centerIn: parent; horizontalCenterOffset: -2 } name: "bolt"; size: 23; weight: 2; color: root.c.ink }
                Rectangle { visible: !Battery.charging; x: 5; y: 10; width: Math.max(2, 11 * Battery.level / 100); height: 4; color: Battery.low ? root.c.orange : root.c.ink }
            }
            Word { text: Battery.level + " %"; Press { anchors.leftMargin: -36; onClicked: Busy.toggle("config") } }
        }
        // The place that names the network also has its speed, only while something comes in.
        Group {
            id: wires
            visible: Net.cards.length > 0
            NetMark { anchors.verticalCenter: parent.verticalCenter; size: 22; thick: 2; ink: root.c.ink; Reach { onClicked: networks.toggle(wires) } }
            Word { visible: root.width > 1900 && Net.online && Net.rate >= 0.1; text: Net.rate + " mb/s" }
        }
        Group {
            visible: Vpn.state !== ""
            id: vpn
            // A key, struck through while it is off, with dots while it changes, with a cross when it blocks. Never switches it off: one wrong click would show the real address.
            Mark {
                name: ({ connected: "key", connecting: "keyWait", disconnecting: "keyWait", error: "keyNo" })[Vpn.state] ?? "keyOff"
                Reach { onClicked: event => event.button === Qt.RightButton ? networks.toggle(vpn) : Vpn.state === "disconnected" ? Vpn.connect() : Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")') }
            }
        }
        // Only with a device: without one there is nothing to say.
        Group {
            id: blue
            readonly property var one: Switches.here.find(one => one.name === "bluetooth")
            visible: !!one?.on && one.linked.length > 0
            Mark { name: "bluetooth"; Reach { onClicked: devices.toggle(blue) } }
        }
        Group {
            id: loud
            visible: !!Audio.speaker
            Mark { name: Audio.muted ? "mute" : Audio.volume < 1 ? "sound0" : Audio.volume < 50 ? "sound1" : "sound"; Reach { onClicked: event => event.button === Qt.RightButton ? outputs.toggle(loud) : Audio.mute(); onWheel: event => Audio.wheel(event) } }
            Word { opacity: Audio.muted ? 0.7 : 1; width: Math.max(24, implicitWidth); text: Audio.volume }
        }
        Group {
            visible: tray.count > 0
            spacing: 10
            Repeater {
                id: tray
                model: SystemTray.items
                TraySign {
                    id: icon
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32; height: 32
                    ink: root.c.ink; lit: root.c.orange
                    app: Apps.ofTray(modelData)
                    visible: modelData.status !== Status.Passive
                    Rectangle { visible: icon.modelData.status === Status.NeedsAttention; x: 21; y: 0; width: 11; height: 11; radius: 6; color: root.c.orange }
                    MouseArea {
                        anchors { fill: parent; margins: -5 }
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
        // The bell: how many are new. Crossed out while it is told to be quiet.
        Group {
            id: bell
            Mark { name: Notifs.quiet ? "hush" : "bell" }
            Word { visible: Notifs.unread > 0; text: Math.min(99, Notifs.unread) }
            TapHandler { acceptedButtons: Qt.LeftButton | Qt.RightButton; margin: 9; onTapped: (point, button) => button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell) }
        }
        Group { Mark { name: "gear"; Reach { onClicked: Busy.toggle("config") } } }
        Word { text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); Press { onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") } }
        Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: Settings.time(clock.date); color: root.c.ink; font.pixelSize: 21; Press { onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ---- what the places open
    Popout {
        id: trayMenu
        property var item: null
        t: root.t
        bar: root.bar
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        title: item ? Notifs.clean(Apps.ofTray(item).name, 24).toLowerCase() : ""
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { t: root.t; c: trayMenu.c; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }
    component Leaf: Popout {
        id: leaf
        property string what
        t: root.t
        bar: root.bar
        wide: 520
        onVisibleChanged: if (!visible) Switches.ask = ""
        // The question comes below: the list grows downward, and no line may move under the mouse.
        Item {
            width: parent.width
            height: switches.height + inner.height + (ask.active && Switches.ask ? ask.height + 24 : 0)
            Column {
                id: switches
                width: parent.width
                Repeater {
                    model: leaf.visible && leaf.what === "network" ? Switches.here.filter(s => ["ethernet", "wifi", "vpn"].includes(s.name)) : []
                    Entry { required property var modelData; t: root.t; c: root.c; text: modelData.label; note: modelData.detail; on: modelData.on; onClicked: Switches.press(modelData.name) }
                }
            }
            Loader { id: inner; y: switches.height; width: parent.width; active: leaf.visible; sourceComponent: Rows { t: root.t; c: root.c; what: leaf.what } }
            Loader { id: ask; active: leaf.visible; y: switches.height + inner.height + 24; width: parent.width; sourceComponent: Ask { t: root.t; c: root.c; light: Look.light } }
        }
    }
    Leaf { id: networks; what: "network"; title: "network" }
    Leaf { id: outputs; what: "sound"; title: "sound" }
    Leaf { id: devices; what: "bluetooth"; title: "bluetooth" }

    // What can be done with a window.
    Popout {
        id: offers
        property var w: null
        t: root.t
        bar: root.bar
        onVisibleChanged: if (!visible) w = null
        title: w ? (Apps.title(w) || Apps.of(w).name).toLowerCase() : ""
        Column {
            width: parent.width
            Repeater {
                model: Windows.choices(offers.w)
                Entry { required property var modelData; t: root.t; c: offers.c; text: modelData.name.toLowerCase(); onClicked: { const run = modelData.run; offers.visible = false; run() } }
            }
        }
    }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 680
        title: "letters"
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        keys: event => Notifs.key(event)
        Item {
            width: parent.width
            height: Notifs.all.length ? notes.height + 72 : 210
            Row {
                y: parent.height - height
                spacing: 10
                Key { t: root.t; c: root.c; text: "quiet"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                Key { t: root.t; c: root.c; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
            }
            Slap { visible: !Notifs.all.length; t: root.t; light: Look.light; name: Notifs.quiet ? "quiet" : "mail"; x: 0; y: 6; width: 120 }
            Big { t: root.t; visible: !Notifs.all.length; x: 140; y: 26; width: parent.width - x; text: Notifs.quiet ? "all is quiet" : "nothing new"; color: root.c.accText; font.pixelSize: 26 }
            Txt { t: root.t; visible: !Notifs.all.length; x: 140; y: 70; width: parent.width - x; wrapMode: Text.Wrap; maximumLineCount: 2; text: Notifs.quiet ? "only what is urgent gets through" : "what comes is kept here"; color: root.c.muted; font.pixelSize: 20 }
            ListView {
                id: notes
                visible: Notifs.all.length > 0
                width: parent.width
                height: visible ? Math.min(contentHeight, 1080) : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                readonly property var all: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : []
                model: ScriptModel { values: notes.all }
                Connections { target: Notifs; function onChosenChanged() { if (Notifs.chosen) notes.positionViewAtIndex(notes.all.indexOf(Notifs.chosen), ListView.Contain) } }
                // The first of a day and a program has a heading, the others lie close under it.
                delegate: Column {
                    id: kept
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null
                    width: notes.width
                    bottomPadding: 4
                    Item {
                        visible: !!kept.group && (kept.group.first || kept.group.notes.length > 1)
                        width: parent.width; height: 44
                        Big { t: root.t; x: 6; y: 10; visible: kept.group?.first ?? false; text: (kept.group?.day ?? "").toLowerCase(); color: root.c.accText; font.pixelSize: 21 }
                        Txt { t: root.t; visible: (kept.group?.notes.length ?? 0) > 1; anchors { right: parent.right; rightMargin: 8 } y: 14; text: (kept.group?.app ?? "").toLowerCase() + ", " + (kept.group?.notes.length ?? 0) + " letters"; color: root.c.muted; font.pixelSize: 18 }
                    }
                    Note { t: root.t; note: kept.modelData; plain: true; chosen: Notifs.chosen === kept.modelData; width: notes.width }
                }
            }
        }
    }
}
