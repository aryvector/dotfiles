import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Draws the lock screen; ../../lock.qml takes the keys. The tape is stopped: the screen is shut but for one band at the
// height of her eyes, and everything else stands in one column under it. In 1/1440 of the screen height.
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

    readonly property real unit: Math.min(width / 2560, height / 1440)
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    // The copy of the page the desktop shows at this hour. Desktop.qml knows the sun, this does not: 8 until morning, 3 by day.
    readonly property int hour: clock.date.getHours()
    readonly property int copy: hour >= 6 && hour < 20 ? 3 : hour < 6 ? hour < 2 ? 6 : 8 : hour < 22 ? 4 : 5
    readonly property string folder: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/mix/"

    component Quiet: Mono { t: root.t; color: root.c.muted }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.c.bg }

    Item {
        width: 2560; height: 1440
        anchors.centerIn: parent
        scale: root.unit

        // ---- her eyes
        Item {
            y: 268
            width: parent.width; height: 312
            clip: true
            Image {
                id: page
                y: -268
                width: 2560; height: 1440
                source: root.folder + (root.light ? "night/day.png" : `night/${root.copy}.png`)
                fillMode: Image.PreserveAspectCrop
            }
            Loader {
                active: page.status === Image.Error
                x: 580
                width: 1400; height: parent.height
                sourceComponent: Title { t: root.t; c: root.c; tape: !root.light; size: 330; word: [["停", 0.36, 0.89], ["止", 0.64, 0.89]] }
            }
        }

        Column {
            x: 1120
            y: 640
            width: 560
            Mono {
                t: root.t
                anchors.horizontalCenter: parent.horizontalCenter
                height: 132
                verticalAlignment: Text.AlignVCenter
                text: Qt.formatTime(clock.date, "hh:mm")
                color: root.c.fg
                renderTypeQuality: Text.VeryHighRenderTypeQuality
                font { pixelSize: 132; bold: true; letterSpacing: -2.6 }
            }
            Serif {
                t: root.t
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 18
                text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM").toLowerCase()
                color: root.c.fg
                font.pixelSize: 24
            }
            Item {
                width: parent.width; height: 128
                Mono { t: root.t; anchors { left: parent.left; bottom: parent.bottom } width: 380; text: root.user; color: root.c.fg; font { pixelSize: 26; bold: true } }
                Row {
                    anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 6 }
                    spacing: 10
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; color: root.c.acc }
                    Mono { t: root.t; text: "stop"; color: root.c.fg }
                    Kana { anchors.verticalCenter: parent.verticalCenter; text: "停止"; color: root.c.muted }
                }
            }
            // ---- the word, as marks on the red line
            Item {
                width: parent.width; height: 64
                Row {
                    y: 22
                    spacing: 14
                    // Twenty at most, so nobody can count a long password.
                    Repeater { model: Math.min(20, root.typed); Rectangle { width: 8; height: 26; color: root.c.fg } }
                    Rectangle { y: 21; width: 18; height: 5; color: root.c.cursor }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 4; color: root.c.acc }
            }
            Serif {
                t: root.t
                width: parent.width
                topPadding: 22
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                maximumLineCount: 4
                lineHeight: 1.25
                textFormat: root.message ? Text.PlainText : Text.StyledText
                text: root.message ? root.message.toLowerCase() : `type your password, then press enter. <font color="${root.c.muted}">everything is as you left it.</font>`
                color: root.c.fg
                font.pixelSize: 22
            }
        }

        // ---- the foot
        Row {
            x: 96; y: 1366
            Mono { t: root.t; text: root.user + "/index"; color: root.c.fg; font.bold: true }
            Mono { t: root.t; text: "_"; color: root.c.cursor; font.bold: true }
            Quiet {
                leftPadding: 40
                text: [root.layout ? "keys " + root.layout : "", root.caps ? "" : "caps off", root.notices ? `${root.notices} new` : ""].filter(part => part).join(" · ")
            }
            Mono { t: root.t; visible: root.caps; leftPadding: 24; text: "caps lock is on"; color: root.c.fg; font.bold: true }
        }
        Quiet {
            id: song
            function time(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
            readonly property var p: root.player
            x: 1120; y: 1366
            width: 620
            visible: !!p?.trackTitle
            text: !p?.trackTitle ? "" : (p.isPlaying ? "playing" : "paused") + " · " + p.trackTitle.replace(/\s+/g, " ").slice(0, 60).toLowerCase()
                + (p.positionSupported && p.lengthSupported && p.length > 0 ? ` · ${time(p.position)} / ${time(p.length)}` : "")
            // A player does not announce that time passes.
            Timer { interval: 1000; repeat: true; running: !!root.player?.isPlaying; onTriggered: root.player.positionChanged() }
        }
        Row {
            anchors { right: parent.right; rightMargin: 96 }
            y: 1361
            spacing: 26
            Repeater {
                model: [["f1", "suspend", "suspend"], ["f2", "reboot", "reboot"], ["f3", "power off", "poweroff"]]
                Row {
                    id: choice
                    required property var modelData
                    readonly property bool asked: root.power === modelData[2]
                    spacing: 8
                    Rectangle {
                        width: 34; height: 26
                        color: choice.asked ? root.c.acc : "transparent"
                        border { width: choice.asked ? 0 : 1; color: root.c.muted }
                        Mono { t: root.t; anchors.centerIn: parent; text: choice.modelData[0]; color: choice.asked ? root.t.dark.onAcc : root.c.fg; font { pixelSize: 14; bold: true } }
                    }
                    Quiet { anchors.verticalCenter: parent.verticalCenter; text: choice.asked ? "press again to " + choice.modelData[1] : choice.modelData[1]; color: choice.asked ? root.c.fg : root.c.muted }
                }
            }
        }
    }
}
