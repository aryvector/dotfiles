import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services
import "places.js" as Places

// The last lines of the picture, where a tape keeps its switching noise: what the machine is doing, the workspaces with a
// pulse for every window, the windows of this one, and the meters.
Rectangle {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.current   // the workspace whose windows are listed
    property var chosen: null             // the window that is lit instead of the focused one
    property bool search: Command.open    // looking for something: the switcher or the launcher is open
    readonly property var front: Windows.front
    readonly property var lit: chosen ?? front
    readonly property var team: Windows.teams[shown] ?? null
    readonly property var windows: team?.windows ?? []
    // On an empty workspace the five that were used last, wherever they are.
    readonly property var reel: windows.length ? windows.slice(0, Places.MOST) : [].concat(...Windows.teams.map(team => team.windows)).sort((a, b) => Windows.age(a) - Windows.age(b)).slice(0, Places.AWAY)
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
        Row {
            id: transport
            visible: !Film.on
            readonly property var word: root.search ? ["search", "コマ送り"] : root.front ? ["play", "再生"] : ["pause", "一時停止"]
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: transport.word[0] === "search" ? 22 : 10; height: 14
                // ‖, ▶ or ◀▶, drawn: the font has them in three sizes.
                Repeater {
                    model: transport.word[0] === "pause" ? 2 : 0
                    Rectangle { required property int index; x: 1 + 5 * index; width: 3; height: 14; color: root.c.acc }
                }
                Shape {
                    visible: transport.word[0] !== "pause"
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeWidth: -1; fillColor: root.c.acc; PathSvg { path: transport.word[0] === "search" ? "M8 2L0 7L8 12z M14 2L22 7L14 12z" : "M0 2L10 7L0 12z" } }
                }
            }
            Word { text: transport.word[0] }
            Kana { anchors.verticalCenter: parent.verticalCenter; text: transport.word[1]; color: root.c.muted }
        }
        Row {       // the screen is recorded: the light of the machine and its counter
            visible: Film.on
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: root.c.acc }
            Word { text: Film.time; font.bold: true }
            Kana { anchors.verticalCenter: parent.verticalCenter; text: "録画"; color: root.c.muted }
            TapHandler { margin: 16; onTapped: Film.toggle() }
        }
    }

    Row {
        x: 326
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
                    onWheel: event => { const next = Windows.teams[Windows.current + (event.angleDelta.y < 0 ? 1 : -1)]; if (next) root.enter(next.id) }
                }
            }
        }
    }

    Row {
        x: Places.reel(root.cells.length - 9)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Repeater {
            model: root.reel
            Emblem {
                required property var modelData
                t: root.t
                w: modelData
                Rectangle { visible: parent.modelData === root.lit; y: 35; width: 32; height: 3; color: root.c.fg }
                MouseArea { anchors { fill: parent; topMargin: -16; bottomMargin: -16; leftMargin: -5; rightMargin: -5 } onClicked: Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${parent.modelData.address}" })`) }
            }
        }
    }
    Row {
        x: Places.middle(root.cells.length - 9, root.reel.length)
        height: parent.height
        spacing: 12
        Word { id: what; text: root.search ? Command.open ? "searching" : "super held" : root.lit ? Apps.of(root.lit).name.toLowerCase() : `nothing open on ${root.team?.mark ?? "this one"}`; color: root.lit && !root.search ? root.c.fg : root.c.muted; font.bold: root.lit && !root.search }
        Word {
            width: Math.min(implicitWidth, right.x - 30 - parent.x - x)
            text: root.lit && !root.search ? Apps.title(root.lit) : "· " + root.sum
            color: root.lit && !root.search ? root.c.muted : root.c.fg
        }
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: 28 }
        height: parent.height
        spacing: 26
        onWidthChanged: if (root.bar) Places.meters.end = width + 46
        Loader {
            height: parent.height
            active: root.bar
            visible: active
            sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; height: 64 }
        }
        Word { text: Qt.formatTime(clock.date, "hh:mm"); font { pixelSize: 22; bold: true } MouseArea { anchors { fill: parent; margins: -16 } enabled: root.bar; onClicked: Busy.toggle("dashboard") } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
