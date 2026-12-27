import QtQuick
import Quickshell
import Quickshell.Hyprland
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
    readonly property bool card: Windows.bare.includes(screenName) && !Film.on && !hover.hovered && !trayMenu.visible && !list.visible && !offer.visible && !networks.visible && !devices.visible && !profiles.visible && !Busy.looking && Look.shows("hours")
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.frontOn(screenName)
    height: 44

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

    // Quickshell asks for the state of a window only when it opens.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "changefloatingmode" || event.name === "pin") Hyprland.refreshToplevels();
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.screenName === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    Hours { visible: root.card; t: root.t; c: root.c; width: parent.width }

    // Grey cells in a row, as the steps of a test card, from the dark of the line up to the white of the time.
    readonly property var steps: t.cells[light ? "light" : "dark"]
    // What gives way when all of it does not fit: 1, the song and the signs get narrower; 2, the workspace has no name; 3, the
    // song is not there. The title takes what is left. Only widths that the answer does not change.
    readonly property int level: bar ? [0, 1, 2].find(n => spaces.x + Marks.sum(spaces, "bare") + (n > 1 ? 0 : Marks.sum(spaces, "full")) + 360 + (Marks.all.song.here ? Math.min(song.full, n ? 160 : 320) + 32 + gap(n) + 14 : 0)
        + [urgent, usual, news].reduce((sum, cell) => sum + Marks.sum(cell.row, "bare") + Marks.sum(cell.row, "one") * gap(n) + 2 * cell.pad, 0) + end.width <= width) ?? 3 : 0
    function gap(n) { return n ? 16 : 22 }
    // The networks, the devices and the profiles have a list each. A click on the VPN never switches it off: it asks.
    function open(name, item) { if (({ networks, vpn: off, devices, profiles, notes: list })[name].toggle(item) !== false && name === "vpn") Switches.question("vpn") }

    component Cell: BarMark {
        id: cell
        readonly property bool gold: mark.hot
        property color ground: gold ? root.t.dark.gold : containsMouse ? Qt.alpha(root.c.fg, 0.14) : "transparent"
        from: Qt.resolvedUrl("signs/")
        tip: word_
        gap: root.gap(root.level)
        pad: gold ? 4 : 0
        pale: gold || root.light
        ink: pale ? "#0a0a08" : root.t.dark.slab
        font { family: root.t.fonts.display; pixelSize: 20; letterSpacing: 0.4 }
        onOpens: list => root.open(list, cell)
        Rectangle { z: -1; anchors.fill: parent; color: cell.ground }
    }
    component Step: Rectangle {
        readonly property alias row: inside
        property real pad: 6
        default property alias content: inside.data
        height: 42
        visible: inside.width > 0
        width: inside.width + 2 * pad
        Row { id: inside; x: parent.pad; height: 42 }
    }
    BarWord {
        id: word_
        bar: root.bar; above: true; reach: 48
        look: Rectangle {
            property alias text: says.text
            width: says.implicitWidth + 28; height: 36
            color: root.t.dark.slab
            Anton { id: says; t: root.t; anchors.centerIn: parent; color: root.t.dark.onSlab; font { pixelSize: 18; letterSpacing: 0.5 } }
        }
    }

    Rectangle {
        visible: !root.card
        y: 2
        width: parent.width; height: 42
        color: root.c.bg

        Mono {
            id: brand
            t: root.t
            x: 16; height: 42
            elide: Text.ElideNone
            textFormat: Text.StyledText
            text: `${Quickshell.env("USER")}<font color="${root.c.accText}">/</font>index<font color="${root.c.accText}">_</font>`
            color: root.c.fg; font.bold: true
            TapHandler { onTapped: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }
        // The more windows a workspace has, the lighter is its cell.
        Row {
            id: spaces
            x: brand.width + 34
            height: 42
            Repeater {
                model: Windows.teams
                Rectangle {
                    id: space
                    required property var modelData
                    required property int index
                    readonly property bool on: index === Windows.currentOn(root.screenName)
                    readonly property var step: root.steps.many[Math.min(4, modelData.windows.length)]
                    readonly property bool lone: modelData.id < 0 && called.visible        // a named one needs no letter beside its name
                    readonly property real bare: Math.max(38, digit.implicitWidth + (on ? 32 : 20))
                    readonly property real full: on && called.text ? Math.min(190, called.implicitWidth) + 8 : 0
                    width: bare + (called.visible ? full - (lone ? digit.implicitWidth + 8 : 0) : 0); height: 42
                    color: on ? root.c.acc : step[0]
                    Rectangle { anchors.fill: parent; visible: over.containsMouse && !space.on; color: Qt.alpha(root.c.fg, 0.14) }
                    Anton { id: digit; t: root.t; visible: !space.lone; x: called.visible ? 16 : (parent.width - width) / 2; anchors.verticalCenter: parent.verticalCenter; text: space.modelData.mark; color: space.on ? "#0a0a08" : space.step[1]; font.pixelSize: 21 }
                    Anton {
                        id: called
                        t: root.t
                        visible: space.on && text && root.level < 2
                        x: space.lone ? 16 : 24 + digit.implicitWidth
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(190, implicitWidth)
                        text: Windows.called(space.modelData).replace(/^\d+ ?/, "")
                        color: "#0a0a08"
                        font { pixelSize: 21; letterSpacing: 0.5; capitalization: Font.AllUppercase }
                    }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Windows.enter(space.modelData) }
                }
            }
        }
        Row {
            id: titled
            readonly property real room: right.x - x - 26
            x: spaces.x + spaces.width + 22
            height: 42
            visible: (!!root.front || Command.open) && room > 60
            spacing: 10
            TapHandler { enabled: !Command.open; acceptedButtons: Qt.MiddleButton; onTapped: Windows.close(root.front) }
            TapHandler { enabled: !Command.open; acceptedButtons: Qt.RightButton; onTapped: root.ask(titled, root.front) }
            Anton { id: app; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 240, titled.room); text: Command.open ? "command" : root.front ? Apps.of(root.front).name : ""; color: root.c.fg; font { pixelSize: 21; letterSpacing: 0.6; capitalization: Font.AllUppercase } }
            Mono { t: root.t; height: 42; visible: text && width > 30; text: Command.open || !root.front ? "" : Apps.title(root.front); width: Math.min(implicitWidth, titled.room - app.width - 10); color: root.c.muted; font.pixelSize: 15 }
        }

        Row {
            id: right
            anchors.right: parent.right
            height: 42
            Cell {
                id: song
                what: "song"
                visible: mark.here && root.level < 3
                pad: 7
                most: root.level ? 160 : 320
                opacity: mark.off ? 0.6 : 1
                font { family: root.t.fonts.mono; pixelSize: 15; bold: true; letterSpacing: 0 }
            }
            // First what does not stay: when it comes, nothing beside it moves.
            Step {
                id: urgent
                color: root.steps.row[0]; pad: 0
                Repeater { model: Marks.names.slice(1, 7); Cell { required property string modelData; what: modelData; act: modelData === "timer" ? event => event.button === Qt.RightButton && (Pomodoro.reset(), true) : null } }
            }
            Step {
                id: usual
                color: root.steps.row[1]
                Repeater { model: Marks.names.slice(7); Cell { required property string modelData; what: modelData } }
                BarTray { ink: root.light ? "#0a0a08" : root.t.dark.slab; lit: root.c.accText; tip: word_; side: 30; onAsks: (item, sign) => trayMenu.ask(item, sign) }
            }
            Step {
                id: news
                color: root.steps.row[2]; pad: 0
                Cell { id: bell; readonly property bool lit: mark.value !== ""; what: "bell"; pad: 7; pale: lit || root.light; ground: lit ? root.c.acc : containsMouse ? Qt.alpha(root.c.fg, 0.14) : "transparent" }
            }
            Row {
                id: end
                height: 42
                Rectangle {
                    width: day.implicitWidth + 36; height: 42
                    color: root.steps.row[3]
                    Mono { id: day; t: root.t; x: 18; height: 42; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.light ? "#ffffff" : "#0a0a08"; font { pixelSize: 15; bold: true } }
                    MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
                }
                // The way to config stands right before the time, whatever comes and goes on the left.
                Rectangle {
                    width: 60; height: 42
                    color: root.steps.row[4]
                    BarMark { what: "settings"; from: Qt.resolvedUrl("signs/"); pale: !root.light; tip: word_; gap: 36 }
                }
                Rectangle {
                    width: hour.implicitWidth + 36; height: 42
                    color: root.steps.row[5]
                    Anton { id: hour; t: root.t; anchors.centerIn: parent; text: Settings.time(clock.date); color: root.light ? "#ffffff" : "#0a0a08"; font { pixelSize: 32; letterSpacing: 0.5 } }
                    MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
                }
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
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
        Loader {
            id: entries
            width: parent.width
            property var menu: trayMenu.item?.menu ?? null
            // The rows of the main menu's own tray menu, in the colours of this theme.
            onMenuChanged: if (menu) setSource("../menu/TrayMenu.qml", { t: { now: Object.assign({ black: root.t.dark.onSlab }, root.c), fonts: root.t.fonts }, menu }); else source = ""
            onLoaded: item.done.connect(() => trayMenu.visible = false)
        }
    }
    Popout {
        id: offer
        property var w: null
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        wide: 340
        name: w ? Apps.of(w).name : ""
        Column {
            width: parent.width
            Repeater {
                model: Windows.choices(offer.w)
                Pick { required property var modelData; t: Object.assign({}, root.t, { dark: root.c }); text: modelData.name; onClicked: { const run = modelData.run; offer.visible = false; run() } }
            }
        }
    }
    Popout {
        id: list
        t: root.t; c: root.c; light: root.light
        bar: root.bar
        wide: 560
        mark: Notifs.all.length || "0"
        name: "notifications"
        onPressed: event => Notifs.key(event)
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
            Mono { t: root.t; visible: !Notifs.all.length; x: 14; height: 60; text: "nothing here: a note you click stays until you clear it"; color: root.c.muted }
            ListView {
                id: notes
                x: 17; width: 520
                height: Math.min(contentHeight, 1080)
                topMargin: 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // The notes themselves, group after group, so that one stays the same thing when another comes.
                model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                delegate: Column {
                    id: entry
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null      // it begins one
                    Mono { visible: !!entry.group?.first; t: root.t; height: 40; text: entry.group ? "// " + entry.group.day.toLowerCase() : ""; color: root.c.muted }
                    Notice { t: root.t; c: root.c; light: root.light; note: entry.modelData; dated: true; leads: !!entry.group; many: entry.group?.notes.length ?? 0 }
                }
                Connections { target: Notifs; function onChosenChanged() { const at = notes.model.values.indexOf(Notifs.chosen); if (at >= 0) notes.positionViewAtIndex(at, ListView.Contain) } }
            }
        }
    }
}
