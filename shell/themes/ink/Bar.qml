import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services

// One line of ink over the windows. On the empty desktop it keeps its room and steps back until the pointer is there:
// everything in it stands on the paper too. It stays while the screen is recorded: the way to stop that is in it.
Rectangle {
    id: root
    required property var t
    property var bar: null                // its window; without one it is only a picture
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property var team: Windows.teams[Windows.currentOn(bar?.screen?.name)] ?? null
    readonly property bool away: !!bar && Windows.bare.includes(bar.screen.name) && !Film.on && !hover.hovered && Busy.sheet !== "dashboard" && !trayMenu.visible && !list.visible && !offer.visible

    height: 40
    color: away ? "transparent" : c.bg
    HoverHandler { id: hover }

    // For a window: what a right click on its name offers.
    function ask(item, w) {
        const same = offer.w === w && offer.visible;
        offer.visible = false;
        if (same || !w) return;
        offer.w = w;
        offer.toggle(item);
    }
    function enter(id) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`) }

    // Quickshell does not follow where a window stands: ask after everything that moves one.
    Connections {
        target: Hyprland
        enabled: !!root.bar
        function onRawEvent(event) {
            if (/^(openwindow|closewindow|movewindow|changefloatingmode|fullscreen|activewindow|workspace|configreloaded|togglegroup)$/.test(event.name)) ask.restart();
            else if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(waiting);
        }
    }
    Timer { id: ask; interval: 120; running: !!root.bar; onTriggered: { Hyprland.refreshMonitors(); Hyprland.refreshToplevels() } }
    // The desktop asks for the numbers while it shows. Beside windows this line does, half as often.
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: !!root.bar && root.visible && !Windows.bare.length && !Busy.on; onTriggered: Stats.read() }

    component Word: Mono { k: root.k; font.pixelSize: 14; anchors.verticalCenter: parent?.verticalCenter }
    // A word that can be clicked, as high as the bar, with a sign in front of some.
    component Act: Item {
        id: act
        property alias text: said.text
        property alias mark: sign.sourceComponent
        property alias color: said.color
        property alias font: said.font
        signal clicked(var event)
        signal wheel(var event)
        width: said.x + said.width; height: 40
        Loader { id: sign; anchors.verticalCenter: parent.verticalCenter }
        Word { id: said; x: sign.width ? sign.width + 9 : 0; color: over.containsMouse ? root.c.fg : root.c.muted }
        MouseArea {
            id: over
            anchors { fill: parent; leftMargin: -11; rightMargin: -11 }
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => act.clicked(event)
            onWheel: event => { event.accepted = false; act.wheel(event) }
        }
    }

    Item {
        anchors.fill: parent
        visible: !root.away

        Row {
            id: left
            x: 16
            height: 40
            spacing: 24
            Item {
                width: mark.width; height: 40
                Word { id: mark; text: Quickshell.env("USER") + `/index<font color="${root.c.accText}">_</font>`; textFormat: Text.StyledText }
                MouseArea { anchors { fill: parent; margins: -8 } onClicked: Hyprland.dispatch(`hl.dsp.event("aryshell command")`) }
            }
            Row {
                spacing: 2
                Repeater {
                    // The nine, and the hidden ones that are there.
                    model: [...Array(9).keys()].map(i => i + 1).concat(Windows.teams.map(team => team.id).filter(id => id < 0 || id > 9))
                    MouseArea {
                        id: eye
                        required property int modelData
                        readonly property var team: Windows.teams.find(team => team.id === modelData) ?? null
                        readonly property bool here: !!team && team === root.team
                        readonly property bool open: !!team?.windows.length
                        width: 34 + 5 + number.width + 12; height: 40
                        hoverEnabled: true
                        onClicked: if (modelData > 0) root.enter(modelData); else Windows.enter(team)
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 34; height: 20
                            sourceSize: Qt.size(34, 20)
                            source: root.k.dir + `art/bar-${eye.here ? "here" : eye.open || eye.containsMouse ? "open" : "shut"}${Look.light ? "-light" : ""}.svg`
                        }
                        Word { id: number; x: 39; text: eye.team?.mark ?? eye.modelData; color: eye.here || eye.containsMouse ? root.c.fg : root.c.muted; font.bold: eye.here }
                    }
                }
            }
        }

        // What you are in. It gives way first.
        Row {
            id: title
            readonly property real room: right.x - 24 - x
            readonly property string how: {
                const o = root.front?.lastIpcObject;
                return !o ? "" : o.fullscreen ? "fullscreen" : o.floating ? "floats" : "";
            }
            x: left.x + left.width + 18
            height: 40
            visible: room > 80
            clip: true
            Word { id: app; text: root.front ? Apps.of(root.front).name.toLowerCase() : "nothing is open here"; color: root.front ? root.c.fg : root.c.muted; font.bold: !!root.front }
            Word { width: Math.max(0, Math.min(implicitWidth, title.room - app.width - manner.width)); text: Apps.title(root.front) ? " · " + Apps.title(root.front) : ""; color: root.c.fg }
            Word { id: manner; text: title.how ? " · " + title.how : ""; color: root.c.muted }
        }
        MouseArea {
            x: title.x; width: Math.min(title.implicitWidth, title.room); height: 40
            enabled: title.visible && !!root.front
            acceptedButtons: Qt.MiddleButton | Qt.RightButton
            onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.front) : root.ask(title, root.front)
        }

        Row {
            id: right
            anchors { right: parent.right; rightMargin: 16 }
            height: 40
            spacing: 22
            readonly property bool wide: parent.width > 2200        // not on a screen that stands upright: there is the song or the machine
            // First in the row, so that nothing beside it moves when it comes.
            Act { visible: Film.on; mark: Rectangle { width: 14; height: 14; radius: 7; color: root.c.deep } text: Film.time; color: root.c.fg; font.bold: true; onClicked: Film.toggle() }
            Act {
                visible: Media.here
                opacity: Media.playing ? 1 : 0.5
                text: { const all = (Media.title + (Media.artist ? " · " + Media.artist : "")).toLowerCase(); return all.length > 44 ? all.slice(0, 43).trim() + "…" : all }
                onClicked: Media.toggle()
            }
            // The time that is left of a focus or a timer. A click stops it and goes on, a right click starts it anew.
            Act {
                visible: Pomodoro.begun
                opacity: Pomodoro.running ? 1 : 0.5
                text: Pomodoro.name + " " + Pomodoro.time
                color: root.c.fg
                onClicked: event => event.button === Qt.RightButton ? Pomodoro.reset() : Pomodoro.toggle()
            }
            Word {
                visible: right.wide || !Media.here
                text: [["cpu", Stats.cpu, Stats.cpuHeat], ["gpu", Stats.gpu, Stats.gpuHeat]].filter(g => !isNaN(g[1])).map(g => `${g[0]} ${Math.round(g[1])}%` + (isNaN(g[2]) ? "" : ` ${Math.round(g[2])}°`))
                    .concat(Stats.memoryAll ? [`mem ${Math.round(100 * Stats.memory / Stats.memoryAll)}%`] : []).join(" · ")
                color: Stats.cpuHeat >= 90 || Stats.gpuHeat >= 90 || Stats.memory > 0.93 * Stats.memoryAll ? root.c.accText : root.c.fg
            }
            Act {
                id: net
                mark: NetMark { size: 16; ink: net.color }
                text: (Net.online ? `↓${Net.rate} mb/s` : "offline") + (Vpn.state === "connected" ? " · vpn " + Vpn.place : Vpn.state === "error" ? " · vpn failed" : Vpn.state ? " · vpn " + (Vpn.state === "disconnected" ? "off" : "…") : "")
                // Never switches the vpn off: one wrong click would show the real address.
                onClicked: if (Vpn.state === "disconnected") Vpn.connect()
            }
            Act { visible: Idle.awake; text: "awake"; onClicked: Idle.setAwake(false) }
            Word { visible: Battery.here; text: "bat " + Battery.level + "%" + (Battery.charging ? " +" : ""); color: Battery.low ? root.c.accText : root.c.fg; font.bold: Battery.low }
            Act {
                visible: !!Audio.speaker
                text: Audio.muted ? "muted" : "vol " + Audio.volume
                onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
                onWheel: event => Audio.wheel(event)
            }
            Row {
                height: 40
                visible: icons.count > 0 && !!root.bar
                spacing: 12
                Repeater {
                    id: icons
                    model: root.bar ? SystemTray.items : []
                    Emblem {
                        id: icon
                        required property var modelData
                        anchors.verticalCenter: parent?.verticalCenter
                        k: root.k
                        paper: Look.light
                        width: 22; height: 22
                        app: Apps.ofTray(modelData)
                        visible: modelData.status !== Status.Passive
                        Rectangle { visible: icon.modelData.status === Status.NeedsAttention; x: 17; y: -2; width: 7; height: 7; radius: 4; color: root.c.acc }
                        MouseArea {
                            anchors { fill: parent; topMargin: -9; bottomMargin: -9; leftMargin: -6; rightMargin: -6 }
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
            // Chartreuse as high as the bar with something new, a word without.
            Rectangle {
                id: waiting
                readonly property bool lit: Notifs.unread > 0 && !Notifs.quiet
                width: count.width + (lit ? 14 : 0); height: 40
                color: lit ? root.c.acc : "transparent"
                Word { id: count; anchors.horizontalCenter: parent.horizontalCenter; text: Notifs.quiet ? "quiet" : Notifs.unread ? Notifs.unread + " waiting" : "nothing new"; color: waiting.lit ? root.c.onAcc : root.c.muted }
                MouseArea {
                    anchors { fill: parent; leftMargin: waiting.lit ? 0 : -8; rightMargin: anchors.leftMargin }
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(waiting)
                }
            }
            Act { text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.fg; onClicked: Busy.toggle("dashboard") }
            // The way to config stands right before the time, whatever comes and goes on the left.
            Row {
                height: 40
                spacing: 10
                Emblem {
                    anchors.verticalCenter: parent.verticalCenter
                    k: root.k
                    paper: Look.light
                    width: 20; height: 20
                    app: ({ emblem: "settings", name: "config" })
                    Rectangle { visible: Busy.sheet === "config"; y: 23; width: 20; height: 2; color: root.c.deep }
                    MouseArea { anchors { fill: parent; topMargin: -10; bottomMargin: -10; leftMargin: -10; rightMargin: -4 } onClicked: Busy.toggle("config") }
                }
                Act { text: Settings.time(clock.date); color: root.c.fg; font.bold: true; onClicked: Busy.toggle("dashboard") }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Popout {
        id: trayMenu
        property var item: null
        k: root.k
        bar: root.bar
        title: "// " + (item ? Apps.ofTray(item).name.toLowerCase() : "")
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { k: trayMenu.day; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }
    Popout {
        id: offer
        property var w: null
        k: root.k
        bar: root.bar
        wide: 280
        title: "// " + (w ? Apps.of(w).name.toLowerCase() : "")
        onVisibleChanged: if (!visible) w = null
        Column {
            width: parent.width
            Repeater {
                model: Windows.choices(offer.w)
                Rectangle {
                    id: choice
                    required property var modelData
                    width: parent.width; height: 32
                    color: point.containsMouse ? offer.day.c.fg : "transparent"
                    Mono { k: offer.day; x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; text: choice.modelData.name; color: point.containsMouse ? offer.day.c.bg : offer.day.c.fg }
                    MouseArea { id: point; anchors.fill: parent; hoverEnabled: true; onClicked: { const run = choice.modelData.run; offer.visible = false; run() } }
                }
            }
        }
    }
    Popout {
        id: list
        k: root.k
        bar: root.bar
        wide: 476
        title: "// waiting"
        side: Notifs.all.length ? Notifs.all.length + " kept" : ""
        onPressed: event => Notifs.key(event)
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            spacing: 14
            Row {
                spacing: 8
                Btn { k: list.day; text: "quiet: " + (Notifs.quiet ? "on" : "off"); on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                Btn { k: list.day; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
            }
            Column {
                visible: !Notifs.all.length
                spacing: 8
                bottomPadding: 6
                Brush { k: list.day; text: "Nothing waits for you."; font.pixelSize: 26 }
                Mono { k: list.day; text: "a click opens one, it stays here until you clear it"; color: list.day.c.muted; font.pixelSize: 14 }
            }
            ListView {
                id: notes
                width: parent.width
                height: Math.min(contentHeight, 1080)
                visible: count
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // The notes themselves, group after group, so that one stays the same thing when another comes.
                model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                delegate: Column {
                    id: entry
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null      // it begins one
                    Mono { visible: !!entry.group?.first; k: list.day; height: 34; verticalAlignment: Text.AlignVCenter; text: entry.group ? "// " + entry.group.day.toLowerCase() : ""; color: list.day.c.muted; font.pixelSize: 14 }
                    Notice { k: list.day; note: entry.modelData; dated: true; leads: !!entry.group; many: entry.group?.notes.length ?? 0 }
                }
                Connections { target: Notifs; function onChosenChanged() { const at = notes.model.values.indexOf(Notifs.chosen); if (at >= 0) notes.positionViewAtIndex(at, ListView.Contain) } }
            }
            Mono { visible: notes.count > 0; k: list.day; text: "↑ ↓ choose · enter opens · delete takes it out"; color: list.day.c.muted; font.pixelSize: 14 }
        }
    }
}
