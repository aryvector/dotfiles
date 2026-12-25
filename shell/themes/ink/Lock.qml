import QtQuick
import Quickshell
import "words.js" as Words

// Draws the lock screen; ../../lock.qml takes the keys. The time stands in a parting of her hair and what you type in the
// black beside it. By day as by night. On a sheet of 2560x1440 that covers the screen.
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
        // Without her there is one large eye.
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
            x: 490; y: 600
            M { text: root.user + "/index"; font.pixelSize: 16 }
            M { text: "_"; color: root.c.accText; font.pixelSize: 16 }
            Dim { text: " · locked"; font.pixelSize: 16 }
        }
        Watchers { x: 490; y: 678; width: 460; k: root.k; typed: root.typed; wrong: root.bad; asking: root.message !== "checking" }
        Column {
            x: 490; y: 772
            width: 470
            spacing: 5
            M {
                width: parent.width
                text: root.message.toLowerCase() || "type the password. one eye opens for each character."
                font { pixelSize: 15; bold: root.bad }
                wrapMode: Text.Wrap; maximumLineCount: 3
            }
            Dim { text: "enter unlocks · esc clears · " + clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toLowerCase() + " · " + Qt.formatTime(clock.date, "HH:mm") }
            Row {
                spacing: 10
                Wait { visible: root.caps; k: root.k; text: "caps lock is on" }
                Wait { visible: root.notices > 0; k: root.k; text: root.notices + " waiting" }
                Dim {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 300)
                    text: [root.layout, (root.player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase()].filter(Boolean).join(" · ")
                }
            }
            Item { width: 1; height: 2 }
            Row {
                spacing: 10
                Repeater {
                    model: [["f1", "suspend", "suspend"], ["f2", "reboot", "reboot"], ["f3", "power off", "poweroff"]]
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
