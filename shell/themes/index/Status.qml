import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The right side of the bar: cells of one table row, with a hair between them. The song, what is worth a look, volume, network,
// VPN, tray, notes.
Row {
    id: root
    required property var s
    property var bar: null
    property int level: 0           // 0 to 3: how much of it has to give way
    readonly property alias tip: tip
    readonly property color hair: Qt.alpha(s.fg, 0.16)
    // How wide it gets at a level. The song has a sign before its title.
    function need(n) { return Marks.sum(root, "bare", song) + Marks.sum(root, "one", song) * (n ? 24 : 30) + (Marks.all.song.here ? Math.min(song.full, n ? 160 : 250) + (n ? 58 : 64) : 0) }

    // Something urgent is the other way round, new notes stand on the colour.
    component Cell: BarMark {
        id: cell
        property color ground: mark.hot ? root.s.fg : containsMouse ? root.hair : "transparent"
        readonly property bool turned_: mark.hot || what === "bell" && mark.value !== ""
        from: Qt.resolvedUrl("signs/")
        tip: root.tip
        gap: root.level ? 24 : 30
        pale: turned_ !== Look.light
        ink: turned_ ? root.s.bg : root.s.fg
        font { family: root.s.mono; pixelSize: 16 }
        onOpens: list => root.open(list, cell)
        Rectangle { z: -1; anchors.fill: parent; color: cell.ground }
        Rectangle { visible: !cell.turned_; width: 1; height: parent.height; color: root.hair }
    }
    // The power profiles have no list here: they stand in control.
    function open(name, item) { const list_ = ({ networks, vpn: off, devices, notes: list })[name]; if (!list_) Busy.toggle("config"); else if (list_.toggle(item) !== false && name === "vpn") Switches.question("vpn") }
    BarWord {
        id: tip
        bar: root.bar; reach: 52
        look: Rectangle {
            property alias text: word.text
            width: word.implicitWidth + 26; height: 32
            color: root.s.fg
            Mono { id: word; s: root.s; anchors.centerIn: parent; color: root.s.bg; font.pixelSize: 15 }
        }
    }

    Cell { id: song; what: "song"; visible: mark.here && root.level < 3; most: root.level ? 160 : 250; opacity: mark.off ? 0.5 : 1; paint: root.s.accText; spacing: 9; font.pixelSize: 15 }
    Repeater { model: Marks.names.slice(1); Cell { required property string modelData; what: modelData } }
    Item {
        readonly property real bare: tray.bare - 16
        readonly property int one: 1
        visible: tray.many > 0
        width: tray.width + 14; height: parent.height
        Rectangle { width: 1; height: parent.height; color: root.hair }
        BarTray { id: tray; x: 7; side: 30; ink: root.s.fg; lit: root.s.acc; tip: root.tip; onAsks: (item, sign) => trayMenu.ask(item, sign) }
    }
    Cell { id: bell; what: "bell"; ground: mark.value ? root.s.accText : containsMouse ? root.hair : "transparent"; font.bold: mark.value !== "" }
    Rectangle { width: 1; height: parent.height; color: root.hair }

    Connections {
        target: Hyprland
        enabled: !!root.bar
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }
    // The networks are searched for only while they are open.
    Popout {
        id: networks
        s: root.s
        bar: root.bar
        wide: 520
        crumbs: [Quickshell.env("USER"), "network"]
        onVisibleChanged: if (visible) list_.setSource("Networks.qml", { s: root.s, width: 472 }); else { list_.source = ""; Switches.ask = "" }
        Item {
            width: parent.width; height: Math.max(list_.height + 24, Switches.ask ? 460 : 0)
            Loader { id: list_; x: 22; y: 16 }
            Ask { s: root.s; x: 22; y: 206; width: 472 }
        }
    }
    Popout {
        id: devices
        s: root.s
        bar: root.bar
        wide: 520
        crumbs: [Quickshell.env("USER"), "bluetooth"]
        onVisibleChanged: if (visible) found.setSource("Devices.qml", { s: root.s, width: 472 }); else found.source = ""
        Item { width: parent.width; height: found.height + 24; Loader { id: found; x: 22; y: 16 } }
    }
    Popout {
        id: off
        s: root.s
        bar: root.bar
        wide: 520
        crumbs: [Quickshell.env("USER"), "vpn"]
        onVisibleChanged: if (!visible) Switches.ask = ""
        Connections { target: Switches; function onAskChanged() { if (!Switches.ask) off.visible = false } }
        Item {
            width: parent.width; height: 268
            Ask { s: root.s; x: 22; y: 18; width: 472 }
        }
    }
    Popout {
        id: trayMenu
        property var item: null
        s: root.s
        bar: root.bar
        crumbs: ["tray", item ? Apps.ofTray(item).name : ""]
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { s: root.s; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }
    Popout {
        id: list
        s: root.s
        bar: root.bar
        wide: 620
        crumbs: [Quickshell.env("USER"), "notes"]
        note: "super + a"
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        onKey: event => Notifs.key(event)
        Connections { target: Notifs; function onChosenChanged() { const i = notes.model.values.indexOf(Notifs.chosen); if (i >= 0) notes.positionViewAtIndex(i, ListView.Contain) } }
        Column {
            width: parent.width
            Item {
                width: parent.width; height: 62
                Section { x: 18; y: 22; width: parent.width - 36 - buttons.width - 16; s: root.s; title: "notes"; lit: Notifs.all.length > 0; count: Notifs.all.length ? Notifs.all.length + " kept" : "none" }
                Row {
                    id: buttons
                    anchors { right: parent.right; rightMargin: 18 }
                    y: 18
                    spacing: 10
                    Pill { s: root.s; text: Notifs.quiet ? "quiet: on" : "quiet: off"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                    Pill { s: root.s; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
                }
            }
            Column {
                visible: !Notifs.all.length
                width: parent.width
                topPadding: 14; bottomPadding: 34
                Serif { width: parent.width; horizontalAlignment: Text.AlignHCenter; s: root.s; font.pixelSize: 27; text: "no notes." }
                Mono { width: parent.width; topPadding: 6; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: "what programs say is kept here until you clear it" }
            }
            ListView {
                id: notes
                x: 18
                width: parent.width - 36
                height: Math.min(contentHeight + 12, 1100)
                visible: Notifs.all.length > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                // The first of a program has its name over it, and the day where a new one begins.
                delegate: Column {
                    id: entry
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes.includes(modelData)) ?? null
                    readonly property bool head: group?.notes[0] === modelData
                    width: notes.width
                    Serif { visible: entry.head && entry.group.first; topPadding: 6; bottomPadding: 6; s: root.s; font.pixelSize: 27; text: entry.group?.day.toLowerCase() ?? "" }
                    Item {
                        visible: entry.head
                        width: parent.width; height: 38
                        Tile { id: face; width: 26; height: 26; bare: true; s: root.s; app: entry.group?.who ?? ({ emblem: "", name: " " }) }
                        Mono { x: 36; height: 26; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: (entry.group?.app.toLowerCase() ?? "") + (entry.group?.notes.length > 1 ? " · " + entry.group.notes.length : "") }
                    }
                    Notice { width: parent.width; s: root.s; note: entry.modelData; dated: true }
                }
            }
        }
    }
}
