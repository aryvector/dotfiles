import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Draws the lock screen; ../../lock.qml takes the keys. The card is gone: the eye is the screen, from lid to lid, and the
// clock stands in the iris with the pupil as its colon. The picture is somebody's, see wallpapers/others/README.md; without
// it the lamp of the card stands there. Everything in 1/1440 of the screen height, around the middle of the screen.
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
    readonly property color ink: "#0a0a08"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.t.dark.bg }

    Item {
        id: page
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real middle: width / 2

        // Dark type needs its light ground from the first frame, whatever comes of the pictures.
        Rectangle { x: page.middle - 660; y: page.height / 2 - 660; width: 1320; height: 1320; radius: 660; color: root.t.dark.slab }
        Card { visible: eye.status !== Image.Ready; t: root.t; c: root.t.dark; y: (page.height - 1440) / 2; width: parent.width; picture: root.t.dir + "art/lamp.jpg" }
        Image {
            id: eye
            anchors.fill: parent
            source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/closedown/lock.jpg"
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }

        component Line: Mono { t: root.t; color: root.ink; anchors.horizontalCenter: parent.horizontalCenter; font.bold: true }

        Item {
            x: page.middle; y: page.height / 2

            Row {
                x: -width / 2; y: -342
                Mono { t: root.t; height: 44; text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toLowerCase() + " · "; color: root.ink; font { pixelSize: 34; bold: true } }
                Text { height: 44; verticalAlignment: Text.AlignVCenter; text: "日月火水木金土"[clock.date.getDay()] + "曜日"; color: root.ink; font { family: "Noto Sans CJK JP"; weight: Font.Medium; pixelSize: 32 } }
            }
            Repeater {
                model: [["hh", -463], ["mm", 463]]
                Anton {
                    required property var modelData
                    t: root.t
                    x: modelData[1] - width / 2; y: 7 - height / 2
                    text: Qt.formatTime(clock.date, modelData[0])
                    color: root.ink
                    font.pixelSize: 320
                }
            }
            Repeater {
                model: [[-204, -1, 56, 2], [148, -1, 56, 2], [-1, -236, 2, 88], [-1, 148, 2, 88]]
                Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: root.ink }
            }

            // Twelve squares at most: nobody can count a long password.
            Row {
                id: field
                x: -width / 2; y: 280
                height: 44
                spacing: 18
                Repeater { model: Math.min(12, root.typed); Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; color: root.ink } }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 44; color: root.ink; Rectangle { x: 2; y: 2; width: 5; height: 40; color: root.t.dark.acc } }
            }
            Column {
                x: -width / 2; y: 332
                spacing: 6
                Line { height: 26; font { pixelSize: 20; bold: false } color: "#3a4037"; text: "password · enter to unlock" + (root.layout ? " · " + root.layout.toLowerCase() : "") }
                // What went wrong stands on black: sulphur would be lost on the lamp.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    readonly property string text: [root.caps ? "caps lock is on" : "", root.message.toLowerCase()].filter(x => x).join(" · ")
                    visible: text
                    width: said.width + 28; height: 38
                    color: root.ink
                    Line { id: said; height: 38; width: Math.min(implicitWidth, 780); text: parent.text; color: root.t.dark.warn; font.pixelSize: 20 }
                }
            }
            Row {
                x: -width / 2; y: 460
                height: 40
                Mono { t: root.t; height: 40; text: root.user + "/index"; color: root.ink; font { pixelSize: 30; bold: true } }
                Rectangle { width: 24; height: 40; color: root.ink; Rectangle { x: 3; y: 32; width: 18; height: 4; color: root.t.dark.acc } }
            }
        }

        // The last lines of the picture, where a tape would write what it is.
        Rectangle {
            id: foot
            y: page.height - 44
            width: parent.width; height: 44
            color: root.c.bg
            Rectangle { width: parent.width; height: 1; color: root.c.line }
            component Word: Mono { t: root.t; height: 44; color: root.c.muted; font.pixelSize: 18 }
            Row {
                x: 24
                spacing: 12
                Repeater {
                    model: [["f1", "suspend", "suspend"], ["f2", "reboot", "reboot"], ["f3", "power off", "poweroff"]]
                    Row {
                        id: key
                        required property var modelData
                        readonly property bool armed: root.power === modelData[2]
                        spacing: 10
                        Key { t: root.t; anchors.verticalCenter: parent.verticalCenter; ink: key.armed ? root.c.warn : root.c.fg; on: key.armed; size: 16; text: key.modelData[0] }
                        Word { text: (key.armed ? "press again to " : "") + key.modelData[1] + "   "; color: key.armed ? root.c.warn : root.c.muted }
                    }
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: 24 }
                spacing: 40
                Word {
                    function time(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
                    width: Math.min(implicitWidth, 1000)
                    visible: !!root.player?.trackTitle
                    text: {
                        const p = root.player;
                        if (!p?.trackTitle) return "";
                        return (p.isPlaying ? "playing" : "paused") + " · " + p.trackTitle.replace(/\s+/g, " ").slice(0, 70).toLowerCase()
                            + (p.positionSupported && p.lengthSupported && p.length > 0 ? ` · ${time(p.position)} of ${time(p.length)}` : "");
                    }
                    // A player does not announce that time passes.
                    Timer { interval: 1000; repeat: true; running: !!root.player?.isPlaying; onTriggered: root.player.positionChanged() }
                }
                Word { visible: root.notices > 0; color: root.c.fg; text: root.notices === 1 ? "1 notification" : root.notices + " notifications" }
            }
        }
    }
}
