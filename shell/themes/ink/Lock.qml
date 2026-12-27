import QtQuick
import Quickshell
import "words.js" as Words
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The time stands in a parting of her hair as it is written, and in
// digits over what you type, in the black beside it. By day as by night. On a sheet of 2560x1440 that covers the screen.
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

    readonly property var k: Object.assign({}, t, { c: t.dark })
    readonly property var c: k.c
    readonly property bool bad: message !== "" && message !== "checking"

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        width: 2560; height: 1440
        scale: Math.max(root.width / 2560, root.height / 1440)
        transformOrigin: Item.TopLeft
        y: (root.height - 1440 * scale) / 2

        Rectangle { anchors.fill: parent; color: root.c.bg }
        // Without her there is only the hair.
        Image {
            property bool lost: false
            source: lost ? "art/lock.png" : "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/ink/lock.png"
            onStatusChanged: if (status === Image.Error) lost = true
        }

        Written {
            readonly property string time: Words.time(clock.date)
            x: 262 - width / 2; y: 255 + (610 - height) / 2
            k: root.k
            color: root.c.bg
            words: time
            pitch: Math.min(122, 720 / time.length)
            font.pixelSize: pitch * 0.92
        }

        Row {
            x: 486; y: 538
            spacing: 16
            M { id: digits; text: When.hour(clock.date, root.t.twelve) + ":" + Qt.formatTime(clock.date, "mm"); font { pixelSize: 96; bold: true; letterSpacing: -4 } }
            M { anchors.baseline: digits.baseline; text: When.half(clock.date, root.t.twelve); font { pixelSize: 28; bold: true } }
            M { anchors.baseline: digits.baseline; text: When.date(clock.date, "ddd d MMM", root.t.monthFirst).toLowerCase(); font.pixelSize: 22 }
        }
        Row {
            x: 490; y: 672
            M { text: root.user + "/index"; font.pixelSize: 16 }
            M { text: "_"; color: root.c.accText; font.pixelSize: 16 }
            Dim { text: root.login ? " · log in" : " · locked"; font.pixelSize: 16 }
        }
        Watchers { x: 490; y: 704; width: 460; k: root.k; typed: root.typed; wrong: root.bad; asking: root.message !== "checking" }
        Column {
            x: 490; y: 788
            width: 470
            spacing: 5
            M {
                width: parent.width
                text: root.message.toLowerCase() || "type the password. one eye opens for each character."
                font { pixelSize: 15; bold: root.bad }
                wrapMode: Text.Wrap; maximumLineCount: 3
            }
            Dim { text: (root.login ? "enter logs in" : "enter unlocks") + " · esc clears" + (root.layout ? " · keyboard " + root.layout : "") }
            Row {
                spacing: 10
                Wait { visible: root.caps; k: root.k; text: "caps lock is on" }
                Wait { visible: root.notices > 0; k: root.k; text: root.notices + (root.notices === 1 ? " notification waiting" : " notifications waiting") }
            }
            Row {
                visible: !!root.player?.trackTitle
                spacing: 12
                opacity: root.player?.isPlaying ? 1 : 0.6
                M { width: Math.min(implicitWidth, 300); text: [root.player?.trackTitle, root.player?.trackArtist].filter(Boolean).join(" · ").replace(/\s+/g, " ").toLowerCase() }
                Dim { text: root.player?.isPlaying ? "f4 pause, f5 next" : "f4 play, f5 next" }
            }
            Item { width: 1; height: 2 }
            Row {
                visible: !root.login
                spacing: 10
                Repeater {
                    model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                    Row {
                        id: act
                        required property var modelData
                        readonly property bool asked: root.power === modelData[2]
                        spacing: 8
                        rightPadding: 8
                        Key { k: root.k; text: act.modelData[0]; on: act.asked }
                        M { anchors.verticalCenter: parent.verticalCenter; text: act.asked ? "press again" : act.modelData[1]; font.bold: act.asked }
                    }
                }
            }
        }
    }
}
