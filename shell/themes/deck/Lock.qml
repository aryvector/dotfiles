import QtQuick
import "../../services/when.js" as When
import Quickshell

// Draws the lock screen; ../../lock.qml takes the keys. The eyes stand in the bracket on the left, the console on the
// right edge. Everything in 1/1440 of the screen height.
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

    readonly property var k: Object.assign({}, t, { c: light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: Math.min(height / 1440, width / 2000)

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }
    component Head: Item {
        id: head
        property alias title: title.text
        property string kanji
        property alias more: more.text
        width: 504; height: 30
        Dim { id: title; font { pixelSize: 14; letterSpacing: 1.12 } }
        Row {
            anchors.right: parent.right
            spacing: 8
            Jp { k: root.k; visible: text; text: head.kanji; anchors.verticalCenter: parent.verticalCenter }
            Dim { id: more; textFormat: Text.StyledText; anchors.verticalCenter: parent.verticalCenter; font { pixelSize: 14; letterSpacing: 1.12 } }
        }
        Dash { k: root.k; y: 30; width: parent.width }
    }
    component Entry: Item {
        property alias label: label.text
        property alias text: words.text
        property alias more: said.text
        width: 504; height: 44
        Dim { id: label; anchors.verticalCenter: parent.verticalCenter }
        M { id: words; anchors { left: label.right; leftMargin: 12; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, said.x - x - 12) }
        M { id: said; anchors { right: parent.right; verticalCenter: parent.verticalCenter } color: root.c.accText }
        Dash { k: root.k; y: 43; width: parent.width }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        Feed {
            id: feed
            anchors.fill: parent
            k: root.k
            light: root.light
            pixels: Qt.size(root.width, root.height)
            source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/deck/lock.jpg"
            hole: Qt.rect(sight.x, sight.y, sight.width, sight.height)
        }
        Item {
            id: sight
            x: Math.max(60, desk.x - 40 - 1480); y: feed.there ? 196 : 270
            width: desk.x - 40 - x; height: Math.min(width * 1.25, feed.there ? 680 : 900)
            Dial { visible: feed.settled && !feed.there; anchors.fill: parent; k: root.k; now: clock.date }
            Bracket { anchors.fill: parent; ink: root.c.acc; arm: 64; thick: 4 }
            Tag { k: root.k; y: -34; japanese: root.login ? "認証" : "施錠"; text: root.login ? "log in" : "locked" }
        }

        Rectangle {
            id: desk
            x: parent.width - 600
            width: 600; height: parent.height
            color: root.c.bg
            Rectangle { width: 1; height: parent.height; color: root.c.line }

            M {
                x: 48; y: 54
                text: root.user.replace(/[<&]/g, "") + `<font color="${root.c.accText}">/</font>index<font color="${root.c.accText}">_</font>`
                textFormat: Text.StyledText
                font { pixelSize: 22; bold: true }
            }

            Head { x: 48; y: 158; title: "// local time"; kanji: root.login ? "" : "施錠"; more: root.login ? "" : "locked" }
            M { id: time; x: 40; y: 180; text: When.time(clock.date, root.t.twelve).split(" ")[0]; font { pixelSize: 150; bold: true; letterSpacing: -3 } }
            Dim { anchors { left: time.right; leftMargin: 8; baseline: time.baseline } text: When.half(clock.date, root.t.twelve); font { pixelSize: 26; bold: true } }
            M { x: 48; y: 370; text: When.date(clock.date, "dddd d MMMM", root.t.monthFirst).toLowerCase(); font.pixelSize: 22 }

            Head { x: 48; y: 500; title: "// sign in"; kanji: "認証"; more: "user <b>" + root.user.replace(/[<&]/g, "") + "</b>" }
            Rectangle {
                x: 48; y: 543
                width: 504; height: 68
                color: "transparent"
                border { width: 2; color: note.bad ? root.c.warn : root.c.acc }
                Row {
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    // Sixteen at most: the field is full then, and nobody can count a long password.
                    Repeater { model: Math.min(16, root.typed); Rectangle { width: 14; height: 14; color: root.c.fg; anchors.verticalCenter: parent?.verticalCenter } }
                    Rectangle { width: 14; height: 30; color: root.c.acc }
                }
            }
            M {
                id: note
                readonly property bool bad: root.message !== "" && root.message !== "checking"
                x: 48; y: 624
                width: 504
                text: root.message.toLowerCase() || (root.login ? "enter logs in" : "enter unlocks") + " · esc clears"
                color: bad ? root.c.warn : root.c.muted
                font.bold: bad
                wrapMode: Text.Wrap; maximumLineCount: 3
            }
            Row {
                x: 48; y: 700
                spacing: 12
                Tag { k: root.k; visible: root.caps; warn: true; text: "caps lock on" }
                Dim { visible: !root.caps; text: "caps lock is off" }
                Dim { visible: root.layout; text: "· layout " + root.layout; width: Math.min(implicitWidth, 330) }
            }

            Head { visible: !root.login; x: 48; y: 800; title: "// while you were away"; more: root.notices > 0 ? `<font color="${root.c.accText}">${root.notices}</font> held` : "quiet" }
            Column {
                visible: !root.login
                x: 48; y: 836
                Entry { visible: root.notices > 0; label: "held"; text: root.notices === 1 ? "1 notification" : root.notices + " notifications"; more: "behind the bell" }
                Entry {
                    visible: !!root.player?.trackTitle
                    label: "audio"
                    text: (root.player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase()
                    more: root.player?.isPlaying ? "playing" : "paused"
                }
                Dim { visible: !!root.player?.trackTitle; height: 40; verticalAlignment: Text.AlignVCenter; text: "F4 " + (root.player?.isPlaying ? "pause" : "play") + ", F5 next" }
                Entry { visible: !root.notices && !root.player?.trackTitle; label: "nothing"; text: "needs you" }
            }

            Row {
                visible: !root.login
                x: 48; y: parent.height - 92
                spacing: 8
                Repeater {
                    model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                    Rectangle {
                        required property var modelData
                        readonly property bool asked: root.power === modelData[2]
                        width: 162; height: 44
                        color: asked ? root.c.warn : "transparent"
                        border { width: 1; color: asked ? root.c.warn : root.c.muted }
                        M {
                            anchors.centerIn: parent
                            text: parent.asked ? "press again" : parent.modelData[0] + " " + parent.modelData[1]
                            color: parent.asked ? root.c.onWarn : root.c.fg
                            font { pixelSize: 14; bold: parent.asked }
                        }
                    }
                }
            }
        }
    }
}
