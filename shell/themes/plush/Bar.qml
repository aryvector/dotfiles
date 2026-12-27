import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services

// The sea along the top edge, in foam. A fin is a workspace with windows, the whale is where we are, a dot is an empty one.
Item {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property string screen: bar?.screen?.name ?? ""
    readonly property bool bare: Windows.bare.includes(screen)
    readonly property bool narrow: width < 2300

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.screen === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    // The foam. The mouse goes through below its middle line to what lies there.
    Region { id: sea; width: root.bar?.width ?? 0; height: Math.ceil(78 * (root.bar?.unit ?? 1)) }
    onVisibleChanged: if (visible && bar) bar.mask = sea
    Component.onCompleted: if (visible && bar) bar.mask = sea
    Component.onDestruction: if (bar?.mask === sea) bar.mask = null
    Foam { y: -4; width: root.width; c: root.c }

    component Word: Txt { t: root.t; anchors.verticalCenter: parent?.verticalCenter; color: root.c.fg; font { pixelSize: 24; weight: Font.DemiBold } }
    component Mark: Sign { anchors.verticalCenter: parent?.verticalCenter; size: 30; color: root.c.fg }
    // A word that can be pressed, a little larger than it looks.
    component Press: MouseArea {
        anchors { fill: parent; margins: -10 }
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }
    // In the sign of a group: the whole group can be pressed, also when its number is not there.
    component Reach: Press { anchors.rightMargin: -10 - (parent.parent?.width ?? 0) + parent.width }
    component Group: Row { height: 72; spacing: 11 }

    // ---- the workspaces
    Row {
        id: west
        x: 34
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
                readonly property string word: modelData > 0 ? String(modelData) : team?.name ?? ""
                width: Math.max(76, name.implicitWidth + 30); height: 84
                Sewn { visible: !place.on && (place.open || place.modelData < 0); t: root.t; light: Look.light; name: "fin"; x: 2; y: 12; width: 63; height: 56; scale: at.containsMouse ? 1.1 : 1 }
                Rectangle { visible: !place.on && !place.open && place.modelData > 0; x: 25; y: 32; width: 12; height: 12; radius: 6; color: root.c.fg; scale: at.containsMouse ? 1.4 : 1 }
                Sewn { visible: place.on; t: root.t; light: Look.light; name: "whale"; x: -8; y: 2; width: 74; height: 71 }
                Halo { id: name; c: root.c; t: root.t; x: place.on ? 44 : 38; y: 28; text: place.word }
                MouseArea { id: at; anchors.fill: parent; hoverEnabled: true; onClicked: { if (place.modelData !== west.current) Windows.enter(place.team ?? { to: String(place.modelData) }) } }
            }
        }
    }

    // The song takes what is left. A click pauses.
    Group {
        id: song
        readonly property real room: middle.x - x - 32
        visible: Media.here && room > 130
        x: Math.max(west.x + west.width + 24, middle.x - 32 - 370)
        opacity: Media.playing ? 1 : 0.62
        Mark { name: Media.playing ? "note" : "pause" }
        Word { width: Math.min(implicitWidth, song.room - 41); text: Media.title.toLowerCase(); font.weight: Font.DemiBold; Press { anchors.leftMargin: -50; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle() } }
        Word { visible: song.room > 330 && width > 40; width: Math.min(implicitWidth, song.room - 52 - Math.min(song.room - 41, song.children[1].implicitWidth)); text: Media.artist.toLowerCase(); font.weight: Font.Medium; Press { onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle() } }
    }

    // The date, the time, and the sign for config right beside them.
    Group {
        id: middle
        x: Math.max(west.x + west.width + 30, Math.min(root.width / 2 - 88, east.x - width - 40))
        spacing: 18
        Word { text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); Press { onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") } }
        Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: Settings.time(clock.date); color: root.c.fg; font.pixelSize: 40; Press { onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") } }
        Mark { name: "gear"; size: 34; Press { onClicked: Busy.toggle("config") } }
    }

    Row {
        id: east
        x: root.width - 40 - width
        height: 72
        spacing: 30
        // While the screen is recorded. A click stops it.
        Group {
            visible: Film.on || !!Audio.listener
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: "#ff3b4e"; border { width: 3; color: root.c.line } }
            Word { text: Film.on ? Film.time : Audio.listener; Press { anchors.leftMargin: -40; onClicked: if (Film.on) Film.toggle() } }
        }
        // The timer while it runs or rests. A click pauses it.
        Group {
            visible: Pomodoro.begun
            opacity: Pomodoro.running ? 1 : 0.62
            Mark { name: Pomodoro.resting ? "cup" : "timer" }
            Word { width: Math.max(66, implicitWidth); text: Pomodoro.time; Press { anchors.leftMargin: -44; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() } }
        }
        Group {
            id: wires
            visible: Net.cards.length > 0
            // How fast, only while something comes in. Left of the sign, which stays where it is.
            Mark { visible: speed.visible; name: "fall"; size: 20 }
            Word { id: speed; visible: root.width > 1900 && Net.online && Net.rate >= 0.1; text: Net.rate }
            NetMark { anchors.verticalCenter: parent.verticalCenter; size: 27; thick: 2; ink: root.c.fg; Press { anchors.leftMargin: -10 - parent.x; onClicked: networks.toggle(wires) } }
        }
        Group {
            visible: Vpn.state !== ""
            id: vpn
            // Closed, open, with dots while it changes, with a cross when it blocks. Never switches it off: one wrong click would show the real address.
            Mark {
                name: ({ connected: "lock", connecting: "lockWait", disconnecting: "lockWait", error: "lockNo" })[Vpn.state] ?? "lockOpen"
                color: Vpn.state === "error" ? root.c.accText : root.c.fg
                Reach { onClicked: event => event.button === Qt.RightButton ? networks.toggle(vpn) : Vpn.state === "disconnected" ? Vpn.connect() : Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")') }
            }
        }
        Group {
            id: loud
            visible: !!Audio.speaker
            Mark { name: Audio.muted ? "mute" : Audio.volume < 1 ? "sound0" : Audio.volume < 50 ? "sound1" : "sound"; Reach { onClicked: event => event.button === Qt.RightButton ? outputs.toggle(loud) : Audio.mute(); onWheel: event => Audio.wheel(event) } }
            Word { opacity: Audio.muted ? 0.62 : 1; width: Math.max(32, implicitWidth); text: Audio.volume }
        }
        Group {
            visible: Battery.here
            Mark { name: "battery"; color: Battery.low ? root.c.accText : root.c.fg
                Sign { visible: Battery.charging; anchors { centerIn: parent; horizontalCenterOffset: -2 } name: "bolt"; size: 30; weight: 2; color: parent.color }
                Rectangle { visible: !Battery.charging; x: 6; y: 13; width: Math.max(2, 14 * Battery.level / 100); height: 4; radius: 1; color: parent.color }
            }
            Word { text: Battery.level + " %"; color: Battery.low ? root.c.accText : root.c.fg; Press { anchors.leftMargin: -46; onClicked: Busy.toggle("config") } }
        }
        Group { visible: Idle.awake; Mark { name: "eye"; Reach { onClicked: Idle.setAwake(false) } } }
        Group {
            visible: tray.count > 0
            spacing: 12
            Repeater {
                id: tray
                model: SystemTray.items
                TraySign {
                    id: icon
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40; height: 40
                    ink: root.c.fg; lit: root.c.acc
                    app: Apps.ofTray(modelData)
                    visible: modelData.status !== Status.Passive
                    Rectangle { visible: icon.modelData.status === Status.NeedsAttention; x: 25; y: -4; width: 16; height: 16; radius: 8; color: root.c.acc; border { width: 3; color: root.c.line } }
                    MouseArea {
                        anchors { fill: parent; margins: -6 }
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
            TapHandler { acceptedButtons: Qt.LeftButton | Qt.RightButton; margin: 12; onTapped: (point, button) => button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell) }
        }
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
        wide: 560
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
                    Entry { required property var modelData; x: 14; width: parent.width - 28; t: root.t; c: root.c; text: modelData.label; note: modelData.detail; on: modelData.on; onClicked: Switches.press(modelData.name) }
                }
            }
            Loader { id: inner; y: switches.height; width: parent.width; active: leaf.visible; sourceComponent: Rows { t: root.t; c: root.c; what: leaf.what } }
            Loader { id: ask; active: leaf.visible; y: switches.height + inner.height + 24; width: parent.width; sourceComponent: Ask { t: root.t; c: root.c; light: Look.light } }
        }
    }
    Leaf { id: networks; what: "network" }
    Leaf { id: outputs; what: "sound" }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 720
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        keys: event => Notifs.key(event)
        Item {
            width: parent.width
            height: 66 + (Notifs.all.length ? notes.height : 190)
            Big { t: root.t; x: 6; y: 4; text: Notifs.all.length ? Notifs.all.length + (Notifs.all.length > 1 ? " letters" : " letter") : "letters"; color: root.c.fg; font.pixelSize: 36 }
            Row {
                anchors.right: parent.right
                spacing: 12
                Pill { t: root.t; c: root.c; text: "quiet"; sign: Notifs.quiet ? "hush" : "bell"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                Pill { t: root.t; c: root.c; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
            }
            Sewn { visible: !Notifs.all.length; t: root.t; light: Look.light; name: "whale"; x: 20; y: 78; width: 160; height: 155 }
            Big { t: root.t; visible: !Notifs.all.length; x: 212; y: 96; text: Notifs.quiet ? "shh." : "nothing new"; color: root.c.fg; font.pixelSize: 34 }
            Txt { t: root.t; visible: !Notifs.all.length; x: 212; y: 146; width: parent.width - x; wrapMode: Text.Wrap; maximumLineCount: 3; text: Notifs.quiet ? "only what is urgent gets through." : "the whale keeps here what it brings you."; color: root.c.fg }
            ListView {
                id: notes
                visible: Notifs.all.length > 0
                y: 66; width: parent.width
                height: visible ? Math.min(contentHeight, 1110) : 0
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
                    bottomPadding: 8
                    Item {
                        visible: !!kept.group && (kept.group.first || kept.group.notes.length > 1)
                        width: parent.width; height: 48
                        Big { t: root.t; x: 6; y: 12; visible: kept.group?.first ?? false; text: (kept.group?.day ?? "").toLowerCase(); color: root.c.fg; font.pixelSize: 26 }
                        Txt { t: root.t; visible: (kept.group?.notes.length ?? 0) > 1; anchors { right: parent.right; rightMargin: 8 } y: 16; text: (kept.group?.app ?? "").toLowerCase() + ", " + (kept.group?.notes.length ?? 0) + " letters"; color: root.c.muted; font.pixelSize: 19 }
                    }
                    Note { t: root.t; note: kept.modelData; plain: true; chosen: Notifs.chosen === kept.modelData; width: notes.width }
                }
            }
        }
    }
}
