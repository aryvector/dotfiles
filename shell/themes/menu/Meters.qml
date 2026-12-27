import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The right side of the bar: the song, volume, network, VPN, tray, bell.
Row {
    id: root
    required property var t
    required property var bar       // the window it stands in
    property int level: 0           // 0 to 3: how much of it has to give way
    readonly property var c: t.now
    // How wide it gets at a level. The song has a sign and a slab around its title.
    function need(n) { return Marks.sum(root, "bare", song) + Marks.sum(root, "one", song) * (n ? 16 : 22) + (Marks.all.song.here ? Math.min(song.full, n ? 160 : 290) + (n ? 96 : 102) : 0) }
    readonly property alias tip: tip
    height: 53

    // Something urgent stands on a red slab, new notes on one of paper.
    component Cell: BarMark {
        id: cell
        property color slab: mark.hot ? root.c.alarm : "transparent"
        from: Qt.resolvedUrl("signs/")
        tip: root.tip
        gap: root.level ? 16 : 22
        pad: slab.a ? 18 : 0
        pale: slab.a ? slab.hslLightness > 0.5 || mark.hot : Look.light
        ink: mark.hot ? root.c.black : root.c.fg
        lit: slab.a ? "transparent" : Look.light ? root.c.deep : root.c.acc
        lean: 0.2126
        font { family: root.t.fonts.display; pixelSize: 22 }
        onOpens: list => root.open(list, cell)
        Slant { z: -1; visible: cell.slab.a > 0; x: cell.gap / 2; width: cell.bare; height: parent.height; Rectangle { anchors.fill: parent; antialiasing: true; color: cell.slab } }
    }
    function open(name, item) { if (({ networks, vpn: off, devices, profiles, notes: list })[name].toggle(item) !== false && name === "vpn") Switches.question("vpn") }
    BarWord {
        id: tip
        bar: root.bar; reach: 61
        look: Slant {
            property alias text: word.text
            width: word.implicitWidth + 40; height: 31
            Rectangle { anchors { fill: parent; leftMargin: 7; rightMargin: 7 } antialiasing: true; color: root.c.fg }
            Text { id: word; anchors.centerIn: parent; textFormat: Text.PlainText; color: root.c.bg; font { family: root.t.fonts.mono; pixelSize: 15; bold: true } }
        }
    }

    Cell {
        id: song
        what: "song"
        visible: mark.here && root.level < 3
        slab: root.c.deep; pad: 24; pale: false; ink: "#ffffff"
        most: root.level ? 160 : 290
        lean: 0
        opacity: mark.off ? 0.55 : 1
        font { family: root.t.fonts.mono; pixelSize: 15; bold: true }
    }
    Repeater { model: Marks.names.slice(1); Cell { required property string modelData; what: modelData } }
    BarTray { side: 30; ink: root.c.fg; lit: root.c.acc; tip: root.tip; onAsks: (item, sign) => trayMenu.ask(item, sign) }
    Cell { id: bell; what: "bell"; slab: mark.value ? root.c.fg : "transparent"; ink: mark.value ? root.c.bg : root.c.fg }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }

    // Lists that are only there while they are open: they search for networks and devices.
    component Lists: Popout {
        id: lists
        property string what
        t: root.t
        bar: root.bar
        wide: 480
        onVisibleChanged: if (visible && what) list_.setSource(what + ".qml", { t: root.t, width: 418 }); else { list_.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(list_.height + 24, Switches.ask ? what ? 460 : 250 : 0)
            Loader { id: list_; x: 28; y: 14 }
            Ask { t: root.t; x: 34; y: lists.what ? 226 : 14; width: 400; small: true }
        }
    }
    Lists { id: networks; what: "Networks"; title: "network" }
    Lists { id: off; title: "vpn" }
    Lists { id: devices; what: "Devices"; title: "bluetooth" }
    Lists { id: profiles; what: "Profiles"; title: "power profile" }

    Popout {
        id: trayMenu
        property var item: null
        t: root.t
        bar: root.bar
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { t: root.t; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 640
        onKey: event => Notifs.key(event)
        Connections { target: Notifs; function onChosenChanged() { const i = notes.model.values.indexOf(Notifs.chosen); if (i >= 0) notes.positionViewAtIndex(i, ListView.Contain) } }
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            Item {
                width: parent.width
                height: 40
                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "// notifications · " + (Notifs.all.length || "none")
                    color: root.c.muted
                    font { family: root.t.fonts.mono; pixelSize: 14; letterSpacing: 1.1 }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Chip {
                        t: root.t
                        key: Notifs.quiet ? "quiet: on" : "quiet: off"
                        fill: Notifs.quiet ? root.c.acc : root.c.fg
                        button: true
                        onClicked: Notifs.toggleQuiet()
                    }
                    Chip {
                        t: root.t
                        visible: Notifs.all.length > 0
                        key: "clear all"
                        button: true
                        onClicked: Notifs.clear()
                    }
                }
            }
            Item {
                width: parent.width
                height: notes.height
                clip: true
                ListView {
                    id: notes
                    x: 62               // room for the lean of an open one
                    width: 520
                    height: Math.min(contentHeight, 1100)
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                    // The first of a program has its name over it, and the day where a new one begins.
                    delegate: Column {
                        id: entry
                        required property var modelData
                        readonly property var group: Notifs.groups.find(group => group.notes.includes(modelData)) ?? null
                        readonly property bool head: group?.notes[0] === modelData
                        width: notes.width
                        Display { visible: entry.head && !!entry.group?.first; t: root.t; height: 44; verticalAlignment: Text.AlignVCenter; text: entry.group?.day ?? ""; color: root.c.fg; font.pixelSize: 32 }
                        Item {
                            visible: entry.head
                            width: parent.width; height: 48
                            Emblem { id: face; y: 8; t: root.t; app: entry.group?.who ?? ({ emblem: "", name: " " }) }
                            Display { x: 44; y: 12; t: root.t; text: (entry.group?.app ?? "") + (entry.group?.notes.length > 1 ? " · " + entry.group.notes.length : ""); color: root.c.fg; font.pixelSize: 24 }
                        }
                        Notice { t: root.t; note: entry.modelData; dated: true }
                    }
                }
            }
        }
    }
}
