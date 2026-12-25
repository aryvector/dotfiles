import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The same pair of eyes in every band, nearer in each; the last one
// is one eye. The wound between them holds the time and sixteen cells for the word. The picture is somebody's, see
// wallpapers/others/README.md; without it one of the theme's stands there. Night by day too: she only comes out of the dark.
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
    readonly property var c: t.dark

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // White type needs its dark ground from the first frame, whatever comes of the pictures.
    Rectangle { anchors.fill: parent; color: root.c.void }

    component Burnt: Dot { t: root.t; color: root.c.ink; cast: 3; height: 44; font.pixelSize: 32 }
    component Dim: Burnt { color: root.c.dim }

    Item {
        x: Math.round((root.width - width * root.unit) / 2); y: Math.round((root.height - height * root.unit) / 2)
        width: 2560; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        Picture {
            anchors.fill: parent
            sourceSize: Qt.size(2560, 1440)
            from: ["file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/torn/lock.jpg", root.t.dir + "art/lock.jpg"]
        }

        Row {
            x: 1310; y: 24
            Burnt { height: 64; font.pixelSize: 48; text: root.user + "/index" }
            Burnt { height: 64; font.pixelSize: 48; text: "_"; color: root.c.acid }
            Dim { height: 64; font.pixelSize: 48; text: root.login ? " · log in" : " · locked" }
        }
        Burnt { x: 56; y: 168; text: When.date(clock.date, "ddd d MMM", root.t.monthFirst).toLowerCase() + " " + "日月火水木金土"[clock.date.getDay()] + "曜日" }
        Column {
            x: 2110; y: 278
            Row { visible: !!root.layout; Dim { width: 90; text: "keys" } Burnt { text: root.layout.toLowerCase(); width: Math.min(implicitWidth, 330) } }
            Row { Dim { width: 90; text: "caps" } Burnt { text: root.caps ? "on" : "off" } }
            Burnt { visible: !root.login; text: root.notices === 0 ? "nothing new" : root.notices === 1 ? "1 waiting" : root.notices + " waiting" }
            Row { visible: !!root.player?.trackTitle; Dim { width: 90; text: "music" } Burnt { width: Math.min(implicitWidth, 330); text: (root.player?.trackTitle ?? "").replace(/\s+/g, " ") } }
            Row { visible: !!root.player?.trackTitle; Dim { width: 90; text: "f4" } Burnt { text: root.player?.isPlaying ? "pause" : "play" } Dim { text: "  f5 " } Burnt { text: "next" } }
        }

        // ---- the counter
        Counter { x: 97; y: 508; t: root.t; size: 288; ink: root.c.ink; cut: "#000000"; digits: [When.hour(clock.date, root.t.twelve), Qt.formatTime(clock.date, "mm")]; half: When.half(clock.date, root.t.twelve) }

        // ---- the word: sixteen cells. Nobody can count a longer one.
        Item {
            x: 1040; y: 532
            Burnt { height: 56; font.pixelSize: 48; width: 1200; text: root.user }
            Row {
                y: 72
                spacing: 12
                Repeater {
                    model: 16
                    Item {
                        id: cell
                        required property int index
                        width: 64; height: 76
                        Rectangle { x: 6; y: 6; width: 64; height: 76; color: "#000000"; opacity: 0.45 }
                        Rectangle { anchors.fill: parent; color: cell.index === Math.min(15, root.typed) && root.typed < 16 ? root.c.ink : "#000000" }
                        Rectangle { visible: cell.index < root.typed; anchors.centerIn: parent; width: 24; height: 24; color: root.c.ink }
                    }
                }
            }
            // What went wrong stands on a plate of light, so that nobody misses it.
            Rectangle {
                id: said
                readonly property string text: [root.caps ? "caps lock is on" : "", root.message.toLowerCase()].filter(x => x).join(" · ")
                visible: text
                y: 166
                width: Math.min(words.implicitWidth, 1180) + 24; height: 44
                color: root.c.plate
                Dot { id: words; t: root.t; x: 12; height: 44; width: parent.width - 24; text: said.text; color: root.c.onPlate; font.pixelSize: 32 }
            }
            Row {
                visible: !said.visible
                y: 166
                Burnt { text: "type the word" } Dim { text: " · " } Burnt { text: "enter" } Dim { text: root.login ? " logs in · " : " unlocks · " } Burnt { text: "esc" } Dim { text: " clears" }
            }
        }

        // ---- the void at the left
        Column {
            visible: !root.login
            x: 40; y: 792
            spacing: 2
            Repeater {
                model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                Item {
                    id: key
                    required property var modelData
                    readonly property bool armed: root.power === modelData[2]
                    width: 240; height: 44
                    Rectangle { visible: key.armed; x: -10; width: 246; height: 44; color: root.c.plate }
                    Dim { cast: key.armed ? 0 : 3; color: key.armed ? "#8f0a16" : root.c.dim; text: key.modelData[0] }
                    Burnt { x: 50; cast: key.armed ? 0 : 3; color: key.armed ? root.c.onPlate : root.c.ink; text: key.armed ? "press again" : key.modelData[1] }
                }
            }
        }
    }
}
