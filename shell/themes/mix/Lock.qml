import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When
import "signs.js" as Signs

// Draws the lock screen; ../../lock.qml takes the keys. She stands in the scene before the hour and asks who is there. Each
// letter of the word is a heart. In 1/1440 of the screen height. This runs beside the shell: no part that asks Look can be used.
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
    readonly property var c: Object.assign({}, t.dark, light ? t.light : {})
    readonly property int look: light ? 1 : 0
    readonly property var scene: t.pictures[t.picture]
    readonly property string folder: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/mix/"

    component Pic: Image { property string name; source: name ? Qt.resolvedUrl(`art/${root.light ? "day" : "night"}/${name}.png`) : ""; width: 2 * implicitWidth; height: 2 * implicitHeight; smooth: false }
    component Plate: Rectangle { color: root.t.dark.bg; border { width: 2; color: root.t.dark.acc } }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.c.deep }
    Image { anchors.fill: parent; source: `${root.folder}place/${root.scene.place[root.look]}.png`; fillMode: Image.PreserveAspectCrop; smooth: false }

    Item {
        width: 2560; height: 1440
        anchors.centerIn: parent
        scale: root.unit

        // ---- the hour
        Item {
            readonly property string minute: Qt.formatTime(clock.date, "mm")
            readonly property string hour: root.t.twelve ? String(clock.date.getHours() % 12 || 12) : Qt.formatTime(clock.date, "HH")
            x: 130; y: 92
            Repeater {
                model: [...Signs.put([...parent.hour], root.light, 22, 0), ...Signs.put([...parent.minute], root.light, 22, 200)]
                Pic { required property var modelData; name: "hour-" + modelData[0]; x: 2 * (modelData[1] - (root.light ? 24 : 46)); y: 2 * (modelData[2] - (root.light ? 24 : 46)) }
            }
        }
        Image {
            id: her
            source: `${root.folder}her/${root.scene.her[root.look]}.png`
            x: 2560 - width; y: 1440 - height
            width: 2 * implicitWidth; height: 2 * implicitHeight
            smooth: false
        }

        // ---- what she asks, and the word
        Item {
            x: 96; y: 1112
            width: 1800; height: 226
            BorderImage {
                readonly property int out: root.light ? 4 : 32
                x: -out; y: -out
                width: parent.width + (root.light ? 16 : 64); height: parent.height + (root.light ? 16 : 64)
                source: Qt.resolvedUrl(`art/${root.light ? "day" : "night"}/paper.png`)
                border { left: root.light ? 44 : 116; right: root.light ? 44 : 116; top: root.light ? 44 : 116; bottom: root.light ? 44 : 116 }
                horizontalTileMode: BorderImage.Repeat; verticalTileMode: BorderImage.Repeat
                smooth: false
            }
            Pic { id: tag; readonly property int size: Math.max(72, Math.min(312, 24 * Math.ceil((name_.width / 2 + 44) / 24))); name: "tag" + size; x: 36; y: -52 }
            Hand { id: name_; x: 76; y: -38; width: Math.min(implicitWidth, 520); text: root.user; color: root.c.litFg }
            Hand {
                readonly property string said: root.message ? root.message.toLowerCase() : "is that you? tell me our word."
                x: 52; y: 26; width: 1700
                size: said.length < 60 ? 24 : 18
                wrapMode: Text.Wrap; maximumLineCount: 2
                text: said; color: root.c.paperFg
            }
            Row {
                x: 46; y: 116
                spacing: 2
                // Twenty at most, so nobody can count a long password.
                Repeater { model: Math.min(20, root.typed); Pic { name: "heart18-1" } }
                Rectangle { y: 8; width: 20; height: 30; color: root.c.paperFg }
            }
            Mono { t: root.t; x: 54; y: 184; width: 1700; color: root.c.paperSoft; text: ["enter opens", root.layout ? "keys " + root.layout : "", root.notices ? `${root.notices} line${root.notices === 1 ? "" : "s"} came in for you` : "", When.date(clock.date, "dddd d MMMM", root.t.monthFirst).toLowerCase()].filter(part => part).join(", ") }
            Plate { visible: root.caps; anchors { right: parent.right; rightMargin: 40 } y: 112; width: warn.width + 32; height: 44; color: root.t.dark.lit; Mono { id: warn; t: root.t; anchors.centerIn: parent; text: "caps lock is on"; color: root.t.dark.ink } }
        }

        // ---- the song, and its keys
        Plate {
            id: song
            function time(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
            readonly property var p: root.login ? null : root.player
            visible: !!p?.trackTitle
            x: 96; y: 926
            width: 760; height: 126
            Sign { x: 18; y: 20; name: song.p?.isPlaying ? "note" : "pause"; ink: root.t.dark.acc }
            Mono { t: root.t; x: 50; y: 12; width: 690; text: (song.p?.trackTitle ?? "").replace(/\s+/g, " ").slice(0, 100); color: root.t.dark.fg }
            Mono { t: root.t; x: 50; y: 42; width: 500; text: (song.p?.trackArtist ?? "").replace(/\s+/g, " ").slice(0, 60); color: root.t.dark.muted }
            Mono { t: root.t; anchors { right: parent.right; rightMargin: 20 } y: 42; color: root.t.dark.muted; text: !song.p?.trackTitle || !song.p.positionSupported || !song.p.lengthSupported || !(song.p.length > 0) ? "" : `${song.time(Math.min(song.p.position, song.p.length))} of ${song.time(song.p.length)}` }
            Row {
                x: 50; y: 82
                spacing: 24
                Key { t: root.t; c: root.t.dark; keys: ["f4"]; label: song.p?.isPlaying ? "pause" : "play" }
                Key { t: root.t; c: root.t.dark; keys: ["f5"]; label: "next" }
            }
            // A player does not announce that time passes.
            Timer { interval: 1000; repeat: true; running: !!song.p?.isPlaying; onTriggered: song.p.positionChanged() }
        }
        // ---- the power
        Plate {
            visible: !root.login
            anchors.right: parent.right; anchors.rightMargin: 96
            y: 1112
            width: 500; height: 226
            Column {
                x: 24; y: 24
                spacing: 20
                Repeater {
                    model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                    Key {
                        required property var modelData
                        readonly property bool asked: root.power === modelData[2]
                        t: root.t; c: root.t.dark; lit: asked
                        keys: [modelData[0]]; label: asked ? "press again to " + modelData[1] : modelData[1]
                    }
                }
            }
        }
    }
}
