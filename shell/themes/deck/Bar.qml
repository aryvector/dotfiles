import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services

// The top bar: the map of every workspace, the window in front, the tray and the clock. The status line at the bottom
// belongs to it, in a window of its own.
Rectangle {
    id: root
    required property var t
    property var bar: null                // its window; without one it is only a picture
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property var team: Windows.teams[Windows.currentOn(bar?.screen?.name)] ?? null

    height: 64
    color: c.bg

    function enter(team) {
        if (team) Windows.enter(team);
    }
    // What can be done with a window: a right click on it, on the map or in the middle.
    function offer(w, item) {
        const same = offers.visible && offers.w === w;
        offers.visible = false;
        if (same || !w) return;
        offers.w = w;
        offers.toggle(item);
    }

    // Quickshell does not follow where a window stands: ask after everything that moves one.
    Connections {
        target: Hyprland
        enabled: !!root.bar
        function onRawEvent(event) {
            if (/^(openwindow|closewindow|movewindow|changefloatingmode|fullscreen|activewindow|workspace|configreloaded|togglegroup)$/.test(event.name)) ask.restart();
            else if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }
    Timer { id: ask; interval: 120; running: !!root.bar; onTriggered: { Hyprland.refreshMonitors(); Hyprland.refreshToplevels() } }
    Loader { active: !!root.bar; sourceComponent: StatusLine { k: root.k; bar: root.bar; front: root.front; team: root.team; shown: root.visible } }

    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: root.c.line }

    Row {
        id: left
        x: 24
        height: 63
        spacing: 28
        Mono {
            k: root.k
            anchors.verticalCenter: parent.verticalCenter
            text: Quickshell.env("USER") + `<font color="${root.c.accText}">/</font>index<font color="${root.c.accText}">_</font>`
            textFormat: Text.StyledText
            font { pixelSize: 22; bold: true; letterSpacing: -0.22 }
            MouseArea { anchors { fill: parent; margins: -12 } onClicked: Hyprland.dispatch(`hl.dsp.event("aryshell command")`) }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 32; color: root.c.line }
        Mini { id: mini; k: root.k; current: Windows.currentOn(root.bar?.screen?.name); front: root.front; height: 63; onEnter: team => root.enter(team); onOffer: (w, item) => root.offer(w, item) }
    }

    // In the middle of the screen, or as near to it as the map leaves room. A window of the map tells its name here while the
    // pointer is on it: most are too small to carry one.
    Row {
        id: title
        readonly property var w: mini.pointed ?? root.front
        readonly property var team: mini.pointed ? Windows.teams.find(team => team.windows.includes(mini.pointed)) ?? null : root.team
        readonly property real from: left.x + left.width + 28
        readonly property real room: Math.min(900, right.x - 28 - from)
        x: Math.max(from, Math.min(right.x - 28 - width, (parent.width - width) / 2))
        height: 63
        spacing: 12
        visible: room > 200
        Emblem { visible: title.w; k: root.k; w: title.w; width: 36; height: 36; anchors.verticalCenter: parent.verticalCenter }
        Mono { id: app; k: root.k; anchors.verticalCenter: parent.verticalCenter; text: title.w ? Apps.of(title.w).name.toLowerCase() : "desktop"; font { pixelSize: 18; bold: true } }
        Mono {
            k: root.k
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.max(0, title.room - app.width - space.width - (title.w ? 72 : 24)))
            text: mini.pointed ? Apps.title(title.w) : Command.open ? "launcher open · super+space" : title.w ? Apps.title(title.w) : "no window on this workspace"
            color: root.c.muted
            font.pixelSize: 18
        }
        Tag { id: space; k: root.k; anchors.verticalCenter: parent.verticalCenter; hollow: true; text: title.team ? Windows.called(title.team) : "?" }
    }
    MouseArea {
        x: title.x; width: title.width; height: 63
        visible: title.visible && !!root.front && !!root.bar
        acceptedButtons: Qt.RightButton | Qt.MiddleButton
        onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.front) : root.offer(root.front, title)
    }

    // The song takes what the title leaves, never the other way round. A click pauses.
    Row {
        id: song
        readonly property real room: Math.min(400, right.x - 28 - title.x - (title.visible ? title.width : 0) - 28)
        visible: Media.here && room > 160 && !(Windows.bare.includes(root.bar?.screen?.name) && !Command.open && Look.shows("audio") && Themes.sourceOf("Desktop", Themes.now) === "deck")
        x: right.x - 28 - width
        height: 63
        spacing: 12
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater { model: [10, 20, 14, 24, 12]; Rectangle { required property int modelData; anchors.verticalCenter: parent.verticalCenter; width: 4; height: Media.playing ? modelData : 4; color: Media.playing ? root.c.acc : root.c.muted } }
        }
        Mono { id: tune; k: root.k; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, song.room - 44); text: Media.title.toLowerCase(); color: Media.playing ? root.c.fg : root.c.muted; font.pixelSize: 16
            MouseArea { anchors { fill: parent; leftMargin: -48; rightMargin: -10; topMargin: -16; bottomMargin: -16 } acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle() } }
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: 24 }
        height: 63
        spacing: 22
        // The screen is being recorded. First in the row, so nothing else moves when it comes; a click ends it.
        Rectangle {
            visible: Film.on && !!root.bar
            anchors.verticalCenter: parent.verticalCenter
            width: filmed.width + 24; height: 32
            color: stop.containsMouse ? root.c.lit : "transparent"
            border { width: 1; color: "#ff4033" }
            Row {
                id: filmed
                anchors.centerIn: parent
                spacing: 10
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: "#ff4033" }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "rec"; color: root.c.muted; font.pixelSize: 16 }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: Film.time; font { pixelSize: 16; bold: true } }
            }
            MouseArea { id: stop; anchors { fill: parent; topMargin: -15; bottomMargin: -15 } hoverEnabled: true; onClicked: Film.toggle() }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: icons.count > 0 && !!root.bar
            spacing: 10
            Repeater {
                id: icons
                model: root.bar ? SystemTray.items : []
                Emblem {
                    id: icon
                    required property var modelData
                    k: root.k
                    bare: true
                    width: 28; height: 28
                    app: Apps.ofTray(modelData)
                    visible: modelData.status !== Status.Passive
                    Rectangle { visible: icon.modelData.status === Status.NeedsAttention; x: 22; y: 0; width: 6; height: 6; color: root.c.warn }
                    MouseArea {
                        anchors { fill: parent; topMargin: -14; bottomMargin: -14; leftMargin: -5; rightMargin: -5 }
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
        // Lit with something new, amber when one of them is critical, crossed out while it is told to be quiet.
        Item {
            id: bell
            readonly property bool alarm: Notifs.all.some(note => note.critical && !note.read)
            width: signs.width; height: 63
            Row {
            id: signs
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Image {
                width: 28; height: 28
                sourceSize: Qt.size(28, 28)
                source: root.t.dir + "icons/bell-bare" + (Look.light ? "-light" : "") + ".svg"
                Rectangle { visible: Notifs.quiet; anchors.centerIn: parent; width: 32; height: 2; rotation: -45; antialiasing: true; color: root.c.muted }
            }
            Mono {
                k: root.k
                anchors.verticalCenter: parent.verticalCenter
                text: Notifs.quiet ? "quiet" : Notifs.unread
                color: Notifs.quiet || !Notifs.unread ? root.c.muted : bell.alarm ? root.c.warn : root.c.accText
                font { pixelSize: 16; bold: !Notifs.quiet }
            }
            }
            MouseArea {
                anchors { fill: parent; leftMargin: -8; rightMargin: -8 }
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
            }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 32; color: root.c.line }
        // The sign for config stands at the time, so nothing that comes or goes in this row moves it.
        Row {
            height: 63
            spacing: 16
            component Moment: MouseArea { property string opens: "dashboard"; anchors { fill: parent; topMargin: -20; bottomMargin: -20; leftMargin: -8; rightMargin: -8 } enabled: !!root.bar; onClicked: Busy.toggle(opens) }
            Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.muted; font.pixelSize: 16; Moment {} }
            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 30; height: 30
                sourceSize: Qt.size(30, 30)
                source: root.t.dir + "icons/settings-bare" + (Look.light ? "-light" : "") + ".svg"
                Moment { opens: "config" }
            }
            Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: Settings.time(clock.date); font { pixelSize: 24; bold: true; letterSpacing: 0.48 } Moment { anchors.rightMargin: -24 } }
        }
    }
    // Minutes: nothing in the bar moves every second beside a window. The desktop's own clock has the seconds.
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Popout {
        id: offers
        property var w: null
        k: root.k
        bar: root.bar
        title: "// " + (w ? Apps.of(w).name.toLowerCase() : "")
        onVisibleChanged: if (!visible) w = null
        Column {
            width: parent.width
            Repeater {
                model: Windows.choices(offers.w)
                Rectangle {
                    id: choice
                    required property var modelData
                    width: parent.width; height: 36
                    color: over.containsMouse ? root.c.acc : "transparent"
                    Mono { k: root.k; x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; text: choice.modelData.name; color: over.containsMouse ? root.c.onAcc : root.c.fg }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const run = choice.modelData.run; offers.visible = false; run() } }
                }
            }
        }
    }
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
            sourceComponent: TrayMenu { k: root.k; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }
    Popout {
        id: list
        k: root.k
        bar: root.bar
        wide: 562
        title: "// notifications"
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        keys: event => Notifs.key(event)
        Column {
            width: parent.width
            spacing: 12
            Row {
                spacing: 10
                Btn { k: root.k; text: "do not disturb: " + (Notifs.quiet ? "on" : "off"); on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                Btn { k: root.k; visible: Notifs.all.length > 0; text: `clear all ${Notifs.all.length}`; onClicked: Notifs.clear() }
            }
            Item {
                visible: !Notifs.all.length
                width: parent.width; height: 96
                Dash { k: root.k; width: parent.width }
                Mono { k: root.k; y: 22; text: "nothing needs you"; font { pixelSize: 18; bold: true } }
                Mono { k: root.k; y: 52; text: "what arrives is kept here until you clear it"; color: root.c.muted }
            }
            ListView {
                id: notes
                width: parent.width
                height: Math.min(contentHeight, 1140)
                visible: count
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                readonly property var all: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : []
                model: ScriptModel { values: notes.all }
                Connections { target: Notifs; function onChosenChanged() { if (Notifs.chosen) notes.positionViewAtIndex(notes.all.indexOf(Notifs.chosen), ListView.Contain) } }
                // The first of a program and a day has a heading.
                delegate: Column {
                    id: kept
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null
                    width: notes.width
                    Item {
                        visible: !!kept.group && (kept.group.first || kept.group.notes.length > 1)
                        width: 520; height: 34
                        Tag { k: root.k; visible: kept.group?.first ?? false; y: 4; text: (kept.group?.day ?? "").toLowerCase() }
                        Mono { k: root.k; visible: (kept.group?.notes.length ?? 0) > 1; anchors.right: parent.right; y: 6; text: (kept.group?.app ?? "").toLowerCase() + " · " + (kept.group?.notes.length ?? 0) + " notes"; color: root.c.muted; font.pixelSize: 14 }
                    }
                    Notice { k: root.k; note: kept.modelData; dated: true; chosen: Notifs.chosen === kept.modelData }
                }
            }
        }
    }
}
