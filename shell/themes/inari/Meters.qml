import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services
import "sky.js" as Sky

// The right side of the bar: what runs, the network, the weather, the tray, how loud, what is new. And the lists behind them.
Row {
    id: root
    required property var t
    required property var c
    required property var bar       // the window it stands in
    property bool tight: false      // little room: short words
    readonly property alias tip: tip

    // Something urgent stands on a piece of light.
    component Cell: BarMark {
        id: cell
        readonly property var one: Marks.all[what]
        readonly property string drawing: one.sign === "mute" ? "mute" : one.sign.startsWith("vol") ? "vol" : one.sign.startsWith("vpn") ? "shield" : one.sign.startsWith("bat") ? "power" : one.sign.startsWith("wifi") ? ["net1", "net2", "net", "net"][one.sign.slice(4) - 1] ?? "net"
            : ({ timer: "clock", awake: "eye", update: "down", charge: "bolt", saver: "drop", fast: "bolt", wired: "wire", btlink: "bt", bellnew: "bell" })[one.sign] ?? one.sign
        property string value: one.value
        mark: ({ here: one.here, sign: "", value, widest: one.widest, tail: "", word: one.word, hot: one.hot, })
        tip: root.tip
        gap: 20
        pad: one.hot ? 7 : 0
        size: 0
        spacing: 0
        opacity: one.off ? 0.65 : 1
        ink: one.hot ? root.c.litFg : root.c.onGround
        font { family: root.t.fonts.text; pixelSize: 21; weight: Font.Medium; features: ({ tnum: 1 }) }
        drop: -1
        gauge: Row { rightPadding: cell.value ? 7 : 0; Sign { name: cell.drawing; size: 23; ink: cell.ink; hole: cell.one.hot ? root.c.lit : root.c.ground; spot: cell.one.hot ? root.c.onLit : "#ff2a34" } }
        onOpens: list => root.open(list, cell)
        Slab { z: -1; visible: cell.one.hot || cell.containsMouse; anchors { fill: parent; topMargin: 4; bottomMargin: 3; leftMargin: 2; rightMargin: 2 } lean: 8; fill: cell.one.hot ? root.c.lit : root.c.groundCard }
    }
    function open(name, item) { if (({ networks, vpn: off, devices, profiles, volume, notes: list })[name].toggle(item) !== false && name === "vpn") Switches.question("vpn") }
    BarWord {
        id: tip
        bar: root.bar; above: true; reach: 52
        look: Tip { t: root.t; c: root.c }
    }

    Repeater { model: ["rec", "timer", "awake", "update", "bat", "power"]; Cell { required property string modelData; what: modelData } }
    Cell { what: "vpn"; value: root.tight ? "" : one.value }
    Repeater { model: ["bt", "net"]; Cell { required property string modelData; what: modelData } }
    MouseArea {
        id: sky        // the ring of these letters is as wide as a sign and a space
        // Now, and when it begins to rain.
        readonly property string wet: Weather.rainWords.startsWith("rain from ") ? "rain at " + Weather.rainWords.slice(10).split(",")[0] : Weather.name(Weather.now?.current.weather_code ?? 0)
        readonly property string word: [Weather.town, wet].filter(w => w).join(", ") || "weather"
        visible: !!Weather.now
        width: said.implicitWidth + 50; height: parent.height
        hoverEnabled: true
        onContainsMouseChanged: root.tip.over(sky, containsMouse)
        onClicked: Busy.toggle("dashboard")
        Slab { visible: sky.containsMouse; anchors { fill: parent; topMargin: 4; bottomMargin: 3; leftMargin: 2; rightMargin: 2 } lean: 8; fill: root.c.groundCard }
        Sign { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 23; name: Sky.sign(Weather.now?.current.weather_code); ink: root.c.onGround; hole: root.c.ground }
        Say { id: said; t: root.t; x: 40; anchors.verticalCenter: parent.verticalCenter; size: 21; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" : ""; color: root.c.onGround }
    }
    BarTray { side: 34; ink: root.c.onGround; lit: root.c.groundHot; tip: root.tip; onAsks: (item, sign) => trayMenu.ask(item, sign) }
    Cell { id: loud; what: "vol"; act: event => event.button === Qt.RightButton ? (root.open("volume", loud), true) : false }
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
        wide: 640
        title: what.toLowerCase() || "vpn"
        onVisibleChanged: if (visible && what) inside_.setSource(what + ".qml", { t: root.t, c: root.c, width: 584 }); else { inside_.source = ""; Switches.ask = "" }
        Connections { target: Switches; function onAskChanged() { if (!lists.what && !Switches.ask) lists.visible = false } }
        Item {
            width: parent.width; height: Math.max(inside_.height, Switches.ask ? ask.y + ask.height : 0)
            Loader { id: inside_ }
            Sure { id: ask; t: root.t; c: root.c; y: lists.what ? 120 : 0; width: 584 }
        }
    }
    Lists { id: networks; what: "Networks" }
    Lists { id: off }
    Lists { id: devices; what: "Devices" }
    Lists { id: profiles; what: "Profiles" }
    Lists { id: volume; what: "Volume" }

    Popout {
        id: trayMenu
        property var item: null
        t: root.t; c: root.c
        bar: root.bar
        wide: 420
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
        title: "messages"
        wide: 760
        keys: event => Notifs.key(event)
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); if (!visible) Notifs.readAll() }
        Loader { width: parent.width; active: list.visible; sourceComponent: Messages { t: root.t; c: root.c; most: list.most - 190 } }
    }
}
