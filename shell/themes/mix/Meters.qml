import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The right side of the bar: what is worth a look, the volume in hearts, network, VPN, the tray, what is new and the settings.
Row {
    id: root
    required property var t
    required property var c
    required property var bar       // the window it stands in
    readonly property alias tip: tip

    // Something urgent stands on a lit plate.
    component Cell: BarMark {
        id: cell
        from: Qt.resolvedUrl("signs/")
        tip: root.tip
        gap: 20
        pad: mark.hot ? 8 : 0
        pale: mark.hot
        opacity: mark.off ? 0.6 : 1
        ink: mark.hot ? root.c.ink : root.c.fg
        font { family: root.t.fonts.mono; pixelSize: 22; hintingPreference: Font.PreferNoHinting }
        onOpens: list => root.open(list, cell)
        Rectangle { z: -1; visible: cell.mark.hot; anchors { fill: parent; margins: 2; leftMargin: 6; rightMargin: 6 } color: root.c.lit }
    }
    function open(name, item) { if (({ networks, vpn: off, devices, profiles, notes: list })[name].toggle(item) !== false && name === "vpn") Switches.question("vpn") }
    BarWord {
        id: tip
        bar: root.bar; reach: 40
        look: Rectangle {
            property alias text: word.text
            width: word.implicitWidth + 24; height: 34
            color: root.c.lit
            border { width: 2; color: root.c.ink }
            Mono { id: word; t: root.t; anchors.centerIn: parent; color: root.c.ink }
        }
    }

    Repeater { model: ["rec", "timer", "awake", "update", "bat", "power"]; Cell { required property string modelData; what: modelData } }
    Cell {
        what: "vol"
        mark: ({ here: !!Audio.speaker, sign: "", value: "", widest: "", tail: "", word: Audio.muted ? "muted" : "volume " + Audio.volume, hot: false, off: Audio.muted })
        size: 0
        spacing: 0
        gauge: Row { spacing: 8; Mono { t: root.t; text: Audio.muted ? "mute" : "vol"; color: root.c.muted } Hearts { anchors.verticalCenter: parent.verticalCenter; size: 9; value: Audio.muted ? 0 : Audio.volume / 100 } }
    }
    Repeater { model: ["net", "vpn", "bt"]; Cell { required property string modelData; what: modelData } }
    BarTray { side: 32; ink: root.c.fg; lit: root.c.lit; tip: root.tip; onAsks: (item, sign) => trayMenu.ask(item, sign) }
    Cell { id: bell; what: "bell" }
    Cell { what: "settings" }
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
        wide: 560
        onVisibleChanged: if (visible && what) list_.setSource(what + ".qml", { t: root.t, c: root.c, width: 516 }); else { list_.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(list_.height + 32, Switches.ask ? ask.y + ask.height + 20 : 0)
            Loader { id: list_; x: 20; y: 16 }
            Ask { id: ask; t: root.t; c: root.c; x: 20; y: lists.what ? 180 : 52; width: 516 }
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
        wide: 760
        keys: event => Notifs.key(event)
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); if (!visible) Notifs.readAll() }
        Loader { width: parent.width; active: list.visible; sourceComponent: Messages { t: root.t; c: root.c; most: Math.min(1100, (list.screen?.height ?? 1440) / list.unit - 120) } }
    }
}
