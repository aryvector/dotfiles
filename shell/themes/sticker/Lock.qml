import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "Words.js" as Words
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The large sticker asks for the password, blink sleeps on the
// field and wakes up when something is typed. Everything in 1/1440 of the screen height.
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
    readonly property date since: new Date()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.c.bg }
    Item {
        id: page
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real gap: (width - 2560) / 3
        readonly property real drop: (height - 1440) / 2

        Mat { anchors.fill: parent; c: root.c; from: [740 + page.gap, 710 + page.drop, 540] }
        Figure {
            t: root.t
            light: root.light
            picture: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/sticker/mage.png"
            x: 120 + page.gap; y: 246 + page.drop
            turn: 2
            sun: 900; sunAt: Qt.point(170, 14)
            dots: 532; dotsAt: Qt.point(760, 574)
        }
        Bubble { x: 1040 + page.gap; y: 176 + page.drop; rotation: 4; t: root.t; west: true; text: "合言葉は？"; says: "and the password is?" }
        Rectangle {
            x: 40; y: 32
            width: mark.implicitWidth + 26; height: 38
            radius: 10
            color: root.t.dark.acc
            border { width: 2; color: root.c.ink }
            Mono { id: mark; t: root.t; anchors.centerIn: parent; text: root.user + "/index_"; color: root.c.ink; font { pixelSize: 20; bold: true } }
        }

        Item {
            id: side
            x: page.width - 1000 - page.gap; y: page.drop
            Tag { id: numerals; t: root.t; y: 212; text: When.time(clock.date, root.t.twelve).split(" ")[0]; ink: root.c.fg }
            Mono { t: root.t; x: numerals.width + 12; y: 246; text: When.half(clock.date, root.t.twelve); color: root.c.pinkText; font { pixelSize: 48; bold: true } }
            Tape {
                x: 14; y: 510; width: Math.max(470, date.implicitWidth + 120); height: 48
                rotation: -2
                color: root.t.dark.pink
                Mono { id: date; t: root.t; anchors.centerIn: parent; text: When.date(clock.date, "dddd d MMM", root.t.monthFirst).toLowerCase() + " · week " + Words.week(clock.date); color: root.c.ink; font { pixelSize: 20; bold: true } }
            }
            Mono {
                t: root.t; y: 700
                readonly property int minutes: Math.max(0, Math.round((clock.date - root.since) / 60000))
                text: (root.login ? "// log in" : "// locked " + (minutes > 119 ? Math.floor(minutes / 60) + " h ago" : minutes > 0 ? minutes + " min ago" : "at " + When.time(root.since, root.t.twelve))) + " · user " + root.user
                color: root.c.muted
                font { pixelSize: 15; letterSpacing: 1.2 }
            }

            Rectangle { x: 10; y: 770; width: 800; height: 112; radius: 56; color: root.message ? root.t.dark.pink : root.t.dark.acc }
            Rectangle {
                y: 760
                width: 800; height: 112
                radius: 56
                color: root.c.card
                border { width: 4; color: root.c.edge }
                Row {
                    x: 44
                    height: parent.height
                    spacing: 18
                    // Fourteen at most: the field is full then, and nobody can count a long password.
                    Repeater {
                        model: Math.min(14, root.typed)
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 32; height: 32; radius: 16
                            color: root.c.edge
                            Rectangle { anchors { fill: parent; margins: 2.5 } radius: 14; color: root.t.dark.acc; border { width: 3; color: root.c.ink } }
                        }
                    }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 48; radius: 3; color: root.c.edge }
                }
            }
            Blink { t: root.t; light: root.light; x: 644; y: 656; width: 116; mood: root.message ? "sad" : root.typed ? "look" : "sleep" }

            Row {
                x: 20; y: 906
                spacing: 12
                Key { t: root.t; on: true; text: "enter" }
                Mono { t: root.t; height: 30; verticalAlignment: Text.AlignVCenter; text: root.login ? "logs in" : "unlocks"; color: root.c.fg; font.pixelSize: 15 }
                Mono {
                    t: root.t
                    height: 30; verticalAlignment: Text.AlignVCenter
                    width: Math.min(implicitWidth, 620)
                    text: root.message ? root.message : ["caps lock is " + (root.caps ? "on" : "off"), root.layout, "blink wakes up when you type"].filter(s => s).join(" · ")
                    color: root.message || root.caps ? root.c.pinkText : root.c.muted
                    font { pixelSize: 15; bold: !!root.message || root.caps }
                }
            }

            Row {
                x: 3; y: 1010
                spacing: 17
                Pill { visible: root.notices > 0; t: root.t; c: root.c; on: true; tone: root.t.dark.pink; text: root.notices === 1 ? "1 note kept for you" : root.notices + " notes kept for you" }
                Pill { visible: !!root.player?.trackTitle; t: root.t; c: root.c; text: (root.player?.isPlaying ? "now playing · " : "paused · ") + (root.player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase() }
                Mono { t: root.t; visible: !!root.player?.trackTitle; height: 34; verticalAlignment: Text.AlignVCenter; text: "F4 " + (root.player?.isPlaying ? "pause" : "play") + ", F5 next"; color: root.c.muted; font.pixelSize: 15 }
            }
            Row {
                visible: !root.login
                x: 3; y: 1280
                spacing: 17
                Repeater {
                    model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                    Pill {
                        required property var modelData
                        readonly property bool asks: root.power === modelData[2]
                        t: root.t; c: root.c
                        height: 48
                        on: asks
                        tone: root.t.dark.pink
                        text: modelData[0] + (asks ? " again: " : " · ") + modelData[1]
                    }
                }
            }
        }
    }
}
