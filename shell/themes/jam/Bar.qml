import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services
import "words.js" as Words

// A bar of chocolate that runs down from the upper edge. A workspace is a strawberry, the one on the screen a rabbit, an empty
// one a daisy. The drips take no click, and over windows they end before the titles.
Item {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool bare: !!bar && Windows.empty.includes(bar.screen?.name)
    readonly property string here: bar?.screen?.name ?? ""
    readonly property int current: Windows.idOf(Hyprland.monitors.values.find(m => m.name === here)?.activeWorkspace)
    // One to nine are always there, and after them the ones with a name.
    readonly property var spaces: [...Array.from({ length: 9 }, (_, i) => Windows.teams.find(s => s.id === i + 1) ?? { id: i + 1, to: String(i + 1), name: "", windows: [] }), ...Windows.teams.filter(s => s.id < 1 || s.id > 9)]

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar?.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }
    Region {
        id: slab
        readonly property real unit: root.bar?.unit ?? 1
        width: root.bar?.width ?? 0; height: Math.ceil(62 * unit)
    }
    onVisibleChanged: if (visible && bar) bar.mask = slab
    Component.onCompleted: if (visible && bar) bar.mask = slab
    Component.onDestruction: if (bar?.mask === slab) bar.mask = null

    Choc { y: -4; width: root.width; c: root.c; most: root.bare ? 44 : 18 / Math.max(1, slab.unit) }

    component Said: Word { t: root.t; anchors.verticalCenter: parent?.verticalCenter; color: root.c.onChoc; font.pixelSize: 21 }
    component Drawn: Sign { anchors.verticalCenter: parent?.verticalCenter; color: root.c.onChoc }
    // The place to press, as high as the bar.
    component Press: MouseArea {
        anchors { fill: parent; topMargin: -16; bottomMargin: -14; leftMargin: -11; rightMargin: -11 }
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }
    // One thing in the bar: a drawing, words, and what a press does.
    component Thing: Item {
        id: thing
        property string sign
        property string text
        property bool dim: false
        property bool hot: false
        property real most: 400
        property real least: 0
        signal pressed(var event)
        signal wheeled(var event)
        anchors.verticalCenter: parent?.verticalCenter
        width: text ? words.x + Math.max(least, words.width) : 28; height: 34
        opacity: dim ? .62 : 1
        Drawn { id: drawn; visible: thing.sign; name: thing.sign; color: thing.hot ? "#ff9f82" : root.c.onChoc }
        Said { id: words; x: thing.sign ? 38 : 0; width: Math.min(implicitWidth, thing.most - x); text: thing.text; color: thing.hot ? "#ff9f82" : root.c.onChoc; font.underline: at.containsMouse }
        Press { id: at; onClicked: event => thing.pressed(event); onWheel: event => { event.accepted = false; thing.wheeled(event) } }
    }

    Row {
        id: west
        x: 22
        Repeater {
            model: ScriptModel { values: root.spaces; objectProp: "id" }
            Item {
                id: space
                required property var modelData
                readonly property bool on: modelData.id === root.current
                readonly property bool full: modelData.windows.length > 0
                readonly property int far: modelData.id > 0 ? 0 : 12       // a name needs more room than a number
                width: Math.max(78, 59 + 2 * far + name.implicitWidth); height: 60
                Art { visible: space.on; t: root.t; name: visible ? "bun" : ""; x: space.far + (own ? 6 : 0); y: own ? -2 : -4; width: own ? 32 : 56 }
                Art { visible: !space.on && space.full; t: root.t; name: visible ? "berry" : ""; x: space.far + (own ? 12 : 6); y: 6; width: own ? 36 : 46 }
                Art { visible: !space.on && !space.full; t: root.t; name: visible ? "daisy" : ""; x: space.far + 12; y: 16; width: 32 }
                Big { id: name; t: root.t; x: 2 * space.far + (space.on ? 56 : 51); y: 22; height: 28; verticalAlignment: Text.AlignVCenter; text: Windows.called(space.modelData, true); color: over.containsMouse ? "#ffc46b" : "#fff3df"; font.pixelSize: 24 }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Windows.enter(space.modelData) }
            }
        }
        // What the one on the screen is called.
        Word {
            t: root.t
            readonly property string called: Windows.called(root.current)
            visible: root.current > 0 && called !== String(root.current) && root.width > 2100
            leftPadding: root.spaces.length > 9 ? 24 : 8; height: 60; verticalAlignment: Text.AlignVCenter
            text: called.replace(/^\d+ /, ""); color: root.c.onChocSub
        }
    }

    // The song takes the room that is left before the time.
    Thing {
        x: Math.max(800, west.x + west.width + 30); y: 13; anchors.verticalCenter: undefined
        most: middle.x - x - 26
        visible: Media.here && most > 150
        sign: "note"; dim: !Media.playing
        text: [Media.title, Media.artist].filter(part => part).join(", ").toLowerCase()
        onPressed: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle()
    }
    Row {
        id: middle
        x: Math.max(west.x + west.width + 30, Math.min(1192, east.x - width - 34))
        height: 60
        spacing: 26
        Item {
            width: date.width; height: 60
            Said { id: date; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); font.underline: day.containsMouse }
            MouseArea { id: day; anchors { fill: parent; leftMargin: -14; rightMargin: -14 } hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") }
        }
        Item {
            width: time.width; height: 60
            Big { id: time; t: root.t; y: 8; height: 46; verticalAlignment: Text.AlignVCenter; text: Settings.time(clock.date); color: root.c.onChoc; font { pixelSize: 34; underline: hour.containsMouse } }
            MouseArea { id: hour; anchors { fill: parent; leftMargin: -12; rightMargin: -11 } hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") }
        }
        Item {
            width: 31; height: 60
            Drawn { name: "gear"; size: 31; color: gear.containsMouse ? "#ffc46b" : root.c.onChoc }
            MouseArea { id: gear; anchors { fill: parent; leftMargin: -13; rightMargin: -13 } hoverEnabled: true; onClicked: Busy.toggle("config") }
        }
    }

    Row {
        id: east
        x: root.width - 40 - width
        height: 60
        spacing: 26
        // While the screen is recorded; a click stops it.
        Thing { visible: Film.on || !!Audio.listener; hot: true; sign: Film.on ? "film" : "mic"; text: Film.on ? Film.time : ""; onPressed: if (Film.on) Film.toggle() }
        Thing { visible: Pomodoro.begun; sign: "timer"; least: 58; dim: !Pomodoro.running; text: Pomodoro.time; onPressed: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() }
        Thing { visible: Idle.awake; sign: "cup"; onPressed: Idle.setAwake(false) }
        Thing {
            id: vpn
            visible: Vpn.state !== ""
            sign: "key"; hot: Vpn.state === "error"; dim: Vpn.state === "disconnected"
            text: ({ connected: Vpn.place || "on", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "off"
            // Never switches it off: one wrong click would show the real address.
            onPressed: event => event.button === Qt.RightButton ? networks.toggle(vpn) : Vpn.state === "disconnected" ? Vpn.connect() : Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")')
        }
        Item {
            id: net
            visible: Net.cards.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Net.online ? 62 + Math.max(speed.implicitWidth, 44) : 28; height: 34
            NetMark { anchors.verticalCenter: parent.verticalCenter; size: 28; thick: 1.7; ink: Net.online ? root.c.onChoc : root.c.onChocSub }
            // megabytes a second that come in
            Drawn { visible: Net.online; x: 36; name: "low"; size: 20; thick: 3; color: root.c.onChocSub }
            Said { id: speed; x: 60; visible: Net.online; text: Net.rate }
            Press { onClicked: networks.toggle(net) }
        }
        Thing { id: loud; visible: !!Audio.speaker; sign: Audio.muted ? "mute" : "vol"; least: 27; text: Audio.muted ? "" : Audio.volume; dim: Audio.muted; onPressed: event => event.button === Qt.RightButton ? outputs.toggle(loud) : Audio.mute(); onWheeled: event => { event.accepted = true; Audio.wheel(event) } }
        Item {
            visible: Battery.here
            anchors.verticalCenter: parent.verticalCenter
            width: 38 + power.implicitWidth + (Battery.charging ? 24 : 0); height: 34
            Drawn { name: "bat"; size: 30; color: Battery.low ? "#ff9f82" : root.c.onChoc }
            Rectangle { x: 6.5; y: 13.2; width: 14.500 * Battery.level / 100; height: 7.200; radius: 1; color: Battery.low ? "#ff9f82" : root.c.onChoc }
            Said { id: power; x: 38; text: Battery.level; color: Battery.low ? "#ff9f82" : root.c.onChoc }
            Drawn { visible: Battery.charging; x: parent.width - 20; name: "bolt"; size: 22; solid: true; thick: 1 }
            Press { onClicked: Busy.toggle("config") }
        }
        Repeater {
            model: SystemTray.items
            // Plain, in the colour of the icing: the drawings of the theme are too fine at this size.
            TraySign {
                id: icon
                required property var modelData
                anchors.verticalCenter: parent?.verticalCenter
                ink: root.c.onChoc; lit: root.t.dark.acc
                on: modelData.status === Status.NeedsAttention
                app: Apps.ofTray(modelData)
                visible: modelData.status !== Status.Passive
                MouseArea {
                    anchors { fill: parent; margins: -10 }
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
        // The bell: how many are new, crossed out while it is told to be quiet.
        Thing { id: bell; sign: Notifs.quiet ? "hush" : "bell"; least: 14; text: Notifs.unread > 0 ? Math.min(99, Notifs.unread) : ""; onPressed: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell) }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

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

    // One list of the panel by itself.
    component Leaf: Popout {
        id: leaf
        property string what
        t: root.t
        bar: root.bar
        wide: 520
        onVisibleChanged: if (visible) inner.setSource(what + ".qml", { t: root.t, c: Qt.binding(() => leaf.c), width: 452 }); else { inner.source = ""; Switches.ask = "" }
        // The question comes below: the list grows downward, and no line may move under the mouse.
        Item {
            width: parent.width; height: inner.height + (ask.item?.visible ? ask.height + 20 : 0) + 24
            Loader { id: inner; x: 24; y: 10; width: 452 }
            Loader { id: ask; active: leaf.visible; x: 20; y: 26 + inner.height; sourceComponent: Ask { t: root.t; c: leaf.c; width: 460 } }
        }
    }
    Leaf { id: networks; what: "Networks" }
    Leaf { id: outputs; what: "Outputs" }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 600
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        keys: event => Notifs.key(event)
        Column {
            width: parent.width
            Item {
                width: parent.width; height: 70
                Big { t: root.t; x: 22; anchors.verticalCenter: parent.verticalCenter; text: "notes"; color: list.c.fg; font.pixelSize: 32 }
                Word { t: root.t; x: 130; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 4 } text: Notifs.all.length ? Notifs.all.length + " kept" : ""; color: list.c.muted; font.pixelSize: 18 }
                Row {
                    anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Push { t: root.t; c: list.c; size: 18; text: "quiet"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                    Push { t: root.t; c: list.c; size: 18; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
                }
            }
            Item {
                visible: !Notifs.all.length
                width: parent.width; height: 190
                Art { t: root.t; night: !Look.light; name: list.visible ? "bun" : ""; x: 30; y: 10; width: own ? 74 : 120 }
                Big { t: root.t; x: 180; y: 46; text: Notifs.quiet ? "shh" : "no crumbs left"; color: list.c.fg; font.pixelSize: 30 }
                Word { t: root.t; x: 180; y: 92; text: Notifs.quiet ? "only urgent ones pop up now" : "new notes pop up here"; color: list.c.muted }
            }
            ListView {
                id: notes
                visible: Notifs.all.length > 0
                x: 14; width: 556
                height: visible ? Math.min(contentHeight, 1080) + 8 : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                readonly property var all: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : []
                model: ScriptModel { values: notes.all }
                Connections { target: Notifs; function onChosenChanged() { if (Notifs.chosen) notes.positionViewAtIndex(notes.all.indexOf(Notifs.chosen), ListView.Contain) } }
                // The first of a program and a day has a heading, the others lie close under it.
                delegate: Column {
                    id: kept
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null
                    width: notes.width
                    bottomPadding: 10
                    Item {
                        visible: !!kept.group && (kept.group.first || kept.group.notes.length > 1)
                        width: 548; height: 38
                        Big { t: root.t; visible: kept.group?.first ?? false; x: 8; y: 6; text: (kept.group?.day ?? "").toLowerCase(); color: list.c.accText; font.pixelSize: 23 }
                        Word { t: root.t; visible: (kept.group?.notes.length ?? 0) > 1; anchors { right: parent.right; rightMargin: 8 } y: 9; text: (kept.group?.app ?? "").toLowerCase() + ", " + (kept.group?.notes.length ?? 0) + " notes"; color: list.c.muted; font.pixelSize: 17 }
                    }
                    Slip { t: root.t; note: kept.modelData; chosen: Notifs.chosen === kept.modelData }
                }
            }
        }
    }
}
