import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The shark sleeps in front of the time, as large as the screen. Every
// letter of the password is a tooth in its smile.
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

    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min(width / 2560, height / 1440)
    readonly property string song: (player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Wall { anchors.fill: parent; c: root.c; light: root.light }

    component Word: Txt { t: root.t; color: root.c.fg; font { pixelSize: 26; weight: Font.DemiBold } }
    component Cap: Rectangle { property alias text: cap.text; property bool armed: false; width: Math.max(44, cap.implicitWidth + 26); height: 40; radius: 20; color: armed ? root.c.acc : root.c.navy; Word { id: cap; anchors.centerIn: parent; color: parent.armed ? root.c.onAcc : root.c.onNavy; font.pixelSize: 21 } }

    // It lies on the lower edge of any screen, and the time stands right above it.
    Item {
        id: page
        x: Math.round((root.width - 2560 * root.unit) / 2); y: Math.round(root.height - 1440 * root.unit)
        width: 2560; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real beside: x / root.unit

        Pillows { id: time; t: root.t; c: root.c; scale: Math.min(1.26, 1800 / implicitWidth); x: (2560 - implicitWidth * scale) / 2; y: 84; time: When.hour(clock.date, root.t.twelve) + ":" + Qt.formatTime(clock.date, "mm"); half: When.half(clock.date, root.t.twelve) }
        Column {
            x: 84; y: 600
            Big { t: root.t; text: When.date(clock.date, "dddd", root.t.monthFirst).toLowerCase(); color: root.c.fg; font.pixelSize: 76 }
            Word { text: When.date(clock.date, "d MMMM", root.t.monthFirst).toLowerCase(); font.pixelSize: 38 }
        }

        // What a wider screen shows of it on both sides.
        Repeater {
            model: page.beside > 1 ? 2 : 0
            Rectangle { required property int index; x: index ? 2558 : -page.beside; y: 1262; width: page.beside + 2; height: 200; color: root.c.fur; Rectangle { width: parent.width; height: 11; color: root.c.line } }
        }
        Sewn { t: root.t; light: root.light; name: "asleep"; y: 480; width: 2560; height: 960 }

        Big { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 790; width: Math.min(implicitWidth, 780); text: root.user; color: root.light ? root.c.fg : root.c.onFur; font.pixelSize: 88 }
        Word { anchors.horizontalCenter: parent.horizontalCenter; y: 902; text: root.typed ? "it wakes up" : root.login ? "log in, quietly" : "locked, and fast asleep"; color: root.light ? root.c.fg : root.c.onFur; font.pixelSize: 30 }

        // ---- the smile. Nobody can count more than sixteen teeth.
        Item {
            id: smile
            x: 880; y: 1186; width: 800
            function down(x) { return 58 * Math.abs(Math.sin(2 * Math.PI * x / 800)) }
            Repeater {
                model: 16
                Shape {
                    id: tooth
                    required property int index
                    readonly property real at: 25 + 50 * index
                    visible: index < root.typed
                    x: at - 22; y: smile.down(at) + 1; scale: 1.14; transformOrigin: Item.Top
                    width: 44; height: 52
                    rotation: (smile.down(at + 6) - smile.down(at - 6)) * 2.4
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: "#3b3048"; strokeWidth: 6; joinStyle: ShapePath.RoundJoin; fillColor: "#ffffff"; PathSvg { path: "M3 0Q24 8 41 0Q38 32 24 48Q8 32 3 0z" } }
                }
            }
            Shape {
                width: 800; height: 80
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "#3b3048"; strokeWidth: 15; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"
                    PathPolyline { path: [...Array(81).keys()].map(i => Qt.point(10 * i, smile.down(10 * i))) }
                }
            }
        }
        // What went wrong, on a patch that nobody misses. Else what to do. The login screen has its own row of keys at the bottom.
        Rectangle {
            readonly property string says: [root.caps ? "caps lock is on" : "", root.message.toLowerCase()].filter(x => x).join(" · ")
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.login ? 1040 : 1336; width: Math.min(1100, word.implicitWidth + 64); height: 66; radius: 33
            color: says ? root.c.acc : root.c.field
            border { width: 5; color: root.c.line }
            Word { id: word; anchors.centerIn: parent; width: Math.min(implicitWidth, 1040); text: parent.says || (root.typed ? root.login ? "enter logs in, esc starts again" : "enter unlocks, esc starts again" : "type the password"); color: parent.says ? root.c.onAcc : root.c.fg }
        }

        // ---- two pockets
        Cushion {
            visible: !root.login || !!root.layout
            x: 56; y: 1384 - height
            width: 560; height: facts.height + 72
            c: root.c
            Column {
                id: facts
                x: 46; y: 36
                spacing: 12
                component Fact: Row { id: fact; property string sign; property string says; spacing: 16; Sign { size: 38; name: fact.sign; color: root.c.fg } Word { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 410); text: fact.says } }
                Fact { visible: !root.login; sign: "bell"; says: root.notices === 0 ? "nothing new" : root.notices === 1 ? "one letter is waiting" : root.notices + " letters are waiting" }
                Fact { visible: !!root.layout; sign: "key"; says: "keys: " + root.layout.toLowerCase() }
                Fact { visible: !root.login && !!root.song; sign: root.player?.isPlaying ? "note" : "pause"; says: root.song }
                Row { visible: !root.login && !!root.song; x: 54; spacing: 12; Cap { text: "F4" } Word { height: 40; verticalAlignment: Text.AlignVCenter; text: (root.player?.isPlaying ? "pause" : "play") + "  "; font.pixelSize: 23 } Cap { text: "F5" } Word { height: 40; verticalAlignment: Text.AlignVCenter; text: "next"; font.pixelSize: 23 } }
            }
        }
        Cushion {
            visible: !root.login
            x: 2560 - 56 - width; y: 1384 - height
            width: 420; height: 246
            c: root.c
            Column {
                x: 46; y: 36
                spacing: 14
                Repeater {
                    model: [["F1", "sleep", "suspend"], ["F2", "restart", "reboot"], ["F3", "shut down", "poweroff"]]
                    Row {
                        id: key
                        required property var modelData
                        readonly property bool armed: root.power === modelData[2]
                        spacing: 18
                        Cap { height: 48; radius: 24; width: 62; text: key.modelData[0]; armed: key.armed }
                        Word { height: 48; verticalAlignment: Text.AlignVCenter; text: key.armed ? "press again" : key.modelData[1]; color: key.armed ? root.c.accText : root.c.fg }
                    }
                }
            }
        }
    }
}
