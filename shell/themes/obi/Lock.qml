import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "Words.js" as Words
import "../../services/when.js" as When

// Draws the lock screen; ../../lock.qml takes the keys. The title page of the book: a double rule, the picture as a
// plate, and the band with the line for the password. Everything in 1/1440 of the screen height.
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

    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property color ink: t.dark.onObi
    readonly property real unit: Math.min(width / 2560, height / 1440)
    readonly property date since: new Date()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: root.c.bg }
    Item {
        id: page
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real extra: width - 2560
        readonly property real band: height - 434

        Rectangle { anchors { fill: parent; margins: 44 } color: "transparent"; border { width: 1; color: root.c.rule } }
        Rectangle { anchors { fill: parent; margins: 55 } color: "transparent"; border { width: 1; color: root.c.line } }

        Mono {
            t: root.t; x: 190; y: 148
            textFormat: Text.StyledText
            text: root.user.replace(/[<&]/g, "") + `/index<font color="${root.c.acc}">_</font>`
            color: root.c.fg
            font.pixelSize: 22
        }
        Mono { t: root.t; x: 356 + 13.2 * Math.max(0, root.user.length - 3); y: 148; text: root.login ? "log in" : "locked"; color: root.c.muted; font.pixelSize: 22 }
        Serif {
            t: root.t; x: 174; y: 250
            elide: Text.ElideNone
            renderTypeQuality: Text.VeryHighRenderTypeQuality
            text: When.hour(clock.date, root.t.twelve) + ":" + Qt.formatTime(clock.date, "mm")
            color: root.c.fg
            font { pixelSize: 400; letterSpacing: -10 }
            id: numerals
            transformOrigin: Item.TopLeft
            scale: Math.min(1, (root.t.twelve ? 840 : 960) / implicitWidth)
        }
        Serif { t: root.t; x: 190 + numerals.width * numerals.scale; y: 340; text: When.half(clock.date, root.t.twelve); color: root.c.fg; font { pixelSize: 84; italic: true } }
        Tate { x: 1350; y: 145; text: Words.day(clock.date); color: root.c.fg }
        Tate { x: 1258; y: 149; size: 34; gap: 0.3; weight: Font.Normal; text: Words.weekday(clock.date); color: root.c.muted }

        // The plate. The picture is somebody's, see wallpapers/others/README.md; without it the name of the theme is printed there.
        Rectangle {
            x: page.extra + 1540; y: 132
            width: 760; height: page.height - 430
            color: root.c.bg
            border { width: 1; color: root.c.rule }
            Text {
                visible: plate.status !== Image.Ready
                anchors.horizontalCenter: parent.horizontalCenter
                y: 80
                text: "帯"
                color: root.c.fg
                font { family: "Noto Serif CJK JP"; weight: Font.Medium; pixelSize: 560 }
            }
            Image {
                id: plate
                anchors { fill: parent; margins: 16 }
                source: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/obi/lock.jpg"
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: Image.AlignTop
                sourceSize: Qt.size(728 * root.unit * 1.2, 0)
                asynchronous: true
            }
        }

        // The band
        Rectangle {
            y: page.band
            width: page.width; height: 236
            color: root.t.dark.obi
            Serif { t: root.t; x: 190; y: 54; width: 500; height: 100; text: root.user; color: root.ink; font { pixelSize: 84; letterSpacing: -1.7 } }
            Mono {
                t: root.t; x: 190; y: 158
                readonly property int minutes: Math.max(0, Math.round((clock.date - root.since) / 60000))
                text: root.login ? "" : "locked at " + When.time(root.since, root.t.twelve) + (minutes > 119 ? ` · ${Math.floor(minutes / 60)} h ago` : minutes > 0 ? ` · ${minutes} min ago` : "")
                color: root.ink
                font { pixelSize: 17; letterSpacing: 0.7 }
            }

            Mono { t: root.t; x: 750; y: 42; text: root.login ? "// type to log in" : "// type to open"; color: root.ink; font { pixelSize: 16; letterSpacing: 1.3 } }
            Row {
                x: 750; y: 82
                height: 72
                spacing: 22
                // Fourteen at most: the line is full then, and nobody can count a long password.
                Repeater {
                    model: Math.min(14, root.typed)
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: root.ink }
                }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 3; height: 52; color: root.ink }
            }
            Rectangle { x: 750; y: 156; width: 760; height: 2; color: root.ink }
            Serif {
                t: root.t; x: 750; y: 174; height: 34; width: 760
                text: root.message ? root.message.slice(0, 1).toUpperCase() + root.message.slice(1) + "." : (root.login ? "Enter logs in" : "Enter opens") + ". Nothing is shown while you type."
                color: root.ink
                font { pixelSize: 22; italic: true; bold: !!root.message }
            }

            Column {
                anchors { right: parent.right; rightMargin: 190; verticalCenter: parent.verticalCenter }
                spacing: 10
                component Side: Mono { t: root.t; anchors.right: parent.right; width: Math.min(implicitWidth, 560); color: root.ink; font.pixelSize: 17 }
                Side { visible: text; text: root.layout }
                Side { text: root.caps ? "caps lock is on" : "caps lock off"; font.bold: root.caps }
                Side { visible: root.notices > 0; text: root.notices === 1 ? "1 slip waiting" : root.notices + " slips waiting" }
                Side { visible: !!root.player?.trackTitle; text: (root.player?.isPlaying ? "♪ " : "paused · ") + (root.player?.trackTitle ?? "").replace(/\s+/g, " ").toLowerCase() }
                Side { visible: !!root.player?.trackTitle; text: "F4 " + (root.player?.isPlaying ? "pause" : "play") + ", F5 next" }
            }
        }

        Mono {
            t: root.t; x: 190; y: page.height - 120
            text: When.date(clock.date, "dddd d MMMM yyyy", root.t.monthFirst).toLowerCase() + " · week " + Words.week(clock.date)
            color: root.c.muted
            font { pixelSize: 16; letterSpacing: 0.6 }
        }
        Row {
            visible: !root.login
            anchors { right: parent.right; rightMargin: 190 }
            y: page.height - 128
            spacing: 26
            Repeater {
                model: [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                Key {
                    required property var modelData
                    readonly property bool asks: root.power === modelData[2]
                    t: root.t
                    ink: root.c.fg; back: root.c.bg
                    faint: asks ? root.c.fg : root.c.muted
                    strong: asks
                    key: modelData[0]
                    label: asks ? "again: " + modelData[1] : modelData[1]
                }
            }
        }
    }
}
