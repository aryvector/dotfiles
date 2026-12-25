import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. A login at a terminal on the left, somebody in a room full of
// machines on the right. In 1/1440 of the screen height.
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
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property string folder: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/wired/"
    readonly property date since: new Date()

    component Quiet: Mono { t: root.t; color: root.c.muted; font.pixelSize: 14 }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.c.bg }

    Item {
        width: 2560; height: 1440
        anchors.centerIn: parent
        scale: root.unit

        Item {
            x: 976
            width: 2560 - x + (root.width / root.unit - 2560) / 2; height: 1440
            clip: true
            Image {
                id: picture
                property bool own: false        // the drawing that comes with the theme
                // The room has its face on the right already, the others have theirs in the middle.
                x: (root.light || own ? 784 : 0) - 976
                width: 2560; height: 1440
                source: own ? root.t.dir + (root.light ? "day.png" : "night.png") : root.folder + (root.light ? "street-light.png" : "room.png")
                sourceSize.width: 640
                smooth: false
                fillMode: Image.PreserveAspectCrop
                onStatusChanged: if (status === Image.Error && !own) own = true
            }
        }

        Row {
            x: 160; y: 64
            component Word: Mono { t: root.t; color: root.c.fg; font { pixelSize: 20; bold: true } }
            Word { text: root.user }
            Word { text: "/"; color: root.c.acc }
            Word { text: "index" }
            Word { text: "_"; color: root.c.acc }
        }
        Quiet {
            x: 160; y: 124
            lineHeight: 24; lineHeightMode: Text.FixedHeight
            text: root.login ? "[  ok  ] system is up\n[ wait ] nobody is logged in" : [`[ lock ] screen locked at ${When.time(root.since, root.t.twelve)}`, `[  ok  ] the session of ${root.user} is still running`,
                root.notices ? `[ ${String(root.notices).padStart(3)}  ] unread notification${root.notices === 1 ? "" : "s"}` : "[  ok  ] no new notifications"].join("\n")
        }

        Row {
            x: 144; y: 368
            component Figure: Dot { t: root.t; color: root.c.fg; font.pixelSize: 320; height: 320; verticalAlignment: Text.AlignVCenter }
            id: figures
            Figure { text: When.hour(clock.date, root.t.twelve) }
            Figure { text: ":"; color: root.c.tone }
            Figure { text: Qt.formatTime(clock.date, "mm") }
        }
        Dot { t: root.t; anchors { left: figures.right; leftMargin: 10 } y: 580; text: When.half(clock.date, root.t.twelve); color: root.c.tone; font.pixelSize: 64 }
        Dot {
            t: root.t
            x: 160; y: 704
            text: ["日", "月", "火", "水", "木", "金", "土"][clock.date.getDay()] + "曜日 · " + When.date(clock.date, "ddd d MMM yyyy", root.t.monthFirst).toLowerCase()
            color: root.c.fg
            font.pixelSize: 32
        }

        // ---- the login
        Quiet { x: 160; y: 814; width: 784; text: "// login: " + root.user; font.letterSpacing: 1.1 }
        Rectangle {
            x: 160; y: 848
            width: 784; height: 80
            color: root.c.bg
            border { width: root.typed ? 2 : 1; color: root.c.acc }
            Row {
                x: 24
                height: parent.height
                Dot { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "password > "; color: root.c.acc; font.pixelSize: 32 }
                // Twenty at most, so nobody can count a long password.
                Repeater { model: Math.min(20, root.typed); Item { width: 24; height: 80; Rectangle { anchors.centerIn: parent; width: 12; height: 12; color: root.c.fg } } }
                Item { width: 8; height: 1 }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 32; color: root.c.acc }
            }
        }
        Column {
            x: 160; y: 944
            width: 784
            spacing: 12
            Row {
                Mono { t: root.t; visible: root.caps; text: "caps lock is on"; color: root.c.acc; font.pixelSize: 14 }
                Quiet { text: (root.caps ? "" : "caps lock off") + (root.layout ? " · keys " + root.layout : "") + " · " }
                Key { t: root.t; c: root.c; keys: ["enter"]; label: root.login ? "logs in" : "unlocks" }
            }
            Mono { t: root.t; visible: text; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 4; lineHeight: 1.3; text: root.message ? "> " + root.message.toLowerCase() : ""; color: root.c.fg }
        }

        // ---- the foot
        Dashes { x: 160; y: 1275; width: 784; height: 1; color: root.c.muted }
        Quiet {
            id: song
            function time(s) { return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
            readonly property var p: root.player
            x: 160; y: 1298
            width: 784 - (skips.visible ? skips.width + 20 : 0)
            text: root.login ? "" : !p?.trackTitle ? "nothing is playing" : (p.isPlaying ? "playing" : "paused") + " · " + p.trackTitle.replace(/\s+/g, " ").slice(0, 40).toLowerCase()
                + (p.positionSupported && p.lengthSupported && p.length > 0 ? ` · ${time(Math.min(p.position, p.length))} of ${time(p.length)}` : "")
            // A player does not announce that time passes.
            Timer { interval: 1000; repeat: true; running: !!song.p?.isPlaying; onTriggered: song.p.positionChanged() }
        }
        Row {
            id: skips
            visible: !root.login && !!song.p?.trackTitle
            x: 944 - width; y: 1294
            spacing: 20
            Key { t: root.t; c: root.c; keys: ["f4"]; label: song.p?.isPlaying ? "pause" : "play" }
            Key { t: root.t; c: root.c; keys: ["f5"]; label: "next" }
        }
        Row {
            visible: !root.login
            x: 160; y: 1334
            spacing: 24
            Repeater {
                model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                Key {
                    required property var modelData
                    t: root.t; c: root.c
                    keys: [modelData[0]]
                    label: root.power === modelData[2] ? "press again to " + modelData[1] : modelData[1]
                    lit: root.power === modelData[2]
                }
            }
        }
    }
}
