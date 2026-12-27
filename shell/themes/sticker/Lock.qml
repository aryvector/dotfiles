import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The sheet is back over the screen, with the time on it as large as it goes, and
// she looks out where it does not reach. Every letter of the password is a sticker on the label.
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
    readonly property bool upright: height > width
    readonly property real unit: upright ? width / 1440 : Math.min(width / 2560, height / 1440)
    readonly property string pictures: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/sticker/"
    readonly property string song: (player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.c.under }

    component Word: Txt { t: root.t; color: root.c.print; font.pixelSize: 24 }

    Item {
        id: page
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        Image {
            id: her
            x: root.upright ? 140 : 1650 + (page.width - 2560); y: root.upright ? 1580 : page.height - 1500
            width: 1300; height: 1773
            source: "file://" + root.pictures + "figure.png"
            sourceSize.width: 1300 * Math.min(1, root.unit)
            asynchronous: true
        }
        Loader { active: her.status === Image.Error; sourceComponent: Own { t: root.t; upright: root.upright } }
        Sheet { anchors.fill: parent; c: root.c; upright: root.upright; pose: root.upright ? [1660, 1900, 300, 450, 66] : [1640 + page.width - 2560, 2360 + page.width - 2560, 450, 300, 66] }

        Digits { t: root.t; x: 56; y: root.upright ? 90 : 80 + (page.height - 1440) / 2; high: root.upright ? 470 : 520; time: When.hour(clock.date, root.t.twelve) + ":" + Qt.formatTime(clock.date, "mm"); half: When.half(clock.date, root.t.twelve); ink: root.c.paper }
        Item {
            x: 76; y: root.upright ? 1040 : 1112 + (page.height - 1440) / 2
            width: 1000; height: 300
            Big { t: root.t; x: 2; width: 900; text: When.date(clock.date, "dddd d MMMM", root.t.monthFirst).toLowerCase(); color: root.c.print; font.pixelSize: 38 }
            RectangularShadow { y: 70; width: 800; height: 112; offset.y: 6; blur: 14; color: "#7714183a" }
            Rectangle {
                id: slip
                y: 70; width: 800; height: 112
                color: root.c.paper
                readonly property string says: [root.caps ? "caps lock is on" : "", root.message.toLowerCase()].filter(part => part).join(", ")
                Slaps { visible: root.typed > 0; t: root.t; x: 22; anchors.verticalCenter: parent.verticalCenter; count: root.typed; most: 6; size: 88; ink: root.c.ink }
                Big { t: root.t; visible: root.typed > 6; x: 610; height: 112; verticalAlignment: Text.AlignVCenter; text: "+"; color: root.c.ink; font.pixelSize: 40 }
                Txt { t: root.t; visible: !root.typed; x: 28; width: 640; height: 112; verticalAlignment: Text.AlignVCenter; text: slip.says || (root.login ? root.user + ", the password" : "the password"); color: root.c.ink; font { pixelSize: 28; weight: Font.ExtraBold } }
                Rectangle { x: 702; y: 18; width: 76; height: 76; color: root.c.ink; Sign { anchors.centerIn: parent; size: 32; weight: 3.4; name: root.typed ? "right" : "lock"; color: root.c.paper } }
            }
            // While letters stand there, what is wrong is said below.
            Word { id: wrong; visible: root.typed > 0 && !!slip.says; y: 192; width: 1280; text: slip.says; font.weight: Font.ExtraBold }
            Row {
                y: wrong.visible ? 232 : 206
                spacing: 34
                component Fact: Row { id: fact; property string sign; property string says; spacing: 10; Sign { anchors.verticalCenter: parent.verticalCenter; size: 26; weight: 2.8; name: fact.sign; color: root.c.print } Word { width: Math.min(implicitWidth, 380); text: fact.says } }
                Fact { visible: !root.login; sign: "bell"; says: root.notices ? root.notices + " new" : "nothing new" }
                Fact { visible: !!root.layout; sign: "key"; says: root.layout.toLowerCase() }
                Fact { visible: !root.login && !!root.song; sign: "note"; says: root.song }
                Word { visible: !root.login && !!root.song; text: "f4 " + (root.player?.isPlaying ? "pause" : "play") }
                Word { visible: !root.login && !!root.song; text: "f5 next" }
            }
            Row {
                visible: !root.login
                y: wrong.visible ? 276 : 250
                spacing: 34
                Repeater {
                    model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                    Rectangle {
                        required property var modelData
                        readonly property bool armed: root.power === modelData[2]
                        width: says.implicitWidth + (armed ? 20 : 0); height: 36
                        color: armed ? root.c.mark : "transparent"
                        Word { id: says; anchors.centerIn: parent; text: parent.modelData[0] + " " + (parent.armed ? "again: " : "") + parent.modelData[1]; color: parent.armed ? root.c.onMark : root.c.print }
                    }
                }
            }
        }
    }
}
