import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "words.js" as Words
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The same table as on the desktop, and on it a card that asks for the password.
// Every letter that is typed is a strawberry. Nothing moves here.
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
    readonly property real aspect: height > 0 ? width / height : 1.78
    readonly property bool laid: aspect > 1.49 && aspect < 1.9      // as Desktop.qml
    readonly property bool upright: aspect < 1.2
    readonly property real unit: laid ? width / 2560 : Math.min(height / 1440, width / (upright ? 1200 : 2000))
    readonly property date since: new Date()
    readonly property string bits: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/jam/"
    readonly property string half: When.half(clock.date, t.twelve)

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        id: page
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        Table { id: table; width: parent.width; height: root.laid ? 1707 : parent.height; t: root.t; light: root.light; picture: root.bits + (root.light ? "" : "night/") + "table.jpg" }

        // ---- the time, where it lies on the desktop
        component Time: Item {
            property alias high: digits.high
            readonly property real wide: digits.width + (ends.text ? ends.width : 0)
            width: wide; height: digits.height
            Digits { id: digits; t: root.t; day: root.light && !(root.laid && table.lost); text: When.time(clock.date, root.t.twelve).split(" ")[0] }
            Big { id: ends; t: root.t; x: digits.width - 4; y: digits.height * .15; text: root.half; color: root.t.dark.cream; style: Text.Outline; styleColor: root.t.dark.ink; font.pixelSize: digits.height * .21 }
        }
        Item {
            visible: root.laid
            y: -14; width: 2560; height: 1707
            Image { visible: !table.lost; x: 1920; y: 14; width: 640; height: 640; source: table.lost || !root.laid ? "" : root.bits + "bits/cloth" + (root.light ? "" : "-night") + ".png" }
            Item {
                x: 672; y: 532; width: 1160; height: 404
                transformOrigin: Item.BottomLeft
                rotation: -30
                Time {
                    transformOrigin: Item.TopLeft
                    scale: Math.min(1, 1160 / (width + 28))
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -.07, 0, 28, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                }
            }
            Image { visible: !table.lost; x: 254 * 2560 / 3000; y: 154 * 2560 / 3000 + 14; width: 421; height: 751; source: table.lost || !root.laid ? "" : root.bits + "bits/girl" + (root.light ? "" : "-night") + ".png" }
        }
        Toast {
            visible: !root.laid
            t: root.t; c: root.c; light: root.light
            x: root.upright ? (page.width - width) / 2 : Math.max(60, page.width * .3 - width / 2); y: root.upright ? page.height * .16 : (page.height - height) / 2
            width: 900; height: 520
            Time { anchors.horizontalCenter: parent.horizontalCenter; y: 120; high: root.half ? 210 : 260 }
        }

        // ---- the card
        Paper {
            id: card
            x: root.laid ? 1738 : root.upright ? (page.width - width) / 2 : Math.min(page.width - width - 60, page.width * .7 - width / 2); y: root.laid ? 118 : root.upright ? page.height * .16 + 600 : (page.height - height) / 2
            width: 772; height: 410
            c: root.c; seed: 45
            rotation: root.laid ? 1.2 : 0
            readonly property int minutes: Math.max(0, Math.round((clock.date - root.since) / 60000))
            Big { t: root.t; x: 44; y: 34; width: 684; height: 56; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; text: When.date(clock.date, "dddd d MMMM", root.t.monthFirst).toLowerCase(); color: root.c.fg; font.pixelSize: 44 }
            Word {
                t: root.t; x: 46; y: 98; width: 680
                text: root.login ? "good to see you, " + root.user : root.user + ", away " + (card.minutes > 119 ? Math.floor(card.minutes / 60) + " hours" : card.minutes > 1 ? card.minutes + " minutes" : "since " + When.time(root.since, root.t.twelve))
                color: root.c.muted; font.pixelSize: 24
            }
            Rectangle {
                x: 40; y: 154; width: 692; height: 92
                radius: 30
                color: root.c.field
                border { width: root.message ? 6 : 4; color: root.message ? root.c.accText : root.light ? root.c.line : root.c.rim }
                Row {
                    id: berries
                    x: 24; height: parent.height
                    spacing: 5
                    // Fourteen at most: the field is full then, and nobody can count a long password.
                    Repeater { model: 14; Art { required property int index; visible: index < root.typed; t: root.t; night: !root.light; name: "berry"; width: 40; anchors.verticalCenter: parent.verticalCenter; rotation: index % 2 ? 14 : -6 } }
                }
                Word { t: root.t; visible: !root.typed; x: 28; anchors.verticalCenter: parent.verticalCenter; text: "the password, one strawberry each"; color: root.c.muted; font.pixelSize: 24 }
                Rectangle { x: root.typed ? 32 + berries.width : 16; anchors.verticalCenter: parent.verticalCenter; width: 5; height: 46; radius: 2.5; color: root.c.accText }
            }
            Word {
                t: root.t; x: 46; y: 262; width: 680
                text: root.message || [root.caps ? "caps lock is on" : "", root.layout, root.login ? "enter logs in" : "enter unlocks"].filter(s => s).join(", ")
                color: root.message || root.caps ? root.c.accText : root.c.muted
                font.pixelSize: 22
            }
            Rectangle { x: 44; y: 306; width: 684; height: 4; radius: 2; color: root.c.faint; opacity: .5 }
            Sign { x: 46; y: 328; size: 34; name: root.player?.trackTitle ? "note" : "bell"; color: root.c.fg }
            Word {
                t: root.t; x: 94; y: 330; width: 634
                visible: !!root.player?.trackTitle
                text: (root.player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase()
                color: root.c.fg; font.pixelSize: 23
            }
            Word {
                t: root.t; x: 94; y: root.player?.trackTitle ? 361 : 332; width: 634
                text: [root.player?.trackTitle ? "F4 " + (root.player.isPlaying ? "pause" : "play") + ", F5 next" : "", root.notices ? root.notices === 1 ? "1 note is waiting" : root.notices + " notes are waiting" : root.player?.trackTitle ? "" : "no notes are waiting"].filter(s => s).join("     ")
                color: root.c.muted; font.pixelSize: 20
            }
            Art { t: root.t; night: !root.light; name: "bun"; x: 610; y: own ? -96 : -84; width: own ? 92 : 116 }
        }

        // ---- the keys of the machine
        Row {
            visible: !root.login
            x: root.upright ? (page.width - width) / 2 : 56; y: page.height - 118
            spacing: 16
            Repeater {
                model: [["F1", "sleep", "suspend", "moon"], ["F2", "restart", "reboot", "again"], ["F3", "shut down", "poweroff", "off"]]
                Paper {
                    id: key
                    required property var modelData
                    required property int index
                    readonly property bool asks: root.power === modelData[2]
                    width: said.x + said.implicitWidth + 28; height: 66
                    c: root.c; seed: 3 + index; r: 18
                    high: asks ? root.c.acc : root.c.paper; low: asks ? root.c.acc : root.c.paperLow
                    Sign { x: 20; y: 17; size: 32; name: key.modelData[3]; color: key.asks ? root.c.onAcc : root.c.fg }
                    Word { id: said; t: root.t; x: 64; anchors.verticalCenter: parent.verticalCenter; text: key.modelData[0] + (key.asks ? " again: " : "  ") + key.modelData[1]; color: key.asks ? root.c.onAcc : root.c.fg; font.pixelSize: 21 }
                }
            }
        }
    }
}
