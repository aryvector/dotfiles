import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. Everything in 1/1440 of the screen height.
// The left part hangs on the left edge, the slab on the right one.
Item {
    id: root
    required property var t
    required property bool light
    required property string user
    required property int typed
    required property string message
    required property bool caps
    required property string layout
    required property string power
    required property int notices
    required property var player    // MprisPlayer or null
    property bool login: false      // nobody is logged in yet, and the keys f1 to f3 are drawn by greeter.qml

    readonly property real unit: Math.min(width / 2560, height / 1440)
    readonly property color ink: t.dark.bg
    readonly property color paper: t.dark.fg
    readonly property color slab: light ? t.light.fg : t.dark.acc
    readonly property color slabInk: light ? t.light.bg : ink
    readonly property color quiet: light ? t.dark.muted : "#2f3d00"
    readonly property color plate: light ? t.dark.acc : ink
    readonly property color plateInk: light ? ink : paper

    readonly property real type: 0.1405      // display type leans 8 degrees, shapes 12
    readonly property real edge: 320 / 1440  // the slab

    component Mono: Text {
        textFormat: Text.PlainText           // titles come from other programs
        font { family: root.t.fonts.mono; pixelSize: 14; features: { "calt": 0 } }   // no joined "//"
        verticalAlignment: Text.AlignVCenter
    }
    component Japanese: Text { font { family: "Noto Sans CJK JP"; weight: Font.Black } }
    // CSS leans the type about its lower left corner, Slant about the middle.
    component Leaning: Slant {
        property real from
        lean: root.type
        x: from + lean * height / 2
    }
    component Band: Slant {
        property real from                   // left end at the upper edge of the screen
        lean: root.edge
        x: from - lean * height / 2
        height: parent.height
        property alias color: fill.color
        Rectangle { id: fill; anchors.fill: parent; antialiasing: true }
    }
    component Key: Slant {
        property alias text: key.text
        property alias fill: ground.color
        property color ink
        property real pad: 9
        width: key.implicitWidth + 2 * pad
        height: 24
        Rectangle { id: ground; anchors.fill: parent; antialiasing: true }
        Slant { lean: -parent.lean; anchors.fill: parent; Mono { id: key; anchors.centerIn: parent; color: parent.parent.ink; font.bold: true } }
    }
    component Power: Row {
        property string key
        property string label
        property string what
        spacing: 6
        Key { text: parent.key; fill: root.paper; ink: root.ink }
        Mono { height: 24; color: root.power === parent.what ? root.t.dark.acc : root.t.dark.muted; text: root.power === parent.what ? "press again to " + parent.label : parent.label }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.ink }

    Item {
        id: page
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real extra: width - 2560

        Image {
            anchors.fill: parent
            source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/menu/lock.png"
            fillMode: Image.PreserveAspectCrop
            horizontalAlignment: Image.AlignRight
            asynchronous: true
        }
        Band { from: page.extra + 1984; width: 44; color: root.t.dark.deep }
        Band { from: page.extra + 2040; width: 1000; color: root.slab }

        Row {
            x: 104; y: 72
            component Mark: Mono { font { pixelSize: 20; bold: true } height: 24; color: root.paper }
            Mark { text: root.user }
            Mark { text: "/"; color: root.t.dark.acc }
            Mark { text: "index" }
            Mark { text: "_"; color: root.t.dark.acc }
        }
        Leaning {
            from: 88; y: 150; width: 1; height: 340
            Display {
                t: root.t
                color: root.paper
                font.pixelSize: 340
                renderType: Text.CurveRendering   // the usual way rounds the corners at this size
                textFormat: Text.StyledText
                text: When.hour(clock.date, root.t.twelve) + `<font color="${root.t.dark.acc}">:</font>` + Qt.formatTime(clock.date, "mm")
                Display { t: root.t; anchors { left: parent.right; leftMargin: 20; baseline: parent.baseline } text: When.half(clock.date, root.t.twelve); color: root.t.dark.acc; font.pixelSize: 100 }
            }
        }
        Leaning {
            from: 104; y: 520; width: 1; height: 96
            Display { id: date; t: root.t; color: root.paper; font.pixelSize: 96; renderType: Text.CurveRendering; text: When.date(clock.date, "ddd d MMM", root.t.monthFirst) }
            Japanese {
                anchors { left: date.right; leftMargin: 20; baseline: date.baseline; baselineOffset: -12 }
                color: root.paper
                font.pixelSize: 36
                text: "日月火水木金土"[clock.date.getDay()] + "曜日"
            }
        }
        Slant {
            x: 96; y: 660
            width: locked.implicitWidth + 12 + jp.implicitWidth + 44
            height: 52
            Rectangle { anchors.fill: parent; antialiasing: true; color: root.t.dark.acc }
            Display { id: locked; t: root.t; x: 22; y: 6; color: root.ink; font.pixelSize: 44; text: root.login ? "log in" : "locked" }
            Japanese { id: jp; anchors { left: locked.right; leftMargin: 12; baseline: locked.baseline } color: root.ink; font.pixelSize: 24; text: root.login ? "ログイン" : "ロック中" }
        }

        Mono {
            x: 104; y: page.height - 248; height: 48
            visible: root.notices > 0
            color: root.t.dark.muted
            text: root.notices === 1 ? "1 new notification" : root.notices + " new notifications"
        }
        Mono {
            id: song
            function time(s) { return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
            x: 104; y: page.height - 200; height: 48
            width: Math.min(implicitWidth, 800)
            elide: Text.ElideRight
            visible: !!root.player?.trackTitle
            color: root.t.dark.muted
            text: {
                const p = root.player;
                if (!p?.trackTitle) return "";
                const title = p.trackTitle.replace(/\s+/g, " ").slice(0, 70);
                return (p.isPlaying ? "playing" : "paused") + " · " + title.toLowerCase()
                    + (p.positionSupported && p.lengthSupported && p.length > 0 ? ` · ${time(p.position)} of ${time(p.length)}` : "");
            }
            Row {
                anchors { left: parent.right; leftMargin: 24 }
                y: 12
                spacing: 25
                Row { spacing: 6; Key { text: "f4"; fill: root.paper; ink: root.ink } Mono { height: 24; color: root.t.dark.muted; text: root.player?.isPlaying ? "pause" : "play" } }
                Row { spacing: 6; Key { text: "f5"; fill: root.paper; ink: root.ink } Mono { height: 24; color: root.t.dark.muted; text: "next" } }
            }
            // A player does not announce that time passes.
            Timer { interval: 1000; repeat: true; running: !!root.player?.isPlaying; onTriggered: root.player.positionChanged() }
        }
        Row {
            visible: !root.login
            x: 104; y: page.height - 140
            spacing: 25
            Power { key: "f1"; label: "sleep"; what: "suspend" }
            Power { key: "f2"; label: "restart"; what: "reboot" }
            Power { key: "f3"; label: "shut down"; what: "poweroff" }
        }

        Item {
            x: page.extra
            Mono { x: 1990; y: 480; height: 24; color: root.quiet; font.letterSpacing: 1.12; text: "// who goes there" }
            Leaning {
                from: 2000; y: 520; width: 1; height: 150
                Display { t: root.t; color: root.slabInk; font.pixelSize: 150; renderType: Text.CurveRendering; text: root.user; transformOrigin: Item.BottomLeft; scale: Math.min(1, 480 / implicitWidth) }
            }
            Slant {
                x: 1950; y: 700; width: 520; height: 92
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.plate }
                Row {
                    x: 40; height: parent.height; spacing: 14
                    // Twelve at most: the plate is full then, and nobody can count a long password.
                    Mono { height: parent.height; color: root.plateInk; font { pixelSize: 36; letterSpacing: 10 } text: "•".repeat(Math.min(12, root.typed)) }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 18; height: 44; antialiasing: true; color: root.light ? root.ink : root.t.dark.acc }
                }
            }
            Key { id: enter; x: 1924; y: 820; height: 40; pad: 12; text: "enter"; fill: root.light ? root.slabInk : root.ink; ink: root.light ? root.slab : root.paper }
            Mono { anchors { left: enter.right; leftMargin: 6 } y: 820; height: 40; color: root.quiet; text: root.login ? "log in" : "unlock" }
            Mono { x: 1924; y: 860; height: 40; color: root.quiet; text: (root.caps ? "caps lock on" : "caps lock off") + (root.layout ? " · layout " + root.layout : "") }
            Mono { x: 1924; y: 900; width: 560; color: root.slabInk; font.bold: true; wrapMode: Text.Wrap; lineHeight: 1.4; text: root.message.toLowerCase() }
        }
    }
}
