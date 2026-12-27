import QtQuick
import Quickshell
import Quickshell.Hyprland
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

    // What gives way when all of it does not fit: the map of the other workspaces and the song get smaller step by step, at last
    // the song is not there. The window in front takes what is left. Only widths that the answer does not change.
    readonly property int level: bar ? [0, 1, 2].find(n => mini.x + mini.need(n) + [520, 420, 360][n] + right.need(n) + end.width <= width) ?? 3 : 0
    function open(name, item) { if (name === "notes") list.toggle(item); else Busy.toggle("config") }
    Word { id: tip_; k: root.k; bar: root.bar; reach: 58 }

    // The scale at the lower edge.
    Image { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 7; fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft; source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='16' height='7'><rect width='2' height='7' fill='%23${String(root.c.edge).slice(-6)}'/></svg>` }

    Mono {
        id: name
        k: root.k
        x: 24
        height: 62; verticalAlignment: Text.AlignVCenter
        elide: Text.ElideNone
        text: Quickshell.env("USER") + `<font color="${root.c.accText}">/</font>index<font color="${root.c.accText}">_</font>`
        textFormat: Text.StyledText
        font.pixelSize: 22
        MouseArea { anchors { fill: parent; leftMargin: -24; rightMargin: -12 } onClicked: Hyprland.dispatch(`hl.dsp.event("aryshell command")`) }
    }
    Mini { id: mini; x: name.width + 52; height: 62; k: root.k; level: root.level; current: Windows.currentOn(root.bar?.screen?.name); front: root.front; onEnter: team => root.enter(team); onOffer: (w, item) => root.offer(w, item) }

    // The window in front has the lock. A window of the map tells its name here while the pointer is on it.
    Item {
        id: lock
        readonly property var w: mini.pointed ?? root.front
        readonly property real room: Math.min(root.level ? 900 : 1100, right.x - 24 - x)
        x: mini.x + mini.width + 18; y: 11
        width: Math.min(room, 44 + (w ? 35 : 0) + app.implicitWidth + 12 + title.implicitWidth); height: 40
        visible: room > 140
        Bracket { anchors.fill: parent; ink: root.c.acc; arm: 14; thick: 2 }
        TraySign { id: sign; visible: !!lock.w; x: 19; anchors.verticalCenter: parent.verticalCenter; app: Apps.of(lock.w); ink: root.c.fg }
        Mono { id: app; k: root.k; x: lock.w ? 57 : 22; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, lock.width - x - 22); text: lock.w ? Apps.of(lock.w).name.toLowerCase() : "desktop"; font { pixelSize: 18; bold: true } }
        Mono {
            id: title
            k: root.k
            visible: width > 40
            x: app.x + app.width + 12
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, lock.width - x - 22)
            text: mini.pointed ? Apps.title(lock.w) : Command.open ? "launcher open · super+space" : lock.w ? Apps.title(lock.w) : "no window on this workspace"
            color: root.c.muted
            font.pixelSize: 16
        }
        MouseArea {
            anchors { fill: parent; topMargin: -11; bottomMargin: -11 }
            visible: !!root.front && !!root.bar
            acceptedButtons: Qt.RightButton | Qt.MiddleButton
            onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.front) : root.offer(root.front, lock)
        }
    }

    // What the machine is doing for you. What it needs for that stands in the line at the bottom.
    component Readout: Cell { id: readout; k: root.k; tip: tip_; gap: root.level ? 18 : 26; onOpens: list => root.open(list, readout) }
    Row {
        id: right
        function need(n) { return Marks.sum(right, "bare", song) + Marks.sum(right, "one", song) * (n ? 18 : 26) + (Marks.all.song.here && !song.told ? Math.min(song.full, n ? 160 : 330) + 36 + (n ? 18 : 26) : 0) }
        anchors.right: end.left
        height: 62
        visible: !!root.bar
        Readout {
            id: song
            // The desktop has a player of its own.
            readonly property bool told: Windows.bare.includes(root.bar?.screen?.name) && !Command.open && Look.shows("audio") && Themes.sourceOf("Desktop", Themes.now) === "deck"
            what: "song"
            visible: mark.here && !told && root.level < 3
            most: root.level ? 160 : 330
            spacing: 12
            opacity: mark.off ? 0.6 : 1
            font.bold: false
        }
        Repeater {
            model: ["rec", "timer", "awake", "update"]
            Readout { required property string modelData; what: modelData; act: modelData === "awake" ? event => event.button === Qt.LeftButton && (Idle.setAwake(false), true) : null }
        }
        BarTray { side: 30; ink: root.c.fg; lit: root.c.warn; tip: tip_; onAsks: (item, sign) => trayMenu.ask(item, sign) }
        Readout {
            id: bell
            what: "bell"
            ink: Notifs.all.some(note => note.critical && !note.read) ? root.c.warn : root.c.accText
            font.pixelSize: 21
        }
    }
    Row {
        id: end
        anchors.right: parent.right
        height: 62
        Mono { k: root.k; height: 62; verticalAlignment: Text.AlignVCenter; leftPadding: 12; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.muted; font.pixelSize: 16; MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Busy.toggle("dashboard") } }
        // The sign for config stands at the time, so nothing that comes or goes in this row moves it.
        Readout { what: "settings"; visible: !!root.bar; gap: 32 }
        Mono { k: root.k; height: 62; verticalAlignment: Text.AlignVCenter; rightPadding: 24; text: Settings.time(clock.date); font { pixelSize: 34; weight: Font.ExtraBold; letterSpacing: -1 } MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Busy.toggle("dashboard") } }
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
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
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
