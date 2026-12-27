import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The right side of the running head: the song, what is worth a look, volume, network, VPN, tray, bell, date, the sign of config
// and time.
Row {
    id: root
    required property var s
    required property var t
    property var bar: null
    property int level: 0            // 0 to 3: how much of it has to give way
    readonly property alias tip: tip
    height: 60
    // How wide it gets at a level. The song has a sign before its title.
    function need(n) { return Marks.sum(root, "bare", song) + Marks.sum(root, "one", song) * (n ? 18 : 26) + (Marks.all.song.here ? Math.min(song.full, n ? 160 : 320) + (n ? 52 : 60) : 0) + hour.width + 12 }

    // Something urgent stands on a scrap of the other paper.
    component Cell: BarMark {
        id: cell
        readonly property bool scrap: mark.hot
        from: Qt.resolvedUrl("signs/")
        tip: root.tip
        size: 26
        gap: root.level ? 18 : 26
        pad: scrap ? 15 : 0
        pale: scrap !== Look.light
        ink: scrap ? root.s.bg : root.s.fg
        font { family: root.s.display; pixelSize: 18 }
        onOpens: list => root.open(list, cell)
        Poly { z: -1; visible: cell.scrap; x: cell.gap / 2; y: 11; width: cell.bare; height: 38; points: [[8, 0], [cell.bare, 4], [cell.bare - 7, 38], [0, 35]]; fill: root.s.fg }
    }
    // The power profiles have no list here: they stand in config.
    function open(name, item) { const list_ = ({ networks, vpn: off, devices, notes: list })[name]; if (!list_) Busy.toggle("config"); else if (list_.toggle(item) !== false && name === "vpn") Switches.question("vpn") }
    BarWord {
        id: tip
        bar: root.bar; reach: 62
        look: Rectangle {
            property alias text: word.text
            width: word.implicitWidth + 32; height: 36
            radius: 18
            color: root.s.paper
            border { width: 3; color: root.s.black }
            Mono { id: word; s: root.s; anchors.centerIn: parent; color: root.s.black; font { pixelSize: 15; bold: true } }
        }
    }

    Cell { id: song; what: "song"; visible: mark.here && root.level < 3 && !!root.bar; most: root.level ? 160 : 320; opacity: mark.off ? 0.5 : 1; font { family: root.s.mono; pixelSize: 17; bold: true } }
    Repeater { model: root.bar ? Marks.names.slice(1) : []; Cell { required property string modelData; what: modelData } }
    BarTray { visible: many > 0 && !!root.bar; side: 32; ink: root.s.fg; lit: root.s.acc; tip: root.tip; onAsks: (item, sign) => trayMenu.ask(item, sign) }
    // New notes burst.
    Cell {
        id: bell
        readonly property bool new_: mark.value !== ""
        what: "bell"
        visible: !!root.bar
        size: new_ ? 0 : 26; spacing: new_ ? 0 : 8; pad: new_ ? 20 : 0
        ink: new_ ? root.s.black : root.s.fg
        font.pixelSize: 24
        align: Text.AlignHCenter
        Poly {
            readonly property real far: 30 + 5 * Math.max(0, bell.mark.value.length - 1)
            z: -1
            visible: bell.new_
            x: bell.width / 2; y: 30
            points: Array.from({ length: 26 }, (_, i) => { const a = Math.PI * i / 13 - Math.PI / 2, r = far * (i % 2 ? 0.72 : i % 4 ? 0.92 : 1); return [r * Math.cos(a) * 1.12, r * Math.sin(a)] })
            fill: root.s.acc; stroke: root.s.black; thick: 2.5
        }
    }
    Hour { id: hour; anchors.verticalCenter: parent.verticalCenter; leftPadding: 12; s: root.s; button: !!root.bar; tip: root.bar ? root.tip : null }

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
        wide: 500
        title: "network"
        onVisibleChanged: if (visible) list_.setSource("Networks.qml", { s: root.s, width: 446 }); else { list_.source = ""; Switches.ask = "" }
        Item {
            width: parent.width; height: Math.max(list_.height + 18, Switches.ask ? 560 : 0)
            Loader { id: list_; x: 22 }
            Ask { s: root.s; x: 14; y: 290; width: 462; tip: Qt.point(231, -30) }
        }
    }
    Popout {
        id: devices
        s: root.s
        bar: root.bar
        wide: 500
        title: "bluetooth"
        onVisibleChanged: if (visible) found.setSource("Devices.qml", { s: root.s, width: 446 }); else found.source = ""
        Item { width: parent.width; height: found.height + 18; Loader { id: found; x: 22 } }
    }
    Popout {
        id: off
        s: root.s
        bar: root.bar
        wide: 500
        title: "vpn"
        onVisibleChanged: if (!visible) Switches.ask = ""
        Connections { target: Switches; function onAskChanged() { if (!Switches.ask) off.visible = false } }
        Item {
            width: parent.width; height: 296
            Ask { s: root.s; x: 14; y: 30; width: 462; tip: Qt.point(231, -30) }
        }
    }
    Popout {
        id: trayMenu
        property var item: null
        s: root.s
        bar: root.bar
        title: item ? Apps.ofTray(item).name : ""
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
        wide: 660
        title: "notifications · " + (Notifs.all.length || "none")
        onKey: event => Notifs.key(event)
        Connections { target: Notifs; function onChosenChanged() { const i = notes.model.values.indexOf(Notifs.chosen); if (i >= 0) notes.positionViewAtIndex(i, ListView.Contain) } }
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            Item {
                width: parent.width
                height: 48
                Row {
                    anchors { right: parent.right; rightMargin: 16 }
                    spacing: 10
                    Key { s: root.s; text: Notifs.quiet ? "quiet: on" : "quiet: off"; on: Notifs.quiet; button: true; onClicked: Notifs.toggleQuiet() }
                    Key { s: root.s; visible: Notifs.all.length > 0; text: "clear all"; button: true; onClicked: Notifs.clear() }
                }
            }
            Column {
                visible: !Notifs.all.length
                width: parent.width
                bottomPadding: 20
                Inked { anchors.horizontalCenter: parent.horizontalCenter; s: root.s; size: 84; edge: 3; fill: root.s.bg; ink: root.s.fg; text: "シーン" }
                Serif { width: parent.width; topPadding: 14; horizontalAlignment: Text.AlignHCenter; s: root.s; font.pixelSize: 24; text: "No notifications." }
            }
            ListView {
                id: notes
                x: 12
                width: parent.width - 24
                height: Math.min(contentHeight, 1100)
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
                    Dela { visible: entry.head && !!entry.group?.first; x: 10; topPadding: 6; bottomPadding: 4; s: root.s; font.pixelSize: 24; text: entry.group?.day.toLowerCase() ?? "" }
                    Item {
                        visible: entry.head
                        width: parent.width; height: 40
                        Sticker { x: 10; y: 4; width: 32; height: 32; s: root.s; app: entry.group?.who ?? ({ emblem: "", name: " " }) }
                        Mono { x: 52; height: 40; verticalAlignment: Text.AlignVCenter; s: root.s; font { pixelSize: 16; bold: true } text: "// " + (entry.group?.app.toLowerCase() ?? "") + (entry.group?.notes.length > 1 ? " · " + entry.group.notes.length : "") }
                    }
                    Notice { width: parent.width; s: root.s; note: entry.modelData; dated: true }
                }
            }
        }
    }
}
