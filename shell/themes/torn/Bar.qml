import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// One row on the lower edge, where a tape keeps its noise. An empty screen has no bar: the picture says the same things.
// It comes when the pointer goes down there, and while the screen is recorded. The upper 6 of its 64 lie over the gap below the windows.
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

    // Quickshell asks for the state of a window only when it opens.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "changefloatingmode" || event.name === "pin") Hyprland.refreshToplevels();
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.screenName === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    // What gives way when all of it does not fit: 1, the song and the signs get narrower; 2, the workspace has no name; 3, the
    // song is not there. The title takes what is left. Only widths that the answer does not change.
    readonly property int level: bar ? [0, 1, 2].find(n => spaces.x + Marks.sum(spaces, "bare") + (n > 1 ? 0 : Math.min(n ? 130 : 210, Marks.sum(spaces, "full"))) + 280 + right.need(n) + time.width <= width) ?? 3 : 0
    // The networks, the devices and the profiles have a list each. A click on the VPN never switches it off: it asks.
    function open(name, item) { if (({ networks, vpn: off, devices, profiles, notes: list })[name].toggle(item) !== false && name === "vpn") Switches.question("vpn") }

    component Word: Dot { t: root.t; height: 58; color: root.c.onTape }
    // A scrap that was torn off by hand.
    component Scrap: Shape {
        id: scrap
        property color color
        readonly property real w: width
        readonly property real h: height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"; fillColor: scrap.color
            PathPolyline { path: [[3, 0], [.34 * scrap.w, 3], [.7 * scrap.w, 0], [scrap.w, 2], [scrap.w - 5, .28 * scrap.h], [scrap.w, .47 * scrap.h], [scrap.w - 6, .7 * scrap.h], [scrap.w - 1, scrap.h], [.6 * scrap.w, scrap.h - 3], [.27 * scrap.w, scrap.h], [0, scrap.h - 2], [5, .72 * scrap.h], [0, .5 * scrap.h], [6, .24 * scrap.h], [3, 0]].map(p => Qt.point(p[0], p[1])) }
        }
    }
    // A piece of red card at an end of the row. Where it was torn, the white of the paper shows. `edge`: its x at eight heights.
    component Card: Shape {
        id: card
        property bool first: false           // torn at its right side
        function shape(edge, more) {
            const at = first ? width + more - 30 : -more, points = edge.map((x, i) => Qt.point(at + x, 58 * [0, .14, .29, .42, .57, .71, .86, 1][i]));
            return [Qt.point(first ? 0 : width, 0), ...points, Qt.point(first ? 0 : width, 58)];
        }
        height: 58
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: "#ffffff"; PathPolyline { path: card.shape(card.first ? [30, 24, 27, 18, 20, 10, 15, 4] : [28, 20, 24, 11, 17, 5, 11, 0], card.first ? 5 : 6) } }
        ShapePath { strokeColor: "transparent"; fillColor: root.t.dark.chunk; PathPolyline { path: card.shape(card.first ? [30, 21, 26, 13, 19, 6, 13, 2] : [30, 19, 26, 12, 20, 7, 14, 0], 0) } }
    }
    // On a scrap: red when it wants something now, the plate of light for new notes.
    component Cell: BarMark {
        id: cell
        readonly property bool news: what === "bell" && mark.value !== ""
        readonly property bool turned_: news || mark.hot
        from: Qt.resolvedUrl("signs/")
        tip: word_
        gap: root.level ? 16 : 23
        pad: turned_ ? 14 : 0
        pale: turned_ !== root.light
        ink: pale ? "#0a0a0b" : "#ffffff"
        font { family: root.t.fonts.display; pixelSize: 24 }
        onOpens: list => root.open(list, cell)
        Scrap {
            z: -1
            visible: cell.turned_ || cell.containsMouse
            x: cell.turned_ ? cell.gap / 2 : 1; y: 5; width: parent.width - 2 * x; height: 48
            color: cell.mark.hot ? root.c.hot : cell.news ? root.c.plate : Qt.alpha(root.c.onTape, 0.14)
        }
    }
    BarWord {
        id: word_
        bar: root.bar; above: true; reach: 62
        look: Item {
            property alias text: says.text
            width: says.implicitWidth + 34; height: 38
            Scrap { anchors.fill: parent; color: root.c.plate }
            Dot { id: says; t: root.t; anchors.centerIn: parent; color: root.c.onPlate }
        }
    }

    Item {
        visible: !root.away
        y: 6
        width: parent.width; height: 58
        Rectangle { y: -6; width: parent.width; height: 6; color: root.light ? root.c.tape : "#010101" }
        Rip { t: root.t; dark: root.light; y: -6; width: parent.width; from: 200; row: 4 }
        Slab { t: root.t; c: root.c; anchors.fill: parent }

        Card {
            id: brand
            first: true
            width: name.width + 62
            Dot {
                id: name
                t: root.t
                x: 22; height: 58
                elide: Text.ElideNone
                textFormat: Text.StyledText
                text: `${Quickshell.env("USER")}<font color="${root.t.dark.acid}">/</font>index<font color="${root.t.dark.acid}">_</font>`
                color: "#ffffff"
            }
            TapHandler { onTapped: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }
        // Yours was torn out of the row and lies on it again.
        Row {
            id: spaces
            x: brand.width + 14
            height: 58
            Repeater {
                model: Windows.teams
                Item {
                    id: space
                    required property var modelData
                    required property int index
                    readonly property bool on: index === Windows.currentOn(root.screenName)
                    readonly property color ink: on ? root.c.onPlate : modelData.windows.length ? root.c.onTape : root.c.faint
                    readonly property bool lone: modelData.id < 0 && called.visible        // a named one needs no letter beside its name
                    readonly property real bare: Math.max(40, digit.implicitWidth + (on ? 40 : 18))
                    readonly property real full: on && called.text ? Math.min(200, called.implicitWidth) + 10 : 0
                    width: bare + (called.visible ? called.width + 10 - (lone ? digit.implicitWidth + 10 : 0) : 0); height: 58
                    Scrap { visible: space.on; x: 6; y: 9; width: parent.width - 1; height: 48; color: root.c.hot }
                    Scrap { visible: space.on || over.containsMouse; y: 5; width: parent.width; height: 48; color: space.on ? root.c.plate : Qt.alpha(root.c.onTape, 0.14) }
                    Dot { id: digit; t: root.t; visible: !space.lone; x: called.visible ? 20 : (parent.width - width) / 2; height: 58; text: space.modelData.mark; color: space.ink; font.pixelSize: 32 }
                    Dot { id: called; t: root.t; visible: space.on && text && root.level < 2; x: space.lone ? 20 : 30 + digit.implicitWidth; width: Math.min(root.level ? 120 : 200, implicitWidth); height: 58; maximumLineCount: 1; text: Windows.called(space.modelData).replace(/^\d+ ?/, ""); color: space.ink }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Windows.enter(space.modelData) }
                }
            }
        }
        Row {
            id: titled
            readonly property real room: right.x - x - 26
            x: spaces.x + spaces.width + 24
            height: 58
            visible: !!root.front && room > 90
            spacing: 10
            TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: Windows.close(root.front) }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.ask(titled, root.front) }
            Emblem { t: root.t; w: root.front; width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter; on: root.light }
            Word { id: app; text: root.front ? Apps.of(root.front).name : ""; width: Math.min(implicitWidth, 260, titled.room - 38) }
            Word { visible: text && width > 40; text: root.front ? Apps.title(root.front) : ""; color: root.c.grey; maximumLineCount: 1; width: Math.min(implicitWidth, titled.room - 48 - app.width) }
        }

        Row {
            id: right
            function need(n) { return Marks.sum(right, "bare", song) + Marks.sum(right, "one", song) * (n ? 16 : 23) + (Marks.all.song.here ? Math.min(song.full, n ? 210 : 330) + 32 + (n ? 16 : 23) : 0) }
            anchors { right: time.left; rightMargin: 6 }
            height: 58
            Cell { id: song; what: "song"; visible: mark.here && root.level < 3; most: root.level ? 210 : 330; opacity: mark.off ? 0.6 : 1 }
            Repeater { model: Marks.names.slice(1); Cell { required property string modelData; what: modelData; act: modelData === "timer" ? event => event.button === Qt.RightButton && (Pomodoro.reset(), true) : null } }
            BarTray { ink: root.c.onTape; lit: root.c.hot; tip: word_; onAsks: (item, sign) => trayMenu.ask(item, sign) }
            Cell { id: bell; what: "bell" }
        }
        Card {
            id: time
            anchors.right: parent.right
            width: digits.x + digits.implicitWidth + 22
            Dot { id: day; t: root.t; x: 48; height: 58; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: "#ffffff" }
            MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
            // The way to config stands right before the time, whatever comes and goes on the left.
            BarMark { id: gear; what: "settings"; x: day.x + day.implicitWidth; from: Qt.resolvedUrl("signs/"); pale: false; tip: word_; gap: 30 }
            Dot { id: digits; t: root.t; x: gear.x + gear.width; height: 58; text: Settings.time(clock.date); color: "#ffffff"; cast: 3; cut: "#0a0a0b"; font.pixelSize: 40 }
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
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
        Loader {
            id: entries
            width: parent.width
            property var menu: trayMenu.item?.menu ?? null
            // The rows of the main menu's own tray menu, in the colours of this theme.
            onMenuChanged: if (menu) setSource("../menu/TrayMenu.qml", { t: { now: Object.assign({}, root.c, { fg: root.c.onTape, muted: root.c.grey, acc: root.c.plate, black: root.c.onPlate, line: root.c.rim }), fonts: root.t.fonts }, menu }); else source = ""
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
