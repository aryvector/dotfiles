import QtQuick
import Quickshell
import "plate.js" as Plate
import "skin.js" as Skin
import "words.js" as Words
import "../../services/when.js" as When

// Draws the lock screen, a page with one line of picture; ../../lock.qml takes the keys. Everything in 1/1440 of the screen height.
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

    component Power: Row {
        property string key
        property string label
        property string what
        readonly property bool armed: root.power === what
        spacing: 10
        Mono { height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: parent.armed ? root.s.accText : root.s.muted; text: parent.armed ? "press again to " + parent.label : parent.label }
        Key { s: root.s; text: parent.key; ink: parent.armed ? root.s.accText : root.s.fg; edge: parent.armed ? root.s.acc : root.s.muted }
    }

    Rectangle { anchors.fill: parent; color: root.s.bg }

    Item {
        id: page
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        // ---- the breadcrumb
        Mono {
            id: brand
            x: 88; y: 44
            s: root.s
            elide: Text.ElideNone
            textFormat: Text.StyledText
            font { pixelSize: 22; bold: true; letterSpacing: -0.2 }
            text: `${Words.escape(root.user)}<font color="${root.s.accText}">/</font>index<font color="${root.s.accText}">_</font>`
        }
        Crumbs { anchors { left: brand.right; leftMargin: 22; verticalCenter: brand.verticalCenter; verticalCenterOffset: 1 } s: root.s; size: 16; parts: ["", root.login ? "log in" : "locked"] }
        Mono {
            anchors { right: parent.right; rightMargin: 88; baseline: brand.baseline }
            s: root.s
            color: root.s.muted
            elide: Text.ElideNone
            textFormat: Text.StyledText
            readonly property string song: (root.player?.trackTitle ?? "").replace(/\s+/g, " ").slice(0, 60)
            text: root.login ? "" : "locked since " + When.time(root.since, root.t.twelve) + ` &nbsp;·&nbsp; notes ` + (root.notices ? `<font color="${root.s.accText}">${root.notices}</font>` : "0")
                + (song ? ` &nbsp;·&nbsp; ${Words.escape(song)} <font color="${root.s.accText}">${root.player.isPlaying ? "▸" : "‖"}</font> &nbsp;·&nbsp; f4 ${root.player.isPlaying ? "pauses" : "plays"}, f5 next` : "")
        }
        Rectangle { x: 88; y: 91; width: parent.width - 176; height: 2; color: root.s.fg }

        // ---- the day
        Text {
            x: 74; y: 150
            height: 258
            verticalAlignment: Text.AlignVCenter
            color: root.s.fg
            font { family: root.s.serif; pixelSize: 300; letterSpacing: -6 }
            renderType: Text.CurveRendering
            text: When.hour(clock.date, root.t.twelve) + Qt.formatTime(clock.date, ":mm")
        }
        Column {
            anchors { right: parent.right; rightMargin: 88 }
            y: 214
            width: 860
            Serif { width: parent.width; height: 40; horizontalAlignment: Text.AlignRight; s: root.s; font.pixelSize: 27; text: (When.half(clock.date, root.t.twelve) + " " + When.date(clock.date, "dddd, d MMMM", root.t.monthFirst)).trim().toLowerCase() + "." }
            Serif { width: parent.width; height: 40; horizontalAlignment: Text.AlignRight; s: root.s; color: root.s.muted; font.pixelSize: 27; text: root.login ? "nobody is logged in." : root.notices === 0 ? "no new notes." : root.notices === 1 ? "one note is waiting." : `${Words.number(root.notices)} notes are waiting.` }
        }

        // ---- the line of picture. It is somebody's, see wallpapers/others/README.md.
        Item {
            y: 480
            width: parent.width; height: 388
            clip: true
            Image {
                id: eyes
                anchors.fill: parent
                source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/index/lock.jpg"
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Image {
                visible: eyes.status !== Image.Ready
                anchors.horizontalCenter: parent.horizontalCenter
                source: Plate.mark(2560, 388, 16, root.s.fg, root.s.acc, [{ x: 760, w: 40 }, { x: 1060, w: 70 }, { x: 1420, w: 110 }], { x: 1624, y: 280, w: 230, h: 48 })
            }
            Rectangle { width: parent.width; height: 2; color: root.s.fg }
            Rectangle { y: 386; width: parent.width; height: 2; color: root.s.fg }
            TitleBox { x: 150; y: 36; s: root.s; size: 44; text: root.login ? "ログイン" : "施錠中" }
        }

        // ---- the password
        Section { x: 88; y: 985; width: 800; s: root.s; title: "password"; count: root.user }
        Rectangle {
            x: 88; y: 1031
            width: 800; height: 72
            color: root.s.card
            border { width: 1; color: root.s.acc }
            Row {
                x: 22
                height: parent.height
                spacing: 15
                // Twenty at most: nobody can count a long password.
                Repeater { model: Math.min(20, root.typed); Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 5; color: root.s.fg } }
                Rectangle { y: 48; width: 18; height: 3; color: root.s.accText }
            }
        }
        Row {
            x: 88; y: 1118
            height: 24
            spacing: 10
            component Say: Mono { height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted }
            Key { visible: !root.message; s: root.s; text: "enter" }
            Say { visible: !root.message; rightPadding: 10; text: root.login ? "log in" : "unlock" }
            Key { visible: !root.message; s: root.s; text: "esc" }
            Say { visible: !root.message; text: "clear" }
            Say { width: Math.min(implicitWidth, 700); visible: !!root.message; color: root.s.accText; text: root.message.toLowerCase() }
            Say { text: "·" }
            Say { color: root.caps ? root.s.accText : root.s.muted; text: root.caps ? "caps lock is on" : "caps lock is off" }
            Say { visible: !!root.layout; text: "·" }
            Say { visible: !!root.layout; text: "layout " + root.layout }
        }

        // ---- the foot
        Dash { x: 88; y: page.height - 80; width: parent.width - 176; ink: root.s.muted }
        Mono { x: 88; y: page.height - 64; height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: "no cookies · no tracking · this machine only" }
        Row {
            visible: !root.login
            anchors { right: parent.right; rightMargin: 88 }
            y: page.height - 64
            spacing: 28
            Power { key: "f1"; label: "sleep"; what: "suspend" }
            Power { key: "f2"; label: "restart"; what: "reboot" }
            Power { key: "f3"; label: "shut down"; what: "poweroff" }
        }
    }
}
