import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services
import "places.js" as Places

// The last lines of the picture, where a tape keeps its switching noise: the workspaces with a pulse for every window, the
// windows of this one, what plays or is recorded, and the meters.
Rectangle {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.currentOn(bar?.screen?.name)   // the workspace whose windows are listed
    property var chosen: null             // the window that is lit instead of the focused one
    property bool search: Command.open    // looking for something: the switcher or the launcher is open
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property var lit: chosen ?? front
    readonly property var team: Windows.teams[shown] ?? null
    readonly property var windows: team?.windows ?? []
    // On an empty workspace the five that were used last, wherever they are.
    readonly property int most: Math.max(3, Math.min(14, Math.floor((right.x - reel_.x - 460) / 42)))      // so many are drawn
    readonly property var reel: windows.length ? windows.slice(0, most) : [].concat(...Windows.teams.map(team => team.windows)).sort((a, b) => Windows.age(a) - Windows.age(b)).slice(0, 5)
    readonly property int all: Windows.teams.reduce((n, team) => n + team.windows.length, 0)
    readonly property int spaces: Windows.teams.filter(team => team.windows.length).length
    readonly property string sum: all ? `${all} ${all === 1 ? "window" : "windows"} on ${spaces} ${spaces === 1 ? "workspace" : "workspaces"}` : "no window is open"
    // Nine places, and after them the special ones and those beyond nine that exist.
    readonly property var cells: [...Array.from({ length: 9 }, (_, i) => ({ id: i + 1, mark: String(i + 1) })), ...Windows.teams.filter(team => team.id < 1 || team.id > 9)]

    height: 64
    color: c.bg

    function enter(id) {
        Windows.enter(Windows.teams.find(team => team.id === id) ?? { to: String(id) });
    }


    component Word: Mono { t: root.t; anchors.verticalCenter: parent?.verticalCenter; color: root.c.fg }

    // By day the page ends here with a rule.
    Rectangle { visible: Look.light; width: parent.width; height: 1; color: root.c.fg }

    Row {
        x: 28
        height: parent.height
        spacing: 30
        Row {
            anchors.verticalCenter: parent.verticalCenter
            Word { text: Quickshell.env("USER").slice(0, 14) + "/index"; font { bold: true; letterSpacing: -0.3 } }
            Word { text: "_"; color: root.c.cursor; font.bold: true }
            TapHandler { onTapped: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }
    }

    Row {
        id: spaces_
        x: 250
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: root.cells
            Rectangle {
                id: cell
                required property int index
                required property var modelData
                readonly property var team: Windows.teams.find(team => team.id === modelData.id) ?? null
                readonly property int many: team?.windows.length ?? 0
                readonly property bool here: root.team?.id === modelData.id
                readonly property color ink: here ? root.t.dark.onAcc : many ? root.c.fg : root.c.muted
                width: 46; height: 44
                color: here ? root.c.acc : over.hovered ? root.c.ghost : "transparent"
                Dashes { visible: !cell.here; height: parent.height; color: root.c.line }
                Dashes { visible: !cell.here && cell.index === root.cells.length - 1; x: 45; height: parent.height; color: root.c.line }
                Word { anchors.verticalCenter: undefined; anchors.horizontalCenter: parent.horizontalCenter; y: cell.many ? 6 : 12; text: cell.modelData.mark; color: cell.ink; font.bold: cell.here }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 30
                    spacing: 3
                    Repeater { model: Math.min(6, cell.many); Rectangle { width: 3; height: 8; color: cell.ink } }
                }
                HoverHandler { id: over }
                MouseArea {
                    anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
                    onClicked: root.enter(cell.modelData.id)
                }
            }
        }
    }

    Row {
        id: reel_
        x: spaces_.x + spaces_.width + 20
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Repeater {
            model: root.reel
            Emblem {
                required property var modelData
                t: root.t
                w: modelData
                Rectangle { visible: parent.modelData === root.lit; y: 35; width: 32; height: 3; color: root.c.fg }
                MouseArea {
                    anchors { fill: parent; topMargin: -16; bottomMargin: -16; leftMargin: -5; rightMargin: -5 }
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: event => event.button === Qt.LeftButton ? Windows.go(parent.modelData) : event.button === Qt.MiddleButton ? Windows.close(parent.modelData) : choices.item?.ask(parent.modelData, parent)
                }
            }
        }
    }
    Loader { id: choices; active: !!root.bar; sourceComponent: Choices { t: root.t; c: root.c; bar: root.bar } }
    // ---- what it is, and at the other end of the same room the song: it takes only what the title leaves
    readonly property var room: [middle.x, right.width + 46]
    onRoomChanged: if (bar?.screen) Places.plates[bar.screen.name] = room
    Row {
        id: middle
        readonly property real space: right.x - 30 - x
        x: reel_.x + reel_.width + (root.reel.length ? 24 : 0)
        height: parent.height
        spacing: 12
        Word { id: what; text: root.search ? Command.open ? "searching" : "super held" : root.lit ? Apps.of(root.lit).name.toLowerCase() : `nothing open on ${root.team ? Windows.called(root.team) : "this one"}`; color: root.lit && !root.search ? root.c.fg : root.c.muted; font.bold: root.lit && !root.search }
        Word {
            id: title
            width: Math.max(0, Math.min(implicitWidth, middle.space - x - (song.visible ? song.width + 30 : 0)))
            text: root.lit && !root.search ? Apps.title(root.lit) : "· " + root.sum
            color: root.lit && !root.search ? root.c.muted : root.c.fg
        }
    }

    Item {
        id: song
        readonly property real most: Math.min(420, middle.space - Math.min(260, what.width + 12 + title.implicitWidth) - 30)
        visible: !!root.bar && (Film.on || Media.here)
        x: right.x - 30 - width
        width: Film.on ? film.width : Math.min(most, words.implicitWidth + 24)
        height: parent.height
        Row {       // the screen is recorded: the light of the machine and its counter
            id: film
            visible: Film.on
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: root.c.acc }
            Word { text: Film.time; font.bold: true }
            Kana { anchors.verticalCenter: parent.verticalCenter; text: "録画"; color: root.c.muted }
            TapHandler { margin: 16; onTapped: Film.toggle() }
        }
        Item {
            visible: !Film.on
            anchors.fill: parent
            opacity: Media.playing ? 1 : 0.5
            // ▶ or ‖, drawn: the font has them in three sizes.
            Shape {
                anchors.verticalCenter: parent.verticalCenter
                width: 12; height: 14
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: root.c.acc; PathSvg { path: Media.playing ? "M0 0L12 7L0 14z" : "M0 0H4V14H0z M7 0H11V14H7z" } }
            }
            Serif { id: words; t: root.t; x: 24; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x; text: [Media.title, Media.artist].filter(part => part).join(" · ").toLowerCase(); color: root.c.fg; font.pixelSize: 18 }
            MouseArea { anchors { fill: parent; leftMargin: -14; rightMargin: -14 } onClicked: Media.toggle() }
        }
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: 28 }
        height: parent.height
        spacing: 26
        Loader {
            height: parent.height
            active: root.bar
            visible: active
            sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; height: 64 }
        }
        Word {
            height: parent.height; verticalAlignment: Text.AlignVCenter
            text: Settings.date(clock.date, "ddd d MMM").toLowerCase()
            color: root.c.muted
            TapHandler { enabled: !!root.bar; margin: 10; onTapped: Busy.toggle("dashboard") }
        }
        // Next to the time at the outer end, so nothing that comes or goes in the bar moves it.
        Emblem {
            visible: !!root.bar
            anchors.verticalCenter: parent.verticalCenter
            t: root.t
            app: ({ emblem: "settings", name: "config" })
            on: Busy.sheet === "config"
            MouseArea { anchors { fill: parent; margins: -10 } onClicked: Busy.toggle("config") }
        }
        Word {
            height: parent.height; verticalAlignment: Text.AlignVCenter
            text: Settings.time(clock.date)
            font { pixelSize: 22; bold: true }
            TapHandler { enabled: !!root.bar; margin: 10; onTapped: Busy.toggle("dashboard") }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
