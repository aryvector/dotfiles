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
    readonly property var front: Windows.front
    readonly property var team: Windows.teams[Windows.current] ?? null
    readonly property bool away: !!bar && Windows.bare.includes(bar.screen.name) && !Film.on && !hover.hovered && Busy.sheet !== "dashboard" && !trayMenu.visible && !list.visible

    height: 40
    color: away ? "transparent" : c.bg
    HoverHandler { id: hover }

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
        signal wheel(int by)
        width: said.x + said.width; height: 40
        Loader { id: sign; anchors.verticalCenter: parent.verticalCenter }
        Word { id: said; x: sign.width ? sign.width + 9 : 0; color: over.containsMouse ? root.c.fg : root.c.muted }
        MouseArea {
            id: over
            anchors { fill: parent; leftMargin: -11; rightMargin: -11 }
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => act.clicked(event)
            onWheel: event => act.wheel(event.angleDelta.y > 0 ? 1 : -1)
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
                        onWheel: event => {
                            const to = Windows.teams[Windows.current + (event.angleDelta.y < 0 ? 1 : -1)];
                            if (to) Windows.enter(to);
                        }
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
            Word { width: Math.max(0, Math.min(implicitWidth, title.room - app.width - state.width)); text: Apps.title(root.front) ? " · " + Apps.title(root.front) : ""; color: root.c.fg }
            Word { id: state; text: title.how ? " · " + title.how : ""; color: root.c.muted }
        }

        Row {
            id: right
            anchors { right: parent.right; rightMargin: 16 }
            height: 40
            spacing: 22
            readonly property bool wide: parent.width > 2200
            // First in the row, so that nothing beside it moves when it comes.
            Act { visible: Film.on; mark: Rectangle { width: 14; height: 14; radius: 7; color: root.c.deep } text: Film.time; color: root.c.fg; font.bold: true; onClicked: Film.toggle() }
            Act {
                visible: right.wide && !!Media.player
                text: (Media.title + (Media.player?.trackArtist ? " · " + Media.player.trackArtist : "")).toLowerCase().slice(0, 44) + (Media.playing ? "" : " · paused")
                onClicked: if (Media.player.canTogglePlaying) Media.player.togglePlaying()
            }
            Word {
                visible: parent.width > 500 && right.parent.width > 1700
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
            Act {
                visible: !!Audio.speaker
                text: Audio.muted ? "muted" : "vol " + Audio.volume
                onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
                onWheel: by => Audio.step(2 * by)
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
                            onWheel: event => icon.modelData.scroll(event.angleDelta.y, false)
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
            Word { text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toLowerCase() }
            Act { text: Qt.formatTime(clock.date, "hh:mm"); color: root.c.fg; font.bold: true; onClicked: Busy.toggle("dashboard") }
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
        id: list
        k: root.k
        bar: root.bar
        wide: 476
        title: "// waiting"
        side: Notifs.all.length ? Notifs.all.length + " kept" : ""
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
                Mono { k: list.day; text: "what arrives is kept here until you clear it"; color: list.day.c.muted; font.pixelSize: 14 }
            }
            ListView {
                id: notes
                width: parent.width
                height: Math.min(contentHeight, 1100)
                visible: count
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? Notifs.all : [] }
                delegate: Notice { required property var modelData; k: list.day; note: modelData; dated: true }
            }
        }
    }
}
