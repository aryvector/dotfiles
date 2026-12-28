import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. It is the desktop without its windows: the same picture, the hour cut out of
// the figure, and a window that burns and asks for the password. Each letter is an eye that opens. This runs beside the shell: no part
// that asks Look or a service can be used.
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

    readonly property var c: Object.assign({}, t.dark, light ? t.light : {})
    readonly property var about: t.hung[light ? "light" : "dark"]
    // The login screen has only the first pair. greeter/install.sh looks for the names here: ghost.jpg, ghost-light.jpg
    readonly property string file: about.file
    readonly property bool hangs: wall.status === Image.Ready      // else the words stand on black

    // Placed as on the desktop (Desktop.qml), so nothing jumps when it opens.
    readonly property bool tall: height > width
    readonly property real unit: Math.max(0.1, tall ? width / 1480 : Math.min(height / 1440, width / 2000))      // the surface begins with no size, and a drawing without an end takes all the memory
    readonly property real grown: Math.max(width / Math.max(1, wall.implicitWidth), height / Math.max(1, wall.implicitHeight))
    readonly property real wallW: wall.implicitWidth * grown
    readonly property real wallH: wall.implicitHeight * grown
    readonly property real wallX: Math.round(Math.max(width - wallW, Math.min(0, width / 2 - wallW * (about.mid ?? 1280) / 2560)))
    readonly property real wallY: Math.round(Math.max(height - wallH, Math.min(0, height * 0.45 - wallH * (about.eye ?? 0.45))))
    readonly property real scaleOf: Math.max(wallW / 2560, wallH / 1440)
    function across(x) { return wallX + wallW / 2 + (x - 1280) * scaleOf }
    readonly property var spot: { const s = about.clock; return s ? { x: across(s[0] - s[2] / 2), y: wallY + wallH / 2 + (s[1] - s[3] / 2 - 720) * scaleOf, w: s[2] * scaleOf, h: s[3] * scaleOf } : null }
    // Not where the window stands: some figures have their black low.
    readonly property bool cut: hangs && !!spot && spot.x > 0 && spot.y > 0 && spot.x + spot.w < width && spot.y + spot.h * 1.2 < (tall ? height - 760 * unit : ask.y * unit)

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.c.ink }
    Image {
        id: wall
        x: root.wallX; y: root.wallY; width: root.wallW; height: root.wallH
        source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/" + root.t.dir.split("/").slice(-2)[0] + "/" + encodeURIComponent(root.file)
    }
    component Hour: Digits { t: root.t; core: root.c.core; hours: When.hour(clock.date, root.t.twelve); minutes: Qt.formatTime(clock.date, "mm"); half: When.half(clock.date, root.t.twelve) }
    Hour { visible: root.cut; x: root.spot?.x ?? 0; y: root.spot?.y ?? 0; wide: root.spot?.w ?? 1; high: root.spot?.h ?? 1 }

    Item {
        id: page
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property color ink: root.tall || root.about.plate || !root.hangs ? root.c.onGround : root.c.sky
        readonly property real edge: !root.tall && root.about.side === "right" ? width - 670 : 70

        Item {        // upright the figure fills the width
            visible: root.tall
            x: -10; y: parent.height - 760; width: parent.width + 20; height: 770
            Sheet { anchors.fill: parent; fill: root.c.ground; off: 9; seed: 5 }
            Grain { anchors.fill: parent; much: 0.4 }
        }
        Item {        // a loud picture: no words on it without a ground
            visible: !root.tall && !!root.about.plate
            x: words.x - 36; y: words.y - 30; width: words.width + 72; height: words.height + 60
            Sheet { anchors.fill: parent; fill: root.c.ground; off: 7; seed: 8 }
            Grain { anchors.fill: parent; much: 0.4 }
        }
        Column {
            id: words
            x: page.edge; y: root.tall ? page.height - 712 : 88
            Item { visible: !root.cut; width: 480; height: root.t.twelve ? 206 : 170; Hour { flat: true; ink: page.ink; wide: 480; high: 150 } }
            Title { t: root.t; size: root.cut ? 76 : 43; wild: 0.8; text: When.date(clock.date, root.cut ? "dddd" : "dddd d MMMM", root.t.monthFirst).toLowerCase(); ink: page.ink }
            Big { visible: root.cut; t: root.t; size: 42; text: When.date(clock.date, "d MMMM", root.t.monthFirst).toLowerCase(); color: page.ink }
        }

        // ---- who is it?
        Win {
            id: ask
            t: root.t; c: root.c
            active: true
            title: root.login ? "log in" : "locked"
            size: 60; head: 70; seed: 11
            width: 772; height: head + 296
            x: root.tall ? page.width - width - 34 : Math.max(24, Math.min(page.width - width - 24, (root.hangs ? root.across(root.about.mid ?? 1280) : root.width / 2) / root.unit - width / 2))
            y: page.height - (root.tall ? 150 : root.login ? 104 : 88) - height
            Big { t: root.t; size: 38; x: 26; y: 10; width: 700; text: root.user; color: root.c.fg }
            Say { t: root.t; x: 27; y: 64; width: 700; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 35; lineHeightMode: Text.FixedHeight; text: root.message ? root.message[0].toUpperCase() + root.message.slice(1) : "Your password, please."; color: root.message ? root.c.hot : root.c.muted }
            Field {
                c: root.c
                hot: true
                x: 24; y: 138; width: 708; height: 76
                Row {
                    x: 14; height: parent.height
                    spacing: 6
                    // Eighteen at most, so nobody can count a long password.
                    Repeater { model: Math.min(18, root.typed); Eye { required property int index; c: root.c; r: 15; count: 2; seed: index + 2; socket: root.c.steps !== ""; anchors.verticalCenter: parent.verticalCenter } }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 5; height: 42; color: root.c.steps ? root.c.acc : root.c.hot }
                }
            }
            Key { id: enter; t: root.t; c: root.c; x: 26; y: 228; cap: "enter"; label: root.login ? "starts the desktop" : "opens" }
            Say { t: root.t; size: 24; anchors { right: parent.right; rightMargin: 26 } y: 231; width: Math.min(implicitWidth, parent.width - enter.width - 80); color: root.caps ? root.c.hot : root.c.muted
                text: root.caps ? "caps lock is on" : [root.login || !root.notices ? "" : root.notices + (root.notices === 1 ? " message" : " messages"), root.layout].filter(word => word).join(", ") }
        }

        // ---- the ground, where the bar is: the power, and the song with its keys. Upright the song has a line of its own.
        Item {
            id: ground
            visible: !root.login
            y: page.height - height; width: page.width; height: root.tall ? 128 : 64
            readonly property var c: Object.assign({}, root.c, { card: root.c.groundCard, line: root.c.groundCard, fg: root.c.onGround, hot: root.c.groundHot })
            Face { anchors { fill: parent; leftMargin: -6; rightMargin: -6; bottomMargin: -6 } c: root.c; ink: true }
            Row {
                x: 40; y: 11
                spacing: 34
                Repeater {
                    model: [["F1", "sleep", "suspend"], ["F2", "restart", "reboot"], ["F3", "shut down", "poweroff"]]
                    Key { required property var modelData; t: root.t; c: ground.c; lit: root.power === modelData[2]; cap: modelData[0]; label: lit ? "again: " + modelData[1] : modelData[1] }
                }
            }
            Row {
                id: song
                function time(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
                function clean(text, most) { return (text ?? "").replace(/\s+/g, " ").slice(0, most) }
                readonly property var p: root.login ? null : root.player
                readonly property bool timed: !!p?.trackTitle && p.positionSupported && p.lengthSupported && p.length > 0
                visible: !!p?.trackTitle
                anchors { right: parent.right; rightMargin: 40 }
                y: root.tall ? 75 : 11
                spacing: 28
                Sign { anchors.verticalCenter: parent.verticalCenter; name: "tape"; size: 32; ink: root.c.groundHot }
                Say { t: root.t; height: 42; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, 760); text: [song.clean(song.p?.trackTitle, 100), song.clean(song.p?.trackArtist, 60)].filter(word => word).join(", "); color: root.c.onGround; opacity: song.p?.isPlaying ? 1 : 0.7 }
                Say { visible: song.timed; t: root.t; size: 24; height: 42; verticalAlignment: Text.AlignVCenter; text: song.timed ? `${song.time(Math.min(song.p.position, song.p.length))} of ${song.time(song.p.length)}` : ""; color: root.c.groundMuted }
                Key { t: root.t; c: ground.c; cap: "F4"; label: song.p?.isPlaying ? "pause" : "play" }
                Key { t: root.t; c: ground.c; cap: "F5"; label: "next" }
                // A player does not announce that time passes.
                Timer { interval: 1000; repeat: true; running: !!song.p?.isPlaying; onTriggered: song.p.positionChanged() }
            }
        }
    }
}
