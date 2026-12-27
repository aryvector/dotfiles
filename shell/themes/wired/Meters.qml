import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The instruments, hung on the wire: the song in its box, what does not stay, volume, network, VPN, the tray and what is new.
Row {
    id: root
    required property var t
    required property var c
    required property var bar       // the window it stands in
    property int level: 0           // 0 to 3: how much of it has to give way
    readonly property alias tip: tip
    readonly property real after: song.visible ? width - song.width : width
    // How wide it gets at a level. The song has a sign before its title.
    function need(n) { return Marks.sum(root, "bare", song) + Marks.sum(root, "one", song) * (n ? 16 : 22) + (Marks.all.song.here ? Math.min(song.full, n ? 160 : 320) + 56 + (n ? 16 : 22) : 0) + birds.more }

    // Each hangs on a short line. What wants something now stands on red.
    component Cell: BarMark {
        id: cell
        from: Qt.resolvedUrl("signs/")
        tip: root.tip
        down: 9
        gap: root.level ? 16 : 22
        pad: mark.hot ? 6 : 0
        pale: mark.hot !== Look.light
        ink: mark.hot ? root.c.bg : root.c.fg
        font { family: root.t.fonts.display; pixelSize: 20 }
        onOpens: list => root.open(list, cell)
        Rectangle { z: -1; visible: cell.mark.hot || cell.containsMouse; x: cell.mark.hot || cell.what === "song" ? cell.gap / 2 : 1; y: 26; width: parent.width - 2 * x; height: 30; color: cell.mark.hot ? root.c.rec : root.c.ghost }
        Rectangle { z: -1; visible: cell.what !== "song" && !birds.visible_(cell); x: cell.gap / 2 + cell.pad + 11; y: 18; width: 2; height: 8; color: cell.mark.hot ? root.c.rec : root.c.acc }
    }
    // The networks, the devices and the profiles have a list each. A click on the VPN never switches it off: it asks.
    function open(name, item) { if (({ networks, vpn: off, devices, profiles, notes: list })[name].toggle(item) !== false && name === "vpn") Switches.question("vpn") }
    BarWord {
        id: tip
        bar: root.bar; reach: 64
        look: Rectangle {
            property alias text: word.text
            width: Math.ceil(word.implicitWidth) + 26; height: 34
            color: root.c.acc
            Dot { id: word; t: root.t; x: 13; height: parent.height; verticalAlignment: Text.AlignVCenter; renderType: Text.QtRendering; color: root.c.onAcc; font.pixelSize: 18 }
        }
    }

    Cell {
        id: song
        what: "song"
        visible: mark.here && root.level < 3
        pad: 12
        most: root.level ? 160 : 320
        opacity: mark.off ? 0.6 : 1
        font.pixelSize: 18
        Rectangle { z: -1; x: song.gap / 2; y: 25; width: parent.width - 2 * x; height: 32; color: "transparent"; border { width: 2; color: root.c.acc } }
        Repeater { model: 2; Rectangle { required property int index; x: index ? song.width - song.gap / 2 - 18 : song.gap / 2 + 16; y: 19; width: 2; height: 6; color: root.c.acc } }
    }
    Repeater { model: Marks.names.slice(1); Cell { required property string modelData; what: modelData; act: modelData === "timer" ? () => { Busy.toggle("config"); return true } : null } }
    BarTray { y: 18; height: root.height - 18; ink: root.c.fg; lit: root.c.acc; tip: root.tip; onAsks: (item, sign) => trayMenu.ask(item, sign) }
    // A bird sits on the wire for every new note, three at most.
    Cell {
        id: bell
        what: "bell"
        gap: (root.level ? 16 : 22) + birds.more
        paint: birds.many ? root.c.acc : "transparent"
        ink: birds.many ? root.c.acc : root.c.fg
        Row {
            id: birds
            readonly property int many: bell.mark.value === "" ? 0 : Math.min(3, Notifs.unread)
            readonly property real more: Math.max(0, many * 27 - 36)
            function visible_(cell) { return many > 0 && cell === bell }
            x: Math.round((bell.width - width) / 2); y: -5
            spacing: 3
            Repeater { model: birds.many; BarSign { required property int index; from: bell.from; name: "bird" + (index % 2 + 1) } }
        }
    }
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
        t: root.t; c: root.c
        bar: root.bar
        wide: 480
        onVisibleChanged: if (visible && what) list_.setSource(what + ".qml", { t: root.t, c: root.c, width: 436 }); else { list_.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(list_.height + 32, Switches.ask ? what ? 430 : 260 : 0)
            Loader { id: list_; x: 20; y: 16 }
            Ask { t: root.t; c: root.c; x: 20; y: lists.what ? 180 : 20; width: 420 }
        }
    }
    Lists { id: networks; what: "Networks" }
    Lists { id: off }
    Lists { id: devices; what: "Devices" }
    Lists { id: profiles; what: "Profiles" }

    Popout {
        id: trayMenu
        property var item: null
        t: root.t; c: root.c
        bar: root.bar
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { t: root.t; c: root.c; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }

    Popout {
        id: list
        t: root.t; c: root.c
        bar: root.bar
        wide: 600
        keys: event => Notifs.key(event)
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); if (!visible) Notifs.readAll() }
        Loader { width: parent.width; active: list.visible; sourceComponent: Messages { t: root.t; c: root.c; most: Math.min(1100, (list.screen?.height ?? 1440) / list.unit - 180) } }
    }
}
