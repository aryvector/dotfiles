import QtQuick
import Quickshell
import "../../services/when.js" as When
import "gfx.js" as Gfx
import "skin.js" as Skin

// Draws the lock screen, the cover of the issue; ../../lock.qml takes the keys. Everything in 1/1440 of the screen height.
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
    readonly property var s: Skin.of(t, light)
    readonly property date since: new Date()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // A line of the cover: a label and what somebody says.
    component Line: Rectangle {
        id: line
        property string label
        property string text
        width: words.width + 36; height: 58
        color: root.s.bg
        border { width: 3; color: root.s.fg }
        Row {
            id: words
            x: 18
            height: parent.height
            spacing: 14
            Mono { height: parent.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; font { pixelSize: 16; bold: true; letterSpacing: 0.96 } text: "// " + line.label }
            Serif { width: Math.min(implicitWidth, 700); height: parent.height; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 26; text: line.text }
        }
    }
    component Power: Row {
        property string key
        property string label
        property string what
        readonly property bool armed: root.power === what
        spacing: 10
        Key { s: root.s; text: parent.key; on: parent.armed }
        Mono { height: 34; verticalAlignment: Text.AlignVCenter; s: root.s; color: parent.armed ? root.s.accText : root.s.fg; font { pixelSize: 16; bold: parent.armed } text: parent.armed ? "press again to " + parent.label : parent.label }
    }

    Rectangle { anchors.fill: parent; color: root.s.bg }

    Item {
        id: page
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        // Without the picture the cover prints the day.
        Item {
            anchors.fill: parent
            visible: cover.status !== Image.Ready
            Lines { anchors.fill: parent; path: Gfx.focus; box: Qt.size(1000, 400); ink: root.s.fg; opacity: 0.9 }
            Dots { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 560; grow: true; most: 5; ink: root.s.fg; opacity: 0.3 }
            Inked {
                x: 1000; y: 540
                s: root.s
                size: 330
                edge: 20
                drop: 20
                text: "日月火水木金土"[clock.date.getDay()] + "曜日"
            }
        }
        // Somebody's picture, see wallpapers/others/README.md.
        Image {
            id: cover
            anchors.fill: parent
            source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/manga/lock.jpg"
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }

        Row {
            x: 80; y: 66
            spacing: 18
            Inked { s: root.s; size: 34; edge: 5; text: root.user + "/index_"; fill: root.s.fg }
            Rectangle {
                y: 5
                width: issue.implicitWidth + 24; height: 28
                color: root.s.acc
                Mono { id: issue; anchors.centerIn: parent; s: root.s; color: root.s.black; font { pixelSize: 16; bold: true } text: `${clock.date.getMonth() + 1}月${clock.date.getDate()}日号` }
            }
            Rectangle {
                y: 5
                width: day.implicitWidth + 24; height: 28
                color: root.s.fg
                Mono { id: day; anchors.centerIn: parent; s: root.s; color: root.s.bg; font { pixelSize: 16; bold: true; letterSpacing: 0.96 } text: When.date(clock.date, "ddd d MMM yyyy", root.t.monthFirst).toLowerCase() }
            }
        }
        Inked { id: hour; x: 70; y: 126; s: root.s; size: 300; edge: 12; drop: 14; text: When.hour(clock.date, root.t.twelve) + Qt.formatTime(clock.date, ":mm") }
        Inked { visible: text; x: hour.x + hour.width + 34; y: 176; s: root.s; size: 84; edge: 7; text: When.half(clock.date, root.t.twelve) }

        Column {
            x: 80; y: 470
            spacing: 12
            Line {
                visible: !root.login
                label: "waiting"
                text: root.notices === 0 ? "No notifications." : root.notices === 1 ? "One notification, kept folded." : root.notices + " notifications, kept folded."
            }
            Line {
                visible: !!root.player?.trackTitle
                label: root.player?.isPlaying ? "playing" : "paused"
                text: (root.player?.trackTitle ?? "").replace(/\s+/g, " ").slice(0, 70)
            }
            Row {
                visible: !!root.player?.trackTitle
                spacing: 10
                Repeater {
                    model: [["F4", root.player?.isPlaying ? "pause" : "play"], ["F5", "next"]]
                    Rectangle {
                        id: hint
                        required property var modelData
                        width: words.width + 24; height: 50
                        color: root.s.bg
                        border { width: 3; color: root.s.fg }
                        Row {
                            id: words
                            x: 12; y: 8
                            spacing: 10
                            Key { s: root.s; text: hint.modelData[0] }
                            Mono { height: 34; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 16; text: hint.modelData[1] }
                        }
                    }
                }
            }
        }

        Column {
            x: page.width - 127 - 170; y: 101
            Repeater {
                model: ["お", "か", "え", "り"]
                Item {
                    required property string modelData
                    width: 170; height: 173
                    Inked { s: root.s; size: 170; edge: 11; fill: root.s.acc; ink: root.s.black; text: parent.modelData }
                }
            }
        }
        Tag { x: page.width - 127 - 85 - width / 2; y: 930; s: root.s; text: "welcome back" }

        Rectangle { x: 96; y: pass.y + 16; width: pass.width; height: pass.height; color: root.s.acc }
        Rectangle {
            id: pass
            x: 80; y: page.height - 400
            width: 860; height: 280
            color: root.s.bg
            border { width: 5; color: root.s.fg }
            Tag { s: root.s; spot: true; text: (root.login ? "log in" : "locked " + When.time(root.since, root.t.twelve)) + " · type the password" }
            Dela { x: 40; y: 58; width: 780; elide: Text.ElideRight; s: root.s; font.pixelSize: 60; text: root.user }
            Rectangle {
                x: 40; y: 142
                width: 780; height: 76
                color: root.s.bg
                border { width: 4; color: root.s.fg }
                Row {
                    x: 24
                    height: parent.height
                    spacing: 18
                    // Twelve at most: nobody can count a long password.
                    Repeater { model: Math.min(12, root.typed); Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; radius: 13; color: root.s.fg } }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 44; color: root.s.accText }
                }
                Rectangle {
                    anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                    width: enter.implicitWidth + 24; height: 40
                    color: root.s.acc
                    Mono { id: enter; anchors.centerIn: parent; s: root.s; color: root.s.black; font { pixelSize: 17; bold: true } text: "enter ↵" }
                }
            }
            Mono {
                x: 40; y: 234
                width: 780
                s: root.s
                color: root.message ? root.s.accText : root.s.muted
                font { pixelSize: 17; bold: !!root.message }
                text: root.message.toLowerCase() || (root.layout ? root.layout + " · " : "") + (root.caps ? "caps lock on" : "caps lock off")
            }
        }
        Rectangle {
            visible: !root.login
            anchors { right: parent.right; rightMargin: 80; bottom: parent.bottom; bottomMargin: 44 }
            width: keys.width + 36; height: 58
            color: root.s.bg
            border { width: 3; color: root.s.fg }
            Row {
                id: keys
                x: 18; y: 12
                spacing: 28
                Power { key: "F1"; label: "sleep"; what: "suspend" }
                Power { key: "F2"; label: "restart"; what: "reboot" }
                Power { key: "F3"; label: "shut down"; what: "poweroff" }
            }
        }
    }
}
