import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The hour stands in the moon and a window under it asks for the password: each
// letter is a flake. This runs beside the shell: no part that asks Look or a service can be used.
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

    readonly property bool tall: height > width
    readonly property real unit: tall ? Math.min(width / 1440, height / 2560) : Math.min(width / 2560, height / 1440)
    readonly property var c: Object.assign({}, t.dark, light ? t.light : {})
    readonly property string picture: "hiyuki.jpg"      // by name: greeter/install.sh looks here for what the login screen needs
    readonly property var about: t.pictures[picture] ?? {}

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: "#0b1440" }
    Image {       // cut as on the desktop (Desktop.qml), so nothing jumps when it opens
        id: wall
        readonly property real grown: Math.max(root.width / Math.max(1, implicitWidth), root.height / Math.max(1, implicitHeight))
        width: implicitWidth * grown; height: implicitHeight * grown
        x: Math.round(Math.max(root.width - width, Math.min(0, root.width / 2 - width * (root.about.mid ?? 1280) / 2560)))
        y: Math.round(Math.max(root.height - height, Math.min(0, root.height * 0.36 - height * (root.about.eye ?? 0.36))))
        source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/coldboot/" + root.picture
    }

    Item {
        id: page
        width: root.tall ? 1440 : 2560; height: root.tall ? 2560 : 1440
        anchors.centerIn: parent
        scale: root.unit
        readonly property int mid: root.tall ? 720 : 682        // the middle of the moon
        readonly property int low: root.tall ? 780 : 0

        // ---- the hour
        Label { t: root.t; size: 192; x: page.mid - width / 2; y: root.tall ? 1220 : 340; text: When.hour(clock.date, root.t.twelve) + ":" + Qt.formatTime(clock.date, "mm") }
        Label { t: root.t; size: 48; x: page.mid - width / 2; y: root.tall ? 1470 : 590; text: (root.t.twelve ? When.half(clock.date, true) + ", " : "") + When.date(clock.date, "dddd d MMMM", root.t.monthFirst).toLowerCase() }

        // ---- who is it?
        Win {
            t: root.t; c: root.c
            active: true
            x: page.mid - 380; y: 810 + page.low; width: 760; height: 462
            title: root.login ? "Log in" : "Locked"
            Art { x: 20; y: 16; name: "crystal"; size: 3 }
            Mono { t: root.t; size: 64; x: 146; y: 8; width: 580; text: root.user; color: root.c.fg }
            Mono { t: root.t; x: 148; y: 82; width: 580; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 36; lineHeightMode: Text.FixedHeight; text: root.message ? root.message[0].toUpperCase() + root.message.slice(1) : "Your password, please."; color: root.message ? root.c.hot : root.c.muted }
            Field {
                c: root.c
                x: 16; y: 198; width: 712; height: 64
                Row {
                    x: 14; height: parent.height
                    spacing: 6
                    // Twenty at most, so nobody can count a long password.
                    Repeater { model: Math.min(20, root.typed); Sign { anchors.verticalCenter: parent.verticalCenter; name: "flake"; ink: root.c.acc } }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 4; height: 34; color: root.c.hot }
                }
            }
            Key { t: root.t; c: root.c; x: 16; y: 278; cap: "enter"; label: "opens" }
            Mono { t: root.t; anchors { right: parent.right; rightMargin: 16 } y: 280; bold: root.caps; text: root.caps ? "caps lock is on" : root.layout ? "keyboard " + root.layout : ""; color: root.caps ? root.c.hot : root.c.muted }
            Rectangle { x: 16; y: 336; width: 712; height: 2; color: root.c.line }
            Art { x: 18; y: 352; name: root.login ? "s-key" : root.notices ? "s-bell" : "s-moon"; night: !!root.c.night }
            Mono { t: root.t; x: 62; y: 348; width: 660; text: root.login ? "The desktop starts after this." : root.notices ? root.notices + (root.notices === 1 ? " message came in" : " messages came in") : "No new messages."; color: root.c.fg }
        }

        // ---- the song, and its keys
        Win {
            id: song
            function time(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
            readonly property var p: root.login ? null : root.player
            readonly property bool timed: !!p?.trackTitle && p.positionSupported && p.lengthSupported && p.length > 0
            visible: !!p?.trackTitle
            t: root.t; c: root.c
            x: root.tall ? 84 : 1896; y: root.tall ? 2090 : 896; width: 620; height: 246
            title: "Music"
            Art { x: 14; y: 14; name: song.p?.isPlaying ? "s-note" : "s-pause"; night: !!root.c.night }
            Mono { t: root.t; bold: true; x: 58; y: 8; width: 530; text: (song.p?.trackTitle ?? "").replace(/\s+/g, " ").slice(0, 100); color: root.c.fg }
            Mono { t: root.t; x: 58; y: 46; width: song.timed ? 320 : 530; text: (song.p?.trackArtist ?? "").replace(/\s+/g, " ").slice(0, 60); color: root.c.muted }
            Mono { t: root.t; anchors { right: parent.right; rightMargin: 16 } y: 46; color: root.c.muted; text: song.timed ? `${song.time(Math.min(song.p.position, song.p.length))} of ${song.time(song.p.length)}` : "" }
            Level { visible: song.timed; c: root.c; high: false; x: 16; y: 92; width: 570; value: song.timed ? Math.min(1, song.p.position / song.p.length) : 0 }
            Row {
                x: 16; y: 128
                spacing: 28
                Key { t: root.t; c: root.c; cap: "F4"; label: song.p?.isPlaying ? "pause" : "play" }
                Key { t: root.t; c: root.c; cap: "F5"; label: "next" }
            }
            // A player does not announce that time passes.
            Timer { interval: 1000; repeat: true; running: !!song.p?.isPlaying; onTriggered: song.p.positionChanged() }
        }

        // ---- the power
        Win {
            visible: !root.login
            t: root.t; c: root.c
            x: root.tall ? 736 : 1896; y: root.tall ? 2090 : 1170; width: 620; height: 226
            title: "Off"
            Repeater {
                model: [["F1", "sleep", "suspend"], ["F2", "restart", "reboot"], ["F3", "shut down", "poweroff"]]
                Key {
                    required property var modelData
                    required property int index
                    readonly property bool asked: root.power === modelData[2]
                    t: root.t; c: root.c; lit: asked
                    x: 16; y: 8 + 50 * index
                    cap: modelData[0]; label: asked ? "press again to " + modelData[1] : modelData[1]
                }
            }
        }
    }
}
