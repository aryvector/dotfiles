import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The right side of the upper panel: what runs, the network, the weather, the tray, how loud, what is new. And the lists behind them.
Row {
    id: root
    required property var t
    required property var c
    required property var bar       // the window it stands in
    property bool tight: false      // little room: short words
    property int letter: 32         // the height of its writing
    readonly property alias tip: tip

    // Its own drawing instead of an SVG. Something urgent stands on a red plate.
    component Cell: BarMark {
        id: cell
        readonly property var one: Marks.all[what]
        readonly property string drawing: "s-" + ({ vol0: "vol", vol1: "vol", vol2: "vol", vol3: "vol", bellnew: "bell" }[one.sign] ?? one.sign)
        property string value: one.value
        mark: ({ here: one.here, sign: "", value, widest: one.widest, tail: "", word: one.word, hot: one.hot, off: one.off })
        tip: root.tip
        gap: 16
        pad: one.hot ? 6 : 0
        size: 0
        spacing: 0
        opacity: one.off ? 0.6 : 1
        ink: one.hot ? root.c.night ? root.c.litFg : "#ffffff" : root.c.fg
        font { family: root.t.fonts.mono; pixelSize: root.letter; hintingPreference: Font.PreferNoHinting }
        drop: -Math.round(root.letter / 8)      // the font keeps its room above the letters
        gauge: Row { rightPadding: cell.value ? 8 : 0; Art { name: cell.drawing; night: !!root.c.night } }
        onOpens: list => root.open(list, cell)
        Rectangle { z: -1; visible: cell.one.hot || cell.containsMouse; anchors { fill: parent; margins: 2; leftMargin: 3; rightMargin: 3 } color: cell.one.hot ? root.c.hot : root.c.ghost }
    }
    function open(name, item) { if (({ networks, vpn: off, devices, profiles, notes: list })[name].toggle(item) !== false && name === "vpn") Switches.question("vpn") }
    BarWord {
        id: tip
        bar: root.bar; reach: 52
        look: Tip { t: root.t; c: root.c }
    }

    Repeater { model: ["rec", "timer", "awake", "update", "bat", "power"]; Cell { required property string modelData; what: modelData } }
    Cell { what: "vpn"; value: root.tight ? "" : one.value }
    Repeater { model: ["bt", "net"]; Cell { required property string modelData; what: modelData } }
    MouseArea {
        id: sky
        // Now, and when it begins to rain.
        readonly property string wet: Weather.rainWords.startsWith("rain from ") ? "rain at " + Weather.rainWords.slice(10).split(",")[0] : Weather.name(Weather.now?.current.weather_code ?? 0)
        readonly property string word: Weather.town || "weather"
        visible: !!Weather.now
        width: said.implicitWidth + 16; height: parent.height
        hoverEnabled: true
        onContainsMouseChanged: root.tip.over(sky, containsMouse)
        onClicked: Busy.toggle("dashboard")
        Rectangle { visible: sky.containsMouse; anchors { fill: parent; margins: 2 } color: root.c.ghost }
        Mono { id: said; t: root.t; size: root.letter; x: 8; anchors.verticalCenter: parent.verticalCenter; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" + (root.tight ? "" : " " + sky.wet) : ""; color: root.c.fg }
    }
    BarTray { side: 36; ink: root.c.fg; lit: root.c.hot; tip: root.tip; onAsks: (item, sign) => trayMenu.ask(item, sign) }
    Cell { what: "vol" }
    Cell { id: bell; what: "bell" }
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
        wide: 620
        title: what || "VPN"
        onVisibleChanged: if (visible && what) list_.setSource(what + ".qml", { t: root.t, c: root.c, width: 580 }); else { list_.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(list_.height + 20, Switches.ask ? ask.y + ask.height + 8 : 0)
            Loader { id: list_; x: 10; y: 10 }
            Sure { id: ask; t: root.t; c: root.c; x: 10; y: lists.what ? 110 : 8; width: 580 }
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
        wide: 460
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
        title: "Messages"
        wide: 780
        keys: event => Notifs.key(event)
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); if (!visible) Notifs.readAll() }
        Item {
            width: parent.width; height: notes.height + 20
            Loader { id: notes; x: 10; y: 10; width: parent.width - 20; active: list.visible; sourceComponent: Messages { t: root.t; c: root.c; most: Math.min(1000, (list.screen?.height ?? 1440) / list.unit - 330) } }
        }
    }
}
