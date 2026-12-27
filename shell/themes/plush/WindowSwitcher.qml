import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "school.js" as School

// Super+Tab held: the school. Every window swims by whole and in its own shape, behind the fin with the number of its
// workspace, and the one that is meant is the shark. Tab goes back through the windows in the order they were used, a letter
// goes to its app. Nothing is animated: a key turns the shark on the same frame. hypr/init.lua and hypr.lua hold the keys and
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

    readonly property var letters: { const all = School.letters(order.map(w => Apps.of(w).emblem)); return order.map((w, i) => ({ w, letter: all[i] })) }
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
    readonly property var made: School.arrange(JSON.parse(sizes), wide - 220, high - 330)      // stands at 110, 180
    readonly property var places: { const all = {}; groups.forEach((g, i) => g.windows.forEach((w, n) => all[w.address] = made.cells[i]?.[n])); return all }
    // ---- dragged to another workspace: onto a window there, or onto its fin in the foam below
    property var dragged: null
    property var aim: null                  // where it would go: { id, to, mark }
    readonly property var spots: dragged ? [...Windows.teams.filter(s => s.id !== Windows.idOf(dragged.workspace)), { id: 0, to: String(Windows.fresh), mark: String(Windows.fresh) }] : []
    function under(x, y) {
        if (y > high - 150) return spots[Math.floor((x - (wide - 150 * spots.length) / 2) / 150)] ?? null;
        const w = at(x, y), id = w ? Windows.idOf(w.workspace) : 0;
        return w && id !== Windows.idOf(dragged.workspace) ? Windows.teams.find(s => s.id === id) ?? null : null;
    }
    function at(x, y) { return order.find(w => { const p = places[w.address]; return p && x >= p.left + 110 && x <= p.left + 110 + p.cell && y >= p.y + 122 && y <= p.y + 180 + p.h + 16 }) ?? null }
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
            state: JSON.stringify(root.order.map(w => [w, root.places[w.address]]).filter(p => p[1]).map(([w, p]) => [w.address, ...[p.x + 110, p.y + 180, p.w, p.h, p.w, p.h].map(v => Math.round(v * root.unit))]))
        }
    }

    component Word: Txt { t: root.t; color: root.c.fg; font { pixelSize: 24; weight: Font.DemiBold } }

    Wall { anchors.fill: parent; c: root.c; light: root.light }
    Item {
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft

        // ---- the fin of each workspace
        Repeater {
            model: root.made.marks
            Item {
                required property var modelData
                readonly property var team: root.groups[modelData.space] ?? { id: 0, mark: "" }
                x: modelData.x + 110; y: modelData.y + 180
                width: 88; height: 92
                Sewn { t: root.t; light: root.light; name: parent.team.id === root.space ? "whale" : "fin"; width: 84; height: name === "fin" ? 74 : 81 }
                Big { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 76; text: parent.team.mark.toLowerCase(); color: root.c.fg; font.pixelSize: 34; elide: Text.ElideNone }
            }
        }

        Repeater {
            model: ScriptModel { values: root.order }
            Swimmer {
                required property var modelData
                readonly property bool carried: root.dragged === modelData
                t: root.t; c: root.c
                // It hangs small under the pointer: what is below that stays in view.
                scale: carried ? Math.min(1, 300 / width, 190 / height) : 1
                transformOrigin: Item.TopLeft
                x: carried ? mouse.now.x - mouse.grip * width * scale : cell.left + 110
                y: carried ? mouse.now.y - height * scale - 14 : cell.y + 122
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
            Sewn { t: root.t; light: root.light; name: "whale"; width: 300; height: 290 }
            Big { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: "nothing is open"; color: root.c.fg; font.pixelSize: 44 }
        }

        // ---- above, where the bar is: the workspaces, and in full what the shark says
        Foam { y: -4; width: parent.width; c: root.c }
        Row {
            x: 34
            Repeater {
                model: Windows.teams
                Item {
                    id: team
                    required property var modelData
                    readonly property bool on: modelData.id === root.space
                    width: Math.max(76, mark.implicitWidth + 30); height: 78
                    Sewn { visible: team.on || team.modelData.windows.length > 0; t: root.t; light: root.light; name: team.on ? "whale" : "fin"; x: team.on ? -8 : 2; y: team.on ? 2 : 12; width: team.on ? 74 : 63; height: team.on ? 71 : 56 }
                    Rectangle { visible: !team.on && !team.modelData.windows.length; x: 25; y: 32; width: 12; height: 12; radius: 6; color: root.c.fg }
                    Halo { id: mark; t: root.t; c: root.c; x: team.on ? 44 : 38; y: 38; text: team.modelData.mark.toLowerCase() }
                }
            }
        }
        Row {
            id: says
            readonly property var w: root.chosen
            anchors.horizontalCenter: parent.horizontalCenter
            height: 72; spacing: 16
            Toy { visible: !!says.w; anchors.verticalCenter: parent.verticalCenter; width: 48; t: root.t; c: root.c; w: says.w }
            Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: says.w ? Apps.of(says.w).name.toLowerCase() : "nothing open here"; color: root.c.fg; font.pixelSize: 34 }
            Word { anchors.verticalCenter: parent.verticalCenter; visible: !!says.w; width: Math.min(implicitWidth, root.wide * 0.3); text: says.w ? Apps.title(says.w) : "" }
        }
        Row {
            anchors { right: parent.right; rightMargin: 40 }
            height: 72; spacing: 18
            Word { anchors.verticalCenter: parent.verticalCenter; text: "workspace " + Windows.called(root.space) }
            Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: Settings.time(clock.date); color: root.c.fg; font.pixelSize: 40 }
        }
        SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }

        // ---- below: the keys, or where a window that is dragged can go
        Foam { y: parent.height + 4; width: parent.width; c: root.c; transform: Scale { yScale: root.dragged ? -1.5 : -1 } }
        Row {
            visible: !root.dragged
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 66
            height: 60; spacing: 12
            readonly property int all: Windows.teams.reduce((n, s) => n + s.windows.length, 0)
            Repeater {
                model: [["tab", "next"], ["a letter", "its window"], ["1 to 9", "workspace"], ["let go", "you are there"], ["drag", "moves it"], ["middle click", "closes it"], ["esc", "stay"]]
                Row {
                    required property var modelData
                    height: 60; spacing: 10
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: cap.implicitWidth + 28; height: 40; radius: 20; color: root.c.navy; Word { id: cap; anchors.centerIn: parent; text: parent.parent.modelData[0]; color: root.c.onNavy; font.pixelSize: 21 } }
                    Word { anchors.verticalCenter: parent.verticalCenter; rightPadding: 14; text: parent.modelData[1]; font.pixelSize: 22 }
                }
            }
            Word { visible: parent.all > root.order.length; anchors.verticalCenter: parent.verticalCenter; text: `${parent.all - root.order.length} older ones are not here`; color: root.c.accText; font.pixelSize: 22 }
        }
        Row {
            visible: !!root.dragged
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 122
            Repeater {
                model: root.spots
                Item {
                    id: spot
                    required property var modelData
                    readonly property bool on: root.aim?.to === modelData.to
                    width: 150; height: 122
                    Sewn { t: root.t; light: root.light; name: "fin"; x: 26; width: 84; height: 74; scale: spot.on ? 1.25 : 1; transformOrigin: Item.Bottom }
                    Halo { t: root.t; c: root.c; x: 88; y: 40; text: spot.modelData.mark.toLowerCase(); font.pixelSize: 34 }
                    Word { y: 82; width: 150; horizontalAlignment: Text.AlignHCenter; text: spot.on ? "let go" : spot.modelData.id ? Windows.called(spot.modelData) : "a new one"; color: spot.on ? root.c.accText : root.c.fg; font.pixelSize: 20 }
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
                grip = p ? Math.max(0, Math.min(1, (event.x - p.left - 110) / p.cell)) : 0;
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
