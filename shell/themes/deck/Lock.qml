import QtQuick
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

    readonly property var k: Object.assign({}, t, { c: light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: height / 1440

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
        property alias more: state.text
        width: 504; height: 44
        Dim { id: label; anchors.verticalCenter: parent.verticalCenter }
        M { id: words; anchors { left: label.right; leftMargin: 12; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, state.x - x - 12) }
        M { id: state; anchors { right: parent.right; verticalCenter: parent.verticalCenter } color: root.c.accText }
        Dash { k: root.k; y: 43; width: parent.width }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        width: root.width / root.unit
        height: 1440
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
            width: desk.x - 40 - x; height: feed.there ? 680 : 900
            Dial { visible: feed.settled && !feed.there; anchors.fill: parent; k: root.k; now: clock.date }
            Bracket { anchors.fill: parent; ink: root.c.acc; arm: 64; thick: 4 }
            Tag { k: root.k; y: -34; japanese: "施錠"; text: "locked" }
        }

        Rectangle {
            id: desk
            x: parent.width - 600
            width: 600; height: 1440
            color: root.c.bg
            Rectangle { width: 1; height: parent.height; color: root.c.line }

            M {
                x: 48; y: 54
                text: root.user.replace(/[<&]/g, "") + `<font color="${root.c.accText}">/</font>index<font color="${root.c.accText}">_</font>`
                textFormat: Text.StyledText
                font { pixelSize: 22; bold: true }
            }

            Head { x: 48; y: 158; title: "// local time"; kanji: "施錠"; more: "locked" }
            M { x: 40; y: 180; text: Qt.formatTime(clock.date, "HH:mm"); font { pixelSize: 150; bold: true; letterSpacing: -3 } }
            M { x: 48; y: 370; text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM").toLowerCase(); font.pixelSize: 22 }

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
                text: root.message.toLowerCase() || "enter unlocks · esc clears"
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

            Head { x: 48; y: 800; title: "// while you were away"; more: root.notices > 0 ? `<font color="${root.c.accText}">${root.notices}</font> held` : "quiet" }
            Column {
                x: 48; y: 836
                Entry { visible: root.notices > 0; label: "held"; text: root.notices === 1 ? "1 notification" : root.notices + " notifications"; more: "behind the bell" }
                Entry {
                    visible: !!root.player?.trackTitle
                    label: "audio"
                    text: (root.player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase()
                    more: root.player?.isPlaying ? "playing" : "paused"
                }
                Entry { visible: !root.notices && !root.player?.trackTitle; label: "nothing"; text: "needs you" }
            }

            Row {
                x: 48; y: 1348
                spacing: 8
                Repeater {
                    model: [["f1", "suspend", "suspend"], ["f2", "reboot", "reboot"], ["f3", "power off", "poweroff"]]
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
