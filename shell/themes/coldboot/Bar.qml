import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The upper panel of the old desktop: the three menus, three programs, the song in the middle, two red eyes, what is worth a
// look, the date and the time. The lower one is Tasks.qml.
Face {
    id: root
    required property var t
    c: Object.assign({}, t.dark, Look.light ? t.light : {})
    property var bar: null                // its window, for what it opens; without one it is only a picture
    readonly property string name: bar?.screen?.name ?? ""
    readonly property real unit: Math.min((bar?.screen?.height ?? 1440) / 1440, (bar?.screen?.width ?? 2560) / 2000)
    // The desktop of this screen: it says where the pointer is, and which small windows stand on it.
    property var part: null
    readonly property var desk: part?.object ?? null
    // The list of parts does not tell when one is new, and the desktop can come after the bar.
    Timer { interval: 200; repeat: true; triggeredOnStart: true; running: !!root.bar && !root.part; onTriggered: root.part = Themes.parts.find(part => part.name === "Desktop" && part.props.modelData === root.bar.screen) ?? null }
    property point pointer: Qt.point(width / 2, 700)
    // What does not fit gives way: first the words of the weather, then the three programs. The song takes what is left.
    readonly property real over: menus.width + programs.wide + meters.width + end.width + 40 - width
    readonly property real room: width - left.width - end.width - meters.width - eyes.width - 60
    readonly property int letter: 28      // the writing of both panels, a little smaller than in the windows
    property int tight: 0
    onOverChanged: if (over > 0 && tight < 2) tight++; else if (over < -420 && tight > 0) tight--

    height: 46
    Rectangle { y: 44; width: parent.width; height: 2; color: root.c.edge }
    HoverHandler { onPointChanged: root.pointer = point.position }
    Connections { target: root.desk; ignoreUnknownSignals: true; function onPointerChanged() { root.pointer = Qt.point(root.desk.pointer.x / root.unit, root.desk.pointer.y / root.unit) } }

    component Word: MouseArea {
        id: word
        property string text
        property bool on: false
        width: name.implicitWidth + 24; height: 44
        hoverEnabled: true
        Rectangle { anchors.fill: parent; visible: word.on || word.containsMouse; color: word.on ? root.c.lit : root.c.ghost }
        Mono { id: name; t: root.t; size: root.letter; x: 12; anchors.verticalCenter: parent.verticalCenter; text: word.text; color: word.on ? root.c.litFg : root.c.fg }
    }
    Folders { id: paths }
    Loader { id: places; active: !!root.bar; sourceComponent: Places { t: root.t; c: root.c; bar: root.bar; folders: paths } }

    Row {
        id: left
        height: 44
        Row {
            id: menus
            Item { width: 46; height: 44; Sign { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "flake"; ink: root.c.acc } MouseArea { anchors.fill: parent; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') } }
            Word { text: "Applications"; on: Command.open && root.name === Hyprland.focusedMonitor?.name; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
            Word { id: where; text: "Places"; on: places.item?.visible ?? false; onClicked: places.item?.toggle(where, true) }
            Word { text: "System"; on: Busy.sheet === "config" && Busy.sheetScreen === root.name; onClicked: Busy.toggle("config") }
        }
        Row {
            id: programs
            readonly property real wide: 24 + 3 * 48
            visible: root.tight < 2
            leftPadding: 24
            height: 44
            Repeater {
                model: [["term", "terminal", [Settings.terminal]], ["folder", "files", ["xdg-open", paths.home]], ["globe", "browser", ["sh", "-c", 'exec gtk-launch "$(xdg-settings get default-web-browser)"']]]
                MouseArea {
                    id: program
                    required property var modelData
                    readonly property string word: modelData[1]
                    width: 48; height: 44
                    hoverEnabled: true
                    onContainsMouseChanged: meters.item?.tip.over(program, containsMouse)
                    onClicked: Command.start(modelData[2])
                    Rectangle { visible: program.containsMouse; anchors.fill: parent; color: root.c.ghost }
                    Art { anchors.centerIn: parent; name: program.modelData[0]; size: 1 }
                }
            }
        }
    }

    // The song, and how far it is.
    MouseArea {
        id: song
        readonly property string word: Media.playing ? "pause" : "play on"
        visible: Media.here && root.room > 320
        width: Math.min(title.implicitWidth + 212, 700, root.room); height: 44
        x: 2 * Math.round(Math.max(left.width + 24, Math.min((root.width - width) / 2, eyes.x - width - 24)) / 2)
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        opacity: Media.playing ? 1 : 0.6
        onContainsMouseChanged: meters.item?.tip.over(song, containsMouse)
        onClicked: event => Marks.click("song", event)
        BarRun { id: run; height: 0; color: "transparent" }
        Rectangle { visible: song.containsMouse; anchors.fill: parent; color: root.c.ghost }
        Art { x: 8; anchors.verticalCenter: parent.verticalCenter; name: Media.playing ? "s-note" : "s-pause"; night: !!root.c.night }
        Mono { id: title; t: root.t; size: root.letter; x: 48; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, song.width - 212); text: Media.title; color: root.c.fg }
        Level { c: root.c; x: title.x + title.width + 16; y: 12; width: 136; value: run.part; high: false }
    }

    Eyes { id: eyes; anchors.right: meters.left; anchors.rightMargin: 8; y: 2; at: Qt.point(root.pointer.x - x - 40, root.pointer.y - 22) }
    Loader {
        id: meters
        anchors.right: end.left
        height: 44
        active: !!root.bar
        sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; letter: root.letter; tight: root.tight > 0; height: 44 }
    }
    MouseArea {
        id: end
        anchors.right: parent.right
        width: day.width + hour.width + 40; height: 44
        hoverEnabled: true
        enabled: !!root.bar
        onClicked: Busy.toggle("dashboard")
        Rectangle { visible: end.containsMouse; anchors.fill: parent; color: root.c.ghost }
        Mono { id: day; t: root.t; size: root.letter; x: 10; anchors.verticalCenter: parent.verticalCenter; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.fg }
        Mono { id: hour; t: root.t; size: root.letter; bold: true; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: Settings.time(clock.date); color: root.c.fg }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Loader { active: !!root.bar; sourceComponent: Tasks { t: root.t; c: root.c; letter: root.letter; screen: root.bar.screen; unit: root.unit; desk: root.desk; visible: root.visible } }
}
