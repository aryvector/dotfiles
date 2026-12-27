import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "lay.js" as Lay

// Super+Tab held: the sheet lies flat, and on it is every window as its label, whole and in its own shape, beside the printed
// number of its workspace. The one that is meant is yellow and lifted. Tab goes back through the windows in the order they were used,
// a letter goes to its app. Nothing is animated: a key shows on the same frame. hypr/init.lua and hypr.lua hold the keys and
// send them here as "aryshell <verb> <what>".
PanelWindow {
    id: root
    required property var t
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)     // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit

    property bool open: false               // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property var order: []                  // the windows, last used first and the one we came from at the end. Fixed while it is open
    property var from: null
    property var chosen: null               // a window, or null on an empty workspace
    property int space: 0                   // the id of its workspace
    property real openedAt

    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front

    readonly property var letters: { const all = Lay.letters(order.map(w => Apps.of(w).emblem)); return order.map((w, i) => ({ w, letter: all[i] })) }
    readonly property var groups: open ? Windows.teams.map(s => ({ id: s.id, mark: s.mark, windows: placed(s.windows.filter(w => order.includes(w))) })).filter(s => s.windows.length) : []
    // From left to right and down, then the floating ones in the order they came.
    function placed(windows) {
        const o = w => w.lastIpcObject, at = w => o(w).at ?? [0, 0];
        return windows.sort((a, b) => !!o(a).floating - !!o(b).floating
            || (o(a).floating ? String(o(a).stableId).localeCompare(String(o(b).stableId)) : at(a)[0] - at(b)[0] || at(a)[1] - at(b)[1]));
    }
    // As text, because Hyprland tells of every window one by one: the bands are only laid again when a size has changed.
    readonly property string sizes: {
        const size = w => { const [w1 = 0, h1 = 0] = w.lastIpcObject.size ?? []; return { w: (w1 > 0 ? w1 : 1600) / unit, h: (h1 > 0 ? h1 : 1000) / unit } };
        return JSON.stringify(groups.map(g => g.windows.map(size)));
    }
    readonly property var made: Lay.arrange(JSON.parse(sizes), wide - 104, high - 220 - 90)      // stands at 52, 150
    readonly property var places: { const all = {}; groups.forEach((g, i) => g.windows.forEach((w, n) => all[w.address] = made.cells[i]?.[n])); return all }
    // ---- dragged to another workspace: onto a window there, or onto its number below
    property var dragged: null
    property var aim: null                  // where it would go: { id, to, mark }
    readonly property var spots: dragged ? [...Windows.teams.filter(s => s.id !== Windows.idOf(dragged.workspace)), { id: 0, to: String(Windows.fresh), mark: String(Windows.fresh) }] : []
    function under(x, y) {
        if (y > high - 134) return spots[Math.floor((x - (wide - 150 * spots.length) / 2) / 150)] ?? null;
        const w = at(x, y), id = w ? Windows.idOf(w.workspace) : 0;
        return w && id !== Windows.idOf(dragged.workspace) ? Windows.teams.find(s => s.id === id) ?? null : null;
    }
    function at(x, y) { return order.find(w => { const p = places[w.address]; return p && x >= p.left + 52 && x <= p.left + 52 + p.cell && y >= p.y + 78 && y <= p.y + 150 + p.h + 10 }) ?? null }
    function drop() {
        if (aim) { Windows.send(dragged, aim.to); settle.restart() }
        dragged = null;
        aim = null;
    }
    // Hyprland needs a moment until it says how large everything is now.
    Timer { id: settle; property int looks: 0; interval: 80; repeat: true; onRunningChanged: looks = 0; onTriggered: { Hyprland.refreshToplevels(); if (++looks > 2) stop() } }
    readonly property var none: ({ x: 0, y: 0, w: 1, h: 1, cell: 1, left: 0 })

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    // shortcut: 24 windows at most, the ones used last. More would be smaller than a stamp.
    function listed() {
        const all = [].concat(...Windows.teams.map(s => s.windows)).sort((a, b) => Windows.age(a) - Windows.age(b));
        return [...all.filter(w => w !== here), ...all.filter(w => w === here)].slice(0, 24);
    }
    function choose(w) { chosen = w; space = Windows.idOf(w?.workspace) || space }

    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        from = here;
        order = listed();
        space = Windows.idOf(Hyprland.focusedWorkspace) || 1;
        choose(order[0] ?? null);
        open = true;
        if (quiet) return;
        Hyprland.refreshToplevels();        // Quickshell does not follow a window that changes its size
        hold.restart();
    }
    function next(by) { if (order.length) choose(order[(order.indexOf(chosen) + by + order.length) % order.length]) }
    // The windows that have this letter, one after the other. A key that belongs to no window here counts in the order of use.
    function letter(key, place) {
        const own = letters.filter(l => l.letter === key).map(l => l.w);
        if (own.length) choose(own[(own.indexOf(chosen) + 1) % own.length]);
        else if (order[place]) choose(order[place]);
    }
    // To the workspace above or below, and there to the window used last.
    function step(by) {
        const at = Windows.teams.findIndex(s => s.id === space), next = Windows.teams[Math.max(0, Math.min(Windows.teams.length - 1, at + by))];
        if (!next || next.id === space) return;
        space = next.id;
        chosen = order.find(w => next.windows.includes(w)) ?? null;
    }
    function focus(w) { Windows.go(w) }
    function go() {
        const team = Windows.teams.find(s => s.id === space);        // gone when its last window has just closed
        if (chosen) focus(chosen);
        else if (team && space !== Windows.idOf(Hyprland.focusedWorkspace)) Windows.enter(team);
        leave();
    }
    // A cut: nothing may stand between the owner and the window.
    function leave() {
        hold.stop();
        visible = false;
        open = false;
        dragged = null;
        aim = null;
    }

    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer { id: hold; interval: 100; onTriggered: { root.openedAt = Date.now(); mouse.still = null; root.visible = true } }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (!root.open) return;
            if (verb === "slot") root.letter("JKLMUIOP"[n], +n);
            else if (verb === "letter") root.letter(n, -1);
            else if (verb === "next") root.next(1);
            else if (verb === "back") root.next(-1);
            else if (verb === "team") root.step(+n);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
        }
    }
    // A window opens or closes while the keys are held: the others keep their order and the choice stays.
    Connections {
        target: Windows
        function onTeamsChanged() {
            if (!root.open) return;
            const now = root.listed(), stay = root.order.filter(w => now.includes(w)), next = [...stay, ...now.filter(w => !stay.includes(w))];
            if (root.dragged && !now.includes(root.dragged)) { root.dragged = null; root.aim = null }
            if (now.includes(root.chosen)) root.choose(root.chosen);        // it may be on another workspace now
            if (next.length === root.order.length && next.every((w, i) => w === root.order[i])) return;
            const at = root.order.indexOf(root.chosen);
            root.order = next;
            if (root.chosen && !next.includes(root.chosen)) root.choose(next[Math.min(at, next.length - 1)] ?? null);
            Hyprland.refreshToplevels();
        }
    }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog {
            openedAt: root.openedAt
            running: root.visible
            state: JSON.stringify(root.order.map(w => [w, root.places[w.address]]).filter(p => p[1]).map(([w, p]) => [w.address, ...[p.x + 52, p.y + 150, p.w, p.h, p.w, p.h].map(v => Math.round(v * root.unit))]))
        }
    }

    component Word: Txt { t: root.t; color: root.c.print; font.pixelSize: 24 }

    Rectangle { anchors.fill: parent; color: root.c.sheet }
    Item {
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft

        // ---- the number of each workspace, printed. A word for one without a number.
        Repeater {
            model: root.made.marks
            Item {
                id: mark
                required property var modelData
                readonly property var team: root.groups[modelData.space] ?? { id: 0, mark: "" }
                readonly property bool digits: /^\d+$/.test(team.mark)
                x: modelData.x + 52; y: modelData.y + 150 - 120
                width: 230; height: 240
                opacity: team.id === root.space ? 1 : 0.8
                Row {
                    visible: mark.digits
                    Repeater {
                        model: mark.digits ? mark.team.mark.split("") : []
                        Image { required property string modelData; height: mark.team.mark.length > 1 ? 130 : 240; width: Math.round(height * implicitWidth / Math.max(1, implicitHeight)); source: root.t.dir + "art/d" + modelData + ".png"; mipmap: true }
                    }
                }
                Big { t: root.t; visible: !mark.digits; y: 90; width: 220; text: mark.team.mark.toLowerCase(); color: root.c.paper; font.pixelSize: 44; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22 }
            }
        }

        Repeater {
            model: ScriptModel { values: root.order }
            Tag {
                required property var modelData
                readonly property bool carried: root.dragged === modelData
                t: root.t; c: root.c
                // It hangs small under the pointer: what is below that stays in view.
                scale: carried ? Math.min(1, 300 / width, 190 / height) : 1
                transformOrigin: Item.TopLeft
                x: carried ? mouse.now.x - mouse.grip * width * scale : cell.left + 52
                y: carried ? mouse.now.y - height * scale - 14 : cell.y + 78
                z: carried ? 9 : on ? 1 : 0
                w: modelData
                cell: root.places[modelData?.address] ?? root.none
                visible: cell !== root.none
                letter: root.letters.find(l => l.w === modelData)?.letter ?? ""
                on: modelData === root.chosen
                here: modelData === root.from
                capture: root.visible
            }
        }
        Column {
            visible: !root.order.length
            anchors.centerIn: parent
            spacing: 10
            Slap { t: root.t; name: "box"; anchors.horizontalCenter: parent.horizontalCenter; width: 280 }
            Big { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: "nothing is open"; color: root.c.print; font.pixelSize: 44 }
        }

        // ---- above: the chosen one, by its whole name
        Row {
            id: says
            readonly property var w: root.chosen
            readonly property string own: w ? Apps.title(w) : ""
            x: 52; y: 60; height: 76; spacing: 22
            Big { id: loud; t: root.t; width: Math.min(implicitWidth, root.wide - 104 - 620); text: !says.w ? "nothing open here" : says.own || Apps.of(says.w).name.toLowerCase(); color: root.c.print; tight: 0.054; font.pixelSize: 56 }
            Word { anchors { baseline: loud.baseline } text: (says.own ? Apps.of(says.w).name.toLowerCase() + ", " : "") + "on " + Windows.called(root.space); font.pixelSize: 30 }
        }
        Rectangle { width: parent.width; height: 46; color: root.c.paper }
        Row {
            x: 20
            Repeater {
                model: Windows.teams
                Item {
                    id: team
                    required property var modelData
                    readonly property bool on: modelData.id === root.space
                    width: on ? Math.max(58, mark2.implicitWidth + 34) : Math.max(40, mark2.implicitWidth + 22); height: 60
                    Rectangle { visible: team.on; anchors.fill: parent; color: root.light ? root.c.orange : root.c.yellow; Lift { anchors { right: parent.right; bottom: parent.bottom } size: 22; ground: "transparent"; fold: "#d8ccb2" } }
                    Rectangle { visible: !team.on && team.modelData.windows.length > 0; x: 10; y: 35; width: parent.width - 20; height: 4; color: root.c.dash }
                    Big { id: mark2; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: team.on ? 56 : 45; verticalAlignment: Text.AlignVCenter; text: team.modelData.mark.toLowerCase(); color: root.c.ink; elide: Text.ElideNone; tight: 0; font { pixelSize: team.on ? 23 : 17; weight: Font.ExtraBold } }
                }
            }
        }
        Big { t: root.t; anchors { right: parent.right; rightMargin: 22 } height: 46; verticalAlignment: Text.AlignVCenter; text: Settings.time(clock.date); color: root.c.ink; font.pixelSize: 21 }
        SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }

        // ---- below: the keys, or where a window that is dragged can go
        Row {
            visible: !root.dragged
            x: 52; y: parent.height - 62
            height: 40; spacing: 42
            readonly property int all: Windows.teams.reduce((n, s) => n + s.windows.length, 0)
            Repeater {
                model: [["tab", "next"], ["a letter", "its window"], ["1 to 9", "workspace"], ["let go", "you are there"], ["drag", "moves it"], ["middle click", "closes it"], ["esc", "stay"]]
                Row {
                    required property var modelData
                    height: 40; spacing: 10
                    Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[0]; color: root.c.print; font.pixelSize: 21 }
                    Word { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; font.pixelSize: 22 }
                }
            }
            Word { visible: parent.all > root.order.length; anchors.verticalCenter: parent.verticalCenter; text: `${parent.all - root.order.length} older ones are not here`; font.pixelSize: 22 }
        }
        Row {
            visible: !!root.dragged
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 134
            Repeater {
                model: root.spots
                Item {
                    id: spot
                    required property var modelData
                    readonly property bool on: root.aim?.to === modelData.to
                    width: 150; height: 134
                    Rectangle { x: 5; y: spot.on ? 0 : 10; width: 140; height: 124 - y; color: spot.on ? root.c.yellow : root.c.paper }
                    Big { t: root.t; x: 10; width: 130; y: 22; horizontalAlignment: Text.AlignHCenter; text: spot.modelData.mark.toLowerCase(); color: root.c.ink; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; font.pixelSize: 44 }
                    Word { x: 10; y: 86; width: 130; horizontalAlignment: Text.AlignHCenter; text: spot.on ? "let go" : spot.modelData.id ? Windows.called(spot.modelData) : "a new one"; color: root.c.ink; font.pixelSize: 19 }
                }
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
            property var held: null         // the window under the left button
            property point began
            property point now
            property real grip              // where in its width it is held, 0 to 1
            property bool moved: false
            onPressed: event => {
                held = event.button === Qt.LeftButton ? root.at(event.x, event.y) : null;
                began = now = Qt.point(event.x, event.y);
                moved = false;
                const p = root.places[held?.address];
                grip = p ? Math.max(0, Math.min(1, (event.x - p.left - 52) / p.cell)) : 0;
            }
            onReleased: event => { if (root.dragged && event.button === Qt.LeftButton) root.drop() }
            onCanceled: { root.dragged = null; root.aim = null }
            onPositionChanged: event => {
                if (pressedButtons & Qt.LeftButton) {
                    now = Qt.point(event.x, event.y);
                    if (!moved && held && root.order.includes(held) && Math.hypot(event.x - began.x, event.y - began.y) > 12) { moved = true; root.choose(held); root.dragged = held }
                    if (root.dragged) root.aim = root.under(event.x, event.y);
                    return;
                }
                still = still ?? Qt.point(event.x, event.y);
                const w = event.x !== still.x || event.y !== still.y ? root.at(event.x, event.y) : null;
                if (w && w !== root.chosen) root.choose(w);
            }
            onClicked: event => {
                if (moved) return;
                const w = root.at(event.x, event.y);
                if (event.button === Qt.MiddleButton) { Windows.close(w); return }
                if (w) root.choose(w);
                Hyprland.dispatch('hl.dsp.submap("reset")');
                root.go();
            }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }
    }
}
