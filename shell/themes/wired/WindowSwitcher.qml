import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "page.js" as Page

// The wire dropped down from the bar: every workspace is a pole, every window a node, and the stretch from here to the
// chosen one is under power. Below it hang the windows of the chosen pole. hypr/init.lua holds the keys and sends them
// here as "aryshell <verb> <number>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real foot: (screen?.height ?? 1440) / unit - 88      // where the line with the keys begins

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property int sel: 0
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    readonly property var chosen: slots[sel] ?? null
    // From the sizes Hyprland reports, not from the captures and not from the choice: nothing on the page ever moves.
    readonly property real pageY: 456
    readonly property var cells: Page.arrange(slots.map(w => {
        const [w1 = 0, h1 = 648] = w?.lastIpcObject?.size ?? [];
        return { w: w1 / unit, h: h1 / unit, pic: w1 > 0 && Apps.of(w).emblem !== "bitwarden" };
    }), wide - 128, foot - 24 - pageY)

    // ---- the wire: { kind, pole, node, x, w }, spread over the whole width
    readonly property var line: {
        // With all the poles in use there is one more, for a new workspace.
        const poles = wire.poles.some(pole => pole.id === Windows.fresh) ? wire.poles : [...wire.poles, { id: Windows.fresh, mark: String(Windows.fresh), to: String(Windows.fresh), name: "new", index: -1, here: false, nodes: [] }];
        const nodes = wire.poles.reduce((sum, pole) => sum + pole.nodes.length, 0), bare = poles.filter(pole => !pole.nodes.length).length, room = wide - 96 - 56 * poles.length;
        const holes = room / Math.max(1, nodes + bare) >= 120;      // an empty pole keeps the place of a window while there is room
        const w = Math.min(152, Math.floor(room / Math.max(1, nodes + (holes ? bare : 0))));
        const items = [];
        for (const pole of poles) {
            items.push({ kind: "pole", pole, node: null, w: 56 });
            for (const node of pole.nodes) items.push({ kind: "node", pole, node, w });
            if (!pole.nodes.length && holes) items.push({ kind: "hole", pole, node: null, w });
        }
        const gap = (wide - 96 - items.reduce((sum, item) => sum + item.w, 0)) / Math.max(1, items.length - 1);
        let x = 48;
        for (const item of items) { item.x = Math.round(x); x += item.w + gap }
        return items;
    }
    readonly property int box: Math.min(80, (line.find(item => item.kind === "node")?.w ?? 152) - 8)
    function middle(w, pole) { const item = line.find(item => w ? item.node?.w === w : item.kind === "pole" && item.pole.index === pole); return item ? item.x + item.w / 2 : -1 }
    readonly property real from: middle(here, Windows.current)
    readonly property real to: middle(chosen, team)

    // The wire that belongs to the pole a window is dragged to.
    readonly property var aim: {
        const at = line.findIndex(item => item.kind === "pole" && item.pole === mouse.over);
        if (at < 0) return null;
        const x = line[at].x - 12, next = line.slice(at + 1).find(item => item.kind === "pole");
        return { x, w: (next ? next.x - 12 : wide - 24) - x };
    }

    visible: false
    color: c.bg
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"
    Wire { id: wire; at: root.team; lit: root.chosen }

    readonly property var here: Windows.front

    // Last used first, but the focused window last: the first one is always somewhere else to go.
    function order(team) { const all = Windows.teams[team]?.windows ?? []; return [...all.filter(w => w !== here), ...all.filter(w => w === here)] }

    function show(index) {
        team = index;
        space = Windows.teams[index]?.id ?? 0;
        slots = order(index).slice(0, 8);
        sel = 0;
    }
    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        const now = Math.max(0, Windows.current);
        const others = [].concat(...Windows.teams.map(t => t.windows)).filter(w => w !== here).sort((a, b) => Windows.age(a) - Windows.age(b));
        // Nobody else on this workspace: start with the one used last, so a tap always goes back.
        show(!others.length || others.some(w => Windows.teams[now]?.windows.includes(w))
            ? now : Windows.teams.findIndex(t => t.windows.includes(others[0])));
        open = true;
        if (quiet) return;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        hold.restart();
    }
    function step(by) {
        const next = Math.max(0, Math.min(Windows.teams.length - 1, team + by));
        if (next !== team) show(next);
    }
    // The next window, across the poles and round again.
    function next() {
        if (sel + 1 < slots.length) return sel++;
        const n = Windows.teams.length;
        for (let i = 1; i <= n; i++) if (Windows.teams[(team + i) % n].windows.length) return show((team + i) % n);
    }
    function go() {
        const w = slots[sel], space = Windows.teams[team];
        if (w) Windows.go(w);
        else if (space && team !== Windows.current) Windows.enter(space);
        leave();
    }
    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = false;
        hold.stop();
        visible = false;
        mouse.drop();
    }

    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer { id: hold; interval: 100; onTriggered: { root.openedAt = Date.now(); root.visible = true } }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (!root.open) return;
            mouse.rest();
            if (verb === "slot") { if (+n < root.slots.length) root.sel = +n }
            else if (verb === "next") root.next();
            else if (verb === "team") root.step(+n);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
        }
    }

    // A window opens, closes or moves away while the keys are held: the others keep their order and the choice stays.
    Connections {
        target: Windows
        function onTeamsChanged() {
            if (!root.open) return;
            const at = Windows.teams.findIndex(t => t.id === root.space);
            if (at < 0) return root.show(Math.max(0, Windows.current));
            root.team = at;
            const now = Windows.teams[at].windows, stay = root.slots.filter(w => now.includes(w)), chosen = root.slots[root.sel];
            const next = [...stay, ...now.filter(w => !stay.includes(w))].slice(0, 8);
            if (next.length === root.slots.length && next.every((w, i) => w === root.slots[i])) return;
            root.slots = next;
            root.sel = Math.max(0, next.indexOf(chosen));
            Hyprland.refreshToplevels();
        }
    }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog {
            openedAt: root.openedAt
            running: root.visible
            state: JSON.stringify(root.cells.map((c, i) => [root.slots[i]?.address, ...[c.x + 64, c.y + root.pageY, c.w, c.h, c.pw, c.ph].map(v => Math.round(v * root.unit))]))
        }
    }

    component Said: Mono { t: root.t; color: root.c.muted; font.pixelSize: 14 }
    component Hint: Key { t: root.t; c: root.c }

    Item {
        width: root.wide; height: root.foot + 88
        scale: root.unit
        transformOrigin: Item.TopLeft

        // ---- the windows of this pole
        Ground { c: root.c; y: 418; width: parent.width; height: root.foot - y }
        Repeater {
            model: root.cells
            Rectangle { required property var modelData; x: Math.round(64 + modelData.x + modelData.w / 2) - 1; y: 418; width: 2; height: root.pageY + modelData.y - y; color: root.c.muted
                Rectangle { x: -7; y: parent.height - 16; width: 16; height: 4; color: parent.color }
                Rectangle { x: -4; y: parent.height - 9; width: 10; height: 4; color: parent.color }
            }
        }
        Item {
            x: 64; y: root.pageY
            z: mouse.dragged ? 1 : 0
            Repeater {
                model: 8
                Hung {
                    readonly property bool held: mouse.dragged && w === mouse.carried      // it hangs on the mouse, smaller
                    x: held ? mouse.mouseX + 16 - 64 : cell.x
                    y: held ? mouse.mouseY + 16 - root.pageY : cell.y
                    z: held ? 1 : 0
                    scale: held ? Math.min(1, 420 / width, 300 / height) : 1
                    transformOrigin: Item.TopLeft
                    still: mouse.dragged
                    t: root.t; c: root.c
                    cell: root.cells[index] ?? ({ x: 0, y: 0, w: 0, h: 0, pw: 0, ph: 0 })
                    w: root.slots[index] ?? null
                    on: index === root.sel && !!w
                    capture: root.visible
                }
            }
        }
        Rectangle {
            visible: !root.slots.length
            x: (root.wide - width) / 2; y: 640
            width: 720; height: 400
            color: root.c.bg
            Rectangle { x: parent.width / 2 - 1; y: -222; width: 2; height: 222; color: root.c.muted }
            Dashed { anchors.fill: parent; color: root.c.muted }
            Dot { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 104; text: "無人"; color: root.c.fg; font.pixelSize: 128 }
            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 276; text: "no window on this pole. let go of super to go there."; color: root.c.muted }
        }

        // ---- the wire
        Rectangle { y: 64; width: parent.width; height: 352; color: root.c.bg }
        Rectangle { y: 416; width: parent.width; height: 2; color: root.c.tone }
        Row {
            x: 48; y: 92
            Dot { t: root.t; text: "go > "; color: root.c.muted; font.pixelSize: 48 }
            Dot { id: name; t: root.t; width: Math.min(implicitWidth, 620); text: root.chosen ? Apps.of(root.chosen).name.toLowerCase() : Windows.teams[root.team] ? Windows.called(Windows.teams[root.team]) : ""; color: root.c.fg; font.pixelSize: 48 }
            Rectangle { y: name.height / 2 - 24; width: 24; height: 48; color: root.c.acc }
            Item { width: 28; height: 1 }
            Column {
                anchors.verticalCenter: name.verticalCenter
                spacing: 4
                Mono { visible: text; t: root.t; width: Math.min(implicitWidth, 620); text: root.chosen ? Apps.title(root.chosen) : "nothing is open here"; color: root.c.fg }
                Said { text: root.chosen ? [root.chosen === root.here ? "you are here" : "", root.chosen.lastIpcObject?.floating ? "floating" : "tiled", (root.chosen.lastIpcObject?.size ?? []).join(" × ")].filter(part => part).join(" · ") : `pole ${Windows.teams[root.team]?.mark ?? ""}` }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 48 }
            y: 104
            spacing: 24
            Hint { keys: ["tab"]; label: "next"; lit: true }
            Hint { keys: ["↑", "↓"]; label: "another pole" }
            Hint { keys: ["1 … 9"]; label: "jump to a pole" }
            Hint { keys: ["esc"]; label: root.here ? "stay on " + Apps.of(root.here).name.toLowerCase() : "stay" }
        }

        Rectangle { x: 48; y: 247; width: parent.width - 96; height: 2; color: root.c.dim }
        Rectangle { visible: root.from >= 0 && root.to >= 0; x: Math.min(root.from, root.to); y: 245; width: Math.abs(root.to - root.from); height: 6; color: root.c.tone }
        Repeater {
            model: root.line.length
            Item {
                id: thing
                required property int index
                readonly property var own: root.line[index] ?? ({ kind: "", pole: null, node: null, x: 0, w: 0 })
                readonly property var w: own.node?.w ?? null
                readonly property bool on: !!w && w === root.chosen
                readonly property bool here: !!w && w === root.here
                readonly property bool near: own.pole?.here ?? false
                readonly property int slot: near ? root.slots.indexOf(w) : -1
                x: own.x; y: 184
                width: own.w; height: 216

                Item {      // a pole
                    visible: thing.own.kind === "pole"
                    readonly property color ink: thing.near || mouse.over === thing.own.pole ? root.c.tone : thing.own.pole?.index === Windows.current ? root.c.fg : root.c.muted
                    anchors.fill: parent
                    component Bit: Rectangle { color: parent.ink }
                    Bit { x: 27; y: 20; width: 2; height: 130 }
                    Bit { x: 10; y: 39; width: 36; height: 2 }
                    Bit { x: 14; y: 55; width: 28; height: 2 }
                    Bit { x: 11; y: 32; width: 2; height: 8 }
                    Bit { x: 43; y: 32; width: 2; height: 8 }
                    Bit { x: 15; y: 48; width: 2; height: 8 }
                    Bit { x: 39; y: 48; width: 2; height: 8 }
                    Dot { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 148; text: thing.own.pole?.mark ?? ""; color: thing.near ? root.c.acc : parent.ink; font.pixelSize: 32 }
                    Said { anchors.horizontalCenter: parent.horizontalCenter; y: 186; width: Math.min(implicitWidth, 90); text: thing.own.pole?.name ?? ""; color: thing.near ? root.c.acc : root.c.muted }
                }
                Item {      // no window
                    visible: thing.own.kind === "hole"
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 24
                    width: 80; height: 80
                    Rectangle { anchors.fill: parent; color: root.c.bg }
                    Dashed { anchors.fill: parent; color: root.c.muted }
                    Said { anchors.horizontalCenter: parent.horizontalCenter; y: 92; text: thing.own.pole?.index < 0 ? "new" : "empty" }
                }
                Item {      // a window
                    visible: !!thing.w
                    anchors.fill: parent
                    Said { visible: root.box > 60 && (thing.on || thing.here); anchors.horizontalCenter: parent.horizontalCenter; y: 0; text: thing.here ? "you are here" : "go here"; color: thing.on ? root.c.acc : root.c.muted }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 64 - height / 2 + (thing.own.node?.floating ? 8 : 0)
                        width: root.box; height: root.box
                        color: thing.on ? root.c.acc : root.c.bg
                        border { width: thing.here && !thing.on ? 2 : thing.on || thing.own.node?.floating ? 0 : 1; color: thing.here ? root.c.fg : root.c.muted }
                        Loader { active: !thing.on && !thing.here && (thing.own.node?.floating ?? false); anchors.fill: parent; sourceComponent: Dashed { color: root.c.muted } }
                        Emblem { anchors.centerIn: parent; width: root.box >= 72 ? 64 : root.box >= 40 ? 32 : 20; height: width; t: root.t; c: root.c; w: thing.w; on: thing.on; opacity: thing.on || thing.near || thing.here ? 1 : 0.6 }
                    }
                    Mono { visible: root.box > 60; t: root.t; y: 116; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: thing.own.node?.name ?? ""; color: thing.on ? root.c.acc : thing.near || thing.here ? root.c.fg : root.c.muted }
                    Said { visible: root.box > 60; x: 4; y: 138; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.92; text: Apps.title(thing.w) }
                    Hint { visible: thing.slot >= 0; anchors.horizontalCenter: parent.horizontalCenter; y: 176; keys: ["JKLMUIOP"[thing.slot] ?? ""]; lit: thing.on }
                }
            }
        }
        // The signal, on its way to where the choice stands.
        Row {
            readonly property int way: root.to < root.from ? -1 : 1
            visible: root.from >= 0 && root.to >= 0 && Math.abs(root.to - root.from) > 160
            layoutDirection: way < 0 ? Qt.RightToLeft : Qt.LeftToRight
            x: way > 0 ? root.to - root.box / 2 - 10 - width : root.to + root.box / 2 + 10
            y: 238
            height: 20
            spacing: 6
            Repeater { model: [4, 8, 12, 20]; Rectangle { required property int modelData; anchors.verticalCenter: parent?.verticalCenter; width: modelData; height: width; color: width === 20 ? root.c.tone : root.c.bg; border { width: 2; color: root.c.tone } } }
        }

        Rectangle {
            y: root.foot
            width: parent.width; height: 88
            color: root.c.bg
            Rectangle { width: parent.width; height: 1; color: root.c.line }
            Row {
                anchors.centerIn: parent
                spacing: 48
                Hint { visible: root.slots.length > 0; keys: ["J", "K", "L", "M", "U", "I", "O", "P"].slice(0, root.slots.length); label: root.slots.length > 1 ? "that window" : "this window" }
                Hint { keys: ["super"]; label: "let go to go there" }
                Said { anchors.verticalCenter: parent.verticalCenter; text: "mouse: point to choose · click to go · wheel: poles · middle click closes · drag a window to another pole, or to a new one" }
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            // Only a mouse that is moved on purpose chooses, not the hand that rests on it. Every key puts it to rest.
            property point entry
            property bool awake: false
            function rest() { entry = Qt.point(mouseX, mouseY); awake = false }
            property point from
            property var carried: null          // the window under the pressed button
            property bool moved: false          // far enough: it is dragged
            readonly property bool dragged: moved && root.slots.includes(carried)       // it may close on the way
            readonly property var over: { const one = dragged ? pole(mouseX, mouseY) : null; return one?.here ? null : one }       // where it would go
            function drop() { carried = null; moved = false }
            // A pole owns the wire up to the next one.
            function pole(x, y) { return y > 160 && y < 416 ? root.line.filter(item => item.kind === "pole" && x >= item.x - 12).pop()?.pole ?? null : null }
            function node(x, y) { return y > 180 && y < 400 ? root.line.find(item => item.node && x >= item.x && x <= item.x + item.w) ?? null : null }
            function page(x, y) { return root.cells.findIndex(c => x >= c.x + 64 && x <= c.x + 64 + c.w && y >= c.y + root.pageY && y <= c.y + root.pageY + 40 + c.h) }
            function choose(x, y) {
                const node = mouse.node(x, y), page = mouse.page(x, y);
                if (page >= 0) root.sel = page;
                else if (node) {
                    if (node.pole.index !== root.team) root.show(node.pole.index);
                    if (root.slots.includes(node.node.w)) root.sel = root.slots.indexOf(node.node.w);
                }
                return page >= 0 || !!node;
            }
            onEntered: rest()
            onPositionChanged: event => {
                if (Math.hypot(event.x - entry.x, event.y - entry.y) > 32) awake = true;
                if (awake && !pressed) choose(event.x, event.y);
                if (pressedButtons & Qt.LeftButton && Math.hypot(event.x - from.x, event.y - from.y) > 12) moved = true;
            }
            onPressed: event => {
                if (moved) return;
                from = Qt.point(event.x, event.y);
                carried = choose(event.x, event.y) ? root.chosen : null;
            }
            onReleased: event => {
                if (event.button === Qt.MiddleButton) { if (!moved) { Windows.close(carried); drop() } return }
                const w = carried, to = over, was = moved, pole = mouse.pole(event.x, event.y);
                drop();
                if (was) { if (to) Windows.send(w, to.to); return }
                if (pole && !w && pole.index >= 0) return root.show(pole.index);
                Hyprland.dispatch('hl.dsp.submap("reset")');
                if (pole && !w) { wire.enter(pole); return root.leave() }
                root.go();
            }
            onCanceled: drop()
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }
        // What happens where a dragged window is let go.
        Item {
            visible: !!root.aim
            z: 2
            Rectangle { x: root.aim?.x ?? 0; y: 168; width: root.aim?.w ?? 0; height: 248; color: "transparent"; border { width: 4; color: root.c.tone } }
            Rectangle {
                x: Math.max(24, Math.min(root.wide - 24 - width, (root.aim?.x ?? 0) + (root.aim?.w ?? 0) / 2 - width / 2)); y: 412
                width: tells.width + 40; height: 40
                color: root.c.acc
                Mono { id: tells; t: root.t; anchors.centerIn: parent; text: `let go: ${Apps.of(mouse.carried).name.toLowerCase()} moves to ${mouse.over?.index < 0 ? "a new pole, " : ""}${Windows.called(mouse.over?.id ?? 1)}`; color: root.c.onAcc }
            }
        }

        Bar { t: root.t; width: root.wide; shown: root.team; chosen: root.chosen; travels: root.chosen && root.chosen === root.here ? "you are here" : "go here" }
    }
}
