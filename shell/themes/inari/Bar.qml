import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "cut.js" as Shapes

// The ground she runs on, 42 high: nine cuts are the workspaces, then the programs, the mask that opens the launcher, and at the
// other end the state of things, the date and the hour. The mask is large while the desktop is empty.
Item {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    property var bar: null                // its window, for what it opens
    readonly property string name: bar?.screen?.name ?? ""
    readonly property var team: Windows.teams[Windows.currentOn(name)] ?? null
    readonly property var front: Windows.frontOn(name)
    readonly property bool empty: Windows.bare.includes(name)
    // Two sides, and the mask in the middle: neither may reach it.
    readonly property real side: width / 2 - 130
    property bool tight: false            // little room: first the words of the weather and the vpn go
    readonly property real over: meters.width + end.width - side
    onOverChanged: if (over > 0) tight = true; else if (over < -320) tight = false

    // What stands higher than the bar: the windows beside it get the clicks.
    Region {
        id: slab
        item: ground
        Region { item: mask }
    }
    onVisibleChanged: if (visible && bar) bar.mask = slab
    Component.onCompleted: if (visible && bar) bar.mask = slab
    Component.onDestruction: if (bar?.mask === slab) bar.mask = null

    Item {
        id: ground
        anchors.bottom: parent.bottom
        width: parent.width; height: 42
        // Leaves lie on it.
        Item {
            y: 0
            visible: root.empty
            Cut { path: Shapes.leaves(ground.width, Math.round(ground.width / 90), 90, 5); fill: "#b0182a" }
            Cut { path: Shapes.leaves(ground.width, Math.round(ground.width / 120), 60, 9, true); fill: "#7d1020" }
        }
        Rectangle { anchors.fill: parent; color: root.c.ground }
        Rectangle { width: parent.width; height: 2; color: root.c.red }

        Row {
            id: left
            height: 42
            leftPadding: 14
            Repeater {
                model: [...Array.from({ length: 9 }, (_, i) => i + 1), ...Windows.teams.map(team => team.id).filter(id => id < 1 || id > 9)]
                MouseArea {
                    id: space
                    required property int modelData
                    readonly property var team: Windows.teams.find(team => team.id === modelData) ?? null
                    readonly property bool here: !!team && team === root.team
                    readonly property bool full: here || (team?.windows.length ?? 0) > 0
                    readonly property bool known: modelData >= 1 && modelData <= 9
                    readonly property string word: Windows.called(modelData)
                    width: known ? 31 : other.implicitWidth + 20; height: 42
                    hoverEnabled: true
                    onContainsMouseChanged: meters.item?.tip.over(space, containsMouse)
                    onClicked: Windows.enter(team ?? { to: String(modelData) })
                    Slash { visible: space.known && space.here; x1: 4; y1: 38; x2: 27; y2: 5; thick: 8 }
                    Cut { visible: space.known && !space.here; path: `M10 32L24 11L${space.full ? 21 : 17} 25Z`; fill: space.containsMouse ? root.c.acc : space.full ? root.c.onGround : root.c.sleeps }
                    Say { id: other; visible: !space.known; t: root.t; anchors.centerIn: parent; size: 21; text: space.known ? "" : Windows.called(space.modelData, true); color: space.here ? root.c.acc : root.c.onGround }
                }
            }
            Item { width: 22; height: 1 }
            Repeater {
                model: ScriptModel { values: apps.names.slice(0, Math.max(3, Math.floor((root.side - 340) / 52))) }
                MouseArea {
                    id: tile
                    required property string modelData
                    readonly property var one: apps.all[modelData] ?? { app: { emblem: "", name: " " }, windows: [] }
                    readonly property bool on: root.front !== null && one.windows.includes(root.front)
                    readonly property string word: one.app.name.toLowerCase()
                    width: 52; height: 42
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onContainsMouseChanged: meters.item?.tip.over(tile, containsMouse)
                    onClicked: event => {
                        const list = [...one.windows].sort((a, b) => Windows.age(a) - Windows.age(b));
                        if (event.button === Qt.LeftButton) return !list.length ? Command.run(one.entry) : Windows.go(list.includes(root.front) ? list[list.length - 1] : list[0]);
                        if (!list.length) return;
                        if (event.button === Qt.MiddleButton) Windows.close(list[0]); else choices.item?.ask(list[0], tile);
                    }
                    Slab { visible: tile.on || tile.containsMouse; anchors.centerIn: parent; width: 46; height: 36; lean: 8; lit: tile.on; fill: tile.on ? root.c.lit : root.c.groundCard }
                    TraySign { anchors.centerIn: parent; width: 32; height: 32; app: tile.one.app; ink: tile.on ? root.c.litFg : root.c.onGround; lit: root.c.acc }
                    Slash { visible: tile.one.windows.length > 0 && !tile.on; x1: 14; y1: 39; x2: 38; y2: 37; thick: 3; glow: false; heart: false }
                }
            }
        }
        QtObject {
            id: apps
            readonly property var order: ["brave", "kitty", "dolphin", "code", "claude", "editor", "mpv", "steam", "heroic", "obs", "blender", "bitwarden"]
            readonly property var all: {     // what is installed of those, then every other program with a window
                const all = {};
                for (const emblem of order) { const entry = Command.apps.find(a => a.app.emblem === emblem); if (entry) all[emblem] = { app: entry.app, entry, windows: [] } }
                for (const team of Windows.teams) for (const w of team.windows) {
                    const app = Apps.of(w), key = app.emblem || app.name;
                    all[key] = all[key] ?? { app, entry: null, windows: [] };
                    all[key].windows.push(w);
                }
                return all;
            }
            // Those with a window first go where they always stand; of the others the first four.
            readonly property var names: { let free = 4; return Object.keys(all).filter(key => all[key].windows.length || free-- > 0) }
        }
        Loader { id: choices; active: !!root.bar; sourceComponent: Choices { t: root.t; c: root.c; bar: root.bar } }

        Loader {
            id: meters
            anchors.right: end.left
            height: 42
            active: !!root.bar
            sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; tight: root.tight; height: 42 }
        }
        Row {
            id: end
            anchors.right: parent.right
            rightPadding: 14
            MouseArea {
                id: day
                width: words.width + hour.width + 40; height: 42
                hoverEnabled: true
                enabled: !!root.bar
                onClicked: Busy.toggle("dashboard")
                Say { id: words; t: root.t; x: 12; anchors.verticalCenter: parent.verticalCenter; size: 21; text: Settings.date(clock.date, "ddd d").toLowerCase(); color: day.containsMouse ? root.c.onGround : root.c.groundMuted }
                Row {
                    id: hour
                    x: words.width + 28
                    anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
                    spacing: 6
                    Big { id: now; t: root.t; size: 42; text: Settings.hour(clock.date) + ":" + Qt.formatTime(clock.date, "mm"); color: root.c.groundHot }
                    Big { visible: text; t: root.t; size: 26; anchors.baseline: now.baseline; text: Settings.half(clock.date); color: root.c.groundHot }
                }
            }
            Repeater {
                model: [["gear", "settings", () => Busy.toggle("config")], ["off", "log out, restart, shut down", () => { Busy.toggle("config"); Switches.question("poweroff") }]]
                MouseArea {
                    id: way
                    required property var modelData
                    readonly property string word: modelData[1]
                    width: 42; height: 42
                    hoverEnabled: true
                    onContainsMouseChanged: meters.item?.tip.over(way, containsMouse)
                    onClicked: modelData[2]()
                    Slab { visible: way.containsMouse; anchors { fill: parent; margins: 3 } lean: 8; fill: root.c.groundCard }
                    Sign { anchors.centerIn: parent; name: way.modelData[0]; size: 23; ink: root.c.onGround; hole: root.c.ground }
                }
            }
        }
    }

    // Her sign. On the empty desktop it stands on a step of the ground.
    MouseArea {
        id: mask
        readonly property string word: "search"
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        width: root.empty ? 170 : 84; height: root.empty ? 134 : 52
        hoverEnabled: true
        onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")')
        Cut { visible: root.empty; x: -45; y: mask.height - 64; path: "M0 23L40 0H220L260 23V64H0Z"; fill: root.c.ground }
        Cut { visible: root.empty; x: -45; y: mask.height - 64; path: "M0 23L40 1H220L260 23"; ink: root.c.red; thick: 2 }
        Crest { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: root.empty ? 4 : -5 } high: (root.empty ? 132 : 60) * (mask.containsMouse ? 1.05 : 1) }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
