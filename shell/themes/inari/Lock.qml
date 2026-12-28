import QtQuick
import QtQuick.Effects
import Quickshell
import "cut.js" as Shapes
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The moon over the city, and she waits on the wall. Each letter is one stroke
// through the moon, with the light on the last. It is night in both looks. This runs beside the shell: no part that asks Look or a
// service can be used.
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

    readonly property var c: t.dark        // it is night here in both looks
    readonly property bool tall: height > width
    readonly property real unit: Math.max(0.1, tall ? width / 1480 : Math.min(height / 1440, width / 2000))      // the surface begins with no size, and a drawing without an end takes all the memory
    // greeter/install.sh looks for these names here: moon.jpg, city-night.png, stand.png
    readonly property string pictures: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/inari/pieces/"

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Rectangle { anchors.fill: parent; color: root.t.dark.bg }

    Item {
        id: page
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        clip: true

        // ---- the sky. It fills the screen, and what is cut off is not the moon, which stands at 0.66 of its width and 0.41 of its height.
        readonly property real skyW: Math.max(width, height * 16 / 9)
        readonly property real skyH: skyW * 9 / 16
        readonly property real skyX: Math.max(width - skyW, Math.min(0, width * (root.tall ? 0.5 : 0.66) - skyW * 0.66))
        readonly property real k: skyW / 2560
        readonly property real moonX: skyX + 1690 * k
        readonly property real moonY: 590 * k
        readonly property real wall: height - 132        // the top of the wall she stands on

        Image { id: sky; x: page.skyX; width: page.skyW; height: page.skyH; source: root.pictures + "moon.jpg" }
        Item {        // without the picture: a moon of our own
            visible: sky.status !== Image.Ready
            x: page.moonX; y: page.moonY
            RectangularShadow { x: -210 * page.k; y: x; width: 420 * page.k; height: width; radius: width / 2; blur: 260 * page.k; color: "#c4501a"; opacity: 0.6 }
            Rectangle { x: -210 * page.k; y: x; width: 420 * page.k; height: width; radius: width / 2; color: "#e9c25a" }
        }

        // ---- every letter of the password is one stroke. Twelve at most, so nobody can count a long one.
        readonly property var strokes: [[-34, 0], [22, -30], [-8, 44], [58, 12], [-62, -20], [12, 70], [38, -52], [-24, 26], [74, -40], [-46, -58], [4, -14], [-78, 34]]
        Repeater {
            model: Math.min(page.strokes.length, root.typed)
            Slash {
                required property int index
                readonly property bool newest: index === (root.typed - 1) % page.strokes.length
                readonly property real a: page.strokes[index][0] * Math.PI / 180
                readonly property real far: (330 + index % 6 * 14) * page.k
                readonly property real midX: page.moonX - Math.sin(a) * page.strokes[index][1] * page.k
                readonly property real midY: page.moonY + Math.cos(a) * page.strokes[index][1] * page.k
                x1: midX - Math.cos(a) * far; y1: midY - Math.sin(a) * far; x2: midX + Math.cos(a) * far; y2: midY + Math.sin(a) * far
                thick: newest ? 11 : 7
                Star { visible: parent.newest; x: parent.far + 20; y: 0; r: 90; rotation: -parent.rotation; Rectangle { x: -9; y: -9; width: 18; height: 18; radius: 9; color: "#ffffff" } }
            }
        }

        // ---- the city, and the wall
        Image {
            id: city
            width: Math.max(page.width, 2560); height: width * 733 / 2560
            x: (page.width - width) / 2; y: page.height - height
            smooth: false
            source: root.pictures + "city-night.png"
        }
        Cut {
            visible: city.status !== Image.Ready
            y: page.wall
            readonly property int many: Math.ceil(page.width / 124)
            path: "M0 160V0" + Array.from({ length: many }, (_, i) => `H${i * 124 + 76}L${i * 124 + 86} 34H${i * 124 + 114}L${i * 124 + 124} 0`).join("") + "V160Z"
            fill: "#1b1216"
        }
        Item {
            y: page.wall
            Cut { path: Shapes.leaves(page.width, 40, 14, 5); fill: "#b0182a" }
            Cut { path: Shapes.leaves(page.width, 34, 14, 9, true); fill: "#7d1020" }
        }
        Image { x: Math.max(880, ask.x - 300); y: page.wall - height; width: 196; height: 248; smooth: false; source: root.pictures + "stand.png" }

        // ---- the hour, cut in two
        Item {
            x: root.tall ? 40 : 68; y: 70
            Sliced { x: 21; t: root.t; size: 430; ink: root.c.over; text: { const h = When.hour(clock.date, root.t.twelve); return root.t.twelve || h.length > 1 ? h : "0" + h } }
            Sliced { x: 86; y: 342; t: root.t; size: 430; ink: root.c.over; text: Qt.formatTime(clock.date, "mm") }
            Big { visible: text; t: root.t; x: 540; y: 600; size: 70; text: When.half(clock.date, root.t.twelve); color: root.c.over }
            Big { x: 52; y: 726; t: root.t; size: 56; text: When.date(clock.date, "dddd d MMMM", root.t.monthFirst); color: root.c.over; style: Text.Outline; styleColor: "#a0000000" }
        }

        // ---- who is it?
        Item {
            id: ask
            width: 826; height: 76
            x: root.tall ? (page.width - width) / 2 : Math.max(1100, Math.min(page.width - width - 44, page.moonX - 400)); y: page.height - (root.tall ? 580 : 430)
            Slab { anchors.fill: parent; lean: 26; fill: root.c.bg; ink: root.c.line; thick: sky.status === Image.Ready ? 0 : 1.5; opacity: 0.92 }
            Slash { x1: 10; y1: 82; x2: 810; y2: 78; thick: 7 }
            Big { t: root.t; x: 50; y: -54; width: 740; size: 62; text: root.user; color: root.c.over; style: Text.Outline; styleColor: "#a0000000" }
            Sign { x: 54; y: 22; size: 32; name: "lock"; ink: root.c.fg; hole: root.c.bg }
            Say { id: word; t: root.t; x: 110; anchors.verticalCenter: parent.verticalCenter; size: 28; width: Math.min(implicitWidth, root.typed ? 180 : 660); text: root.typed ? "password" : root.message || "password"; color: root.message && !root.typed ? root.c.acc : root.c.muted }
            Repeater {
                model: Math.min(12, root.typed)
                Slash { required property int index; x1: 300 + 38 * index; y1: 56; x2: x1 + 20; y2: 20; thick: 8 }
            }
            Say {
                t: root.t; size: 24; x: 50; y: 94; width: 740; style: Text.Outline; styleColor: "#c0000000"
                color: root.caps || root.typed && root.message ? "#ff7a80" : "#d8c8c0"
                text: [root.typed ? root.message : "", root.caps ? "caps lock is on" : "", root.login ? "enter starts the desktop" : "", root.login || !root.notices ? "" : root.notices + (root.notices === 1 ? " message" : " messages"), root.layout].filter(word => word).join(", ")
            }
        }

        // ---- the song, in a plate at the foot of the wall
        Item {
            id: song
            function time(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
            function clean(text, most) { return (text ?? "").replace(/\s+/g, " ").slice(0, most) }
            readonly property var p: root.login ? null : root.player
            readonly property bool timed: !!p?.trackTitle && p.positionSupported && p.lengthSupported && p.length > 0
            visible: !!p?.trackTitle
            x: 100; y: page.height - 144
            Slab { x: 8; y: 8; width: 786; height: 70; lean: 26; fill: root.c.red }
            Slab { width: 786; height: 70; lean: 26; fill: root.c.bg }
            Big { t: root.t; x: 44; y: -46; width: 720; size: 52; text: song.clean(song.p?.trackTitle, 100); color: root.c.over; style: Text.Outline; styleColor: "#a0000000" }
            Say { t: root.t; x: 44; height: 70; verticalAlignment: Text.AlignVCenter; size: 28; width: keys.x - 60; text: song.clean(song.p?.trackArtist, 60) || (song.p?.isPlaying ? "" : "paused"); color: root.c.fg }
            Row {
                id: keys
                x: 764 - width; height: 70
                spacing: 12
                Say { visible: song.timed; t: root.t; size: 23; rightPadding: 8; height: 70; verticalAlignment: Text.AlignVCenter; text: song.timed ? `${song.time(Math.min(song.p.position, song.p.length))} / ${song.time(song.p.length)}` : ""; color: root.c.muted }
                Repeater {
                    model: [["F4", song.p?.isPlaying ? "pause" : "play"], ["F5", "next"]]
                    Row {
                        required property var modelData
                        height: 70
                        spacing: 8
                        Say { t: root.t; size: 22; height: 70; verticalAlignment: Text.AlignVCenter; text: parent.modelData[0]; color: root.c.muted }
                        Sign { anchors.verticalCenter: parent.verticalCenter; size: 24; name: parent.modelData[1]; ink: root.c.fg }
                    }
                }
            }
            // A player does not announce that time passes.
            Timer { interval: 1000; repeat: true; running: !!song.p?.isPlaying; onTriggered: song.p.positionChanged() }
        }

        // ---- the way out, each with its key
        Repeater {
            model: root.login ? [] : [["F1", "sleep", "suspend", "moon"], ["F2", "restart", "reboot", "again"], ["F3", "shut down", "poweroff", "off"]]
            Item {
                id: way
                required property var modelData
                required property int index
                readonly property bool on: root.power === modelData[2]
                x: page.width - 316 + index * 96; y: page.height - 126; width: 60; height: 120
                Slab { visible: way.on; x: -18; y: -10; width: 90; height: 66; lean: 18; lit: true; fill: root.c.lit }
                Sign { x: 6; size: 46; name: way.modelData[3]; ink: "#fbf4ea"; hole: way.on ? root.c.lit : "#0a0507"; spot: way.on ? root.c.onLit : "#ff2a34" }
                Say { t: root.t; size: 22; y: 60; x: -10; width: 76; horizontalAlignment: Text.AlignHCenter; text: way.modelData[0]; color: "#d8c8c0" }
                Say { visible: way.on; t: root.t; size: 24; y: -52; x: page.width - 40 - way.x - width; text: way.modelData[0] + " again: " + way.modelData[1]; color: "#ffffff"; style: Text.Outline; styleColor: "#c0000000" }
            }
        }
    }
}
