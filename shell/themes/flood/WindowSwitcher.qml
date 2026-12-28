import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "page.js" as Page
import "beasts.js" as Beasts

// The workspaces are the creatures of the bar, larger, on black ground, and above them stand the windows of the chosen one, each
// in its frame: the chosen one burns. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit
    readonly property real desk: high - 300           // where the cards begin
    readonly property string letters: "JKLMUIOP"      // the keys of the first eight; Tab and the mouse go to all
    readonly property int most: 12

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now, and the four after them
    property int sel: 0
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    // From the sizes Hyprland reports, not from the captures and not from the choice: nothing on the page ever moves.
    readonly property real pageX: 56
    readonly property real pageY: 26
    readonly property var cells: Page.arrange(slots.map(w => {
        const [w1 = 0, h1 = 648] = w?.lastIpcObject?.size ?? [];
        return { w: w1 / unit, h: h1 / unit, pic: w1 > 0 && Apps.of(w).emblem !== "bitwarden" };
    }), wide - 2 * pageX, desk - pageY - 30)

    visible: false
    color: c.ink
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front

    // Last used first, but the focused window last: the first is always somewhere else to go.
    function order(team) { const all = Windows.teams[team]?.windows ?? []; return [...all.filter(w => w !== here), ...all.filter(w => w === here)] }

    // The cards: the numbers from 1 on and what else is open. As many as fit, and nobody loses one.
    readonly property int places: Math.floor((wide - 40) / 264)
    readonly property var rooms: {
        const all = Array.from({ length: 9 }, (_, i) => ({ id: i + 1, team: Windows.teams.findIndex(team => team.id === i + 1) }));
        Windows.teams.forEach((team, i) => { if (team.id < 1 || team.id > 9) all.push({ id: team.id, team: i }) });
        for (let i = 8; i >= 0 && all.length > places; i--) if (all[i].team < 0) all.splice(i, 1);
        return all.slice(0, places);
    }
    readonly property real roomX: Math.round((wide - 264 * rooms.length) / 2)

    function show(index) {
        team = index;
        space = Windows.teams[index]?.id ?? 0;
        slots = order(index).slice(0, root.most);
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
    // The next window, across the workspaces and round again.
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
            const next = [...stay, ...now.filter(w => !stay.includes(w))].slice(0, root.most);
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
            state: JSON.stringify(root.cells.map((c, i) => [root.slots[i]?.address, ...[c.x + root.pageX, c.y + root.pageY, c.w, c.h, c.pw, c.ph].map(v => Math.round(v * root.unit))]))
        }
    }

    component Shot: Win {       // one window of the chosen workspace
        id: shot
        required property int index
        readonly property var cell: root.cells[index] ?? ({ x: 0, y: 0, w: 0, h: 0, pw: 0, ph: 0 })
        readonly property var w: root.slots[index] ?? null
        readonly property bool held: mouse.dragged && w === mouse.carried      // it hangs on the mouse, smaller
        t: root.t; c: root.c
        visible: !!w
        active: index === root.sel && !!w
        x: Math.round(held ? mouse.mouseX + 16 : root.pageX + cell.x)
        y: Math.round(held ? mouse.mouseY + 2 : root.pageY + cell.y)
        scale: held ? Math.min(1, 420 / width, 300 / height) : 1
        transformOrigin: Item.TopLeft
        width: Math.round(cell.w); height: Math.round(cell.h) + 68
        title: Apps.title(w) || Apps.of(w).name
        Rectangle { anchors.fill: parent; color: root.c.bg }        // one sees through some windows
        AppSign { visible: !view.hasContent; t: root.t; ink: root.c.acc; w: shot.w; anchors.centerIn: parent; size: Math.min(144, 36 * Math.max(1, Math.floor(shot.cell.h / 72))) }
        WindowView {
            id: view
            anchors.centerIn: parent
            width: shot.cell.pw; height: shot.cell.ph
            w: shot.w; capture: root.visible; every: mouse.dragged ? 0 : shot.active ? 33 : 400
            // Text shrunk by more than half loses strokes otherwise.
            layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
            // The window got another size since Hyprland was asked.
            onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.01) Hyprland.refreshToplevels()
        }
    }
    component Letter: Plate {          // its key
        id: letter
        property int index
        readonly property var cell: root.cells[index] ?? null
        c: root.c
        on: index === root.sel
        visible: !!cell && index < root.letters.length && !!root.slots[index] && !(mouse.dragged && root.slots[index] === mouse.carried)
        x: Math.round(root.pageX + (cell?.x ?? 0)) + 18; y: Math.round(root.pageY + (cell?.y ?? 0)) + 70
        width: 46; height: 44
        Mono { t: root.t; anchors.centerIn: parent; bold: true; text: root.letters[letter.index]; color: letter.on ? root.c.litFg : root.c.fg }
    }

    Hung { anchors.fill: parent; t: root.t; sourceSize.width: Math.ceil(Math.max(root.width, root.height * 16 / 9)); fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: root.c.ink; opacity: 0.45 }
    Item {
        width: root.wide; height: root.high
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft

        // ---- nobody here
        Column {
            visible: !root.slots.length
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round((root.desk - height) / 2)
            Beast { anchors.horizontalCenter: parent.horizontalCenter; name: "cat"; high: 300; ink: root.c.ink }
            Face {
                c: root.c; ink: true
                width: nobody.width + 80; height: 130
                Title { id: nobody; x: 40; y: 14; t: root.t; size: 48; text: "nobody here"; ink: root.c.groundHot }
                Say { t: root.t; x: 40; y: 78; text: "let go of super to go there"; color: root.c.onGround }
            }
        }

        // ---- the cards, on the ground
        Face { c: root.c; ink: true; seed: 9; off: 5; x: -10; y: root.high - 196; width: parent.width + 20; height: 220 }
        Repeater {
            model: root.rooms
            Item {
                id: room
                required property var modelData
                required property int index
                readonly property var team: Windows.teams[modelData.team] ?? null
                readonly property bool on: modelData.team === root.team && !mouse.dragged || mouse.aim === index
                readonly property int many: team?.windows.length ?? 0
                readonly property bool full: on || many > 0
                readonly property bool here: !!team && team.id === Windows.idOf(Hyprland.focusedWorkspace)
                readonly property string creature: Beasts.order[modelData.id - 1] ?? ""
                x: root.roomX + 264 * index; y: root.desk
                width: 264; height: 300
                Item {
                    id: card
                    width: room.on ? 178 : 124; height: room.on ? 188 : 108
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 200 - height
                    rotation: [-1.5, 1, -1, 1.5, -1, 1][room.index % 6]
                    Sheet { anchors.fill: parent; seed: room.index + 3; fill: room.full ? root.t.tints[room.index % 6] : root.c.groundCard; ink: root.c.eye; thick: room.on ? 5 : 0 }
                    Item {
                        visible: !!room.creature
                        anchors.fill: parent
                        clip: true
                        Beast { anchors.horizontalCenter: parent.horizontalCenter; y: room.on ? 16 : 10; name: room.creature; high: (["cat", "flat"].includes(name) ? 1 : 1.75) * (room.on ? 165 : 96); ink: room.full ? "#0d0304" : root.c.groundMuted; opacity: room.full ? 1 : 0.5 }
                    }
                    Big { visible: !room.creature; t: root.t; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 12); size: room.modelData.id > 0 ? room.on ? 96 : 60 : 30; text: Windows.called(room.team ?? room.modelData.id, true); color: room.full ? "#0d0304" : root.c.groundMuted }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 206; height: 40
                    spacing: 12
                    Say { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 190); text: mouse.aim === room.index ? "let go" : Windows.called(room.team ?? room.modelData.id); color: room.on ? root.c.groundHot : room.full ? root.c.onGround : root.c.groundMuted }
                    Eye { visible: room.here; anchors.verticalCenter: parent.verticalCenter; c: root.c; r: 12; count: 2 }      // one is here
                    Say { visible: room.many > 0; t: root.t; size: 24; anchors.verticalCenter: parent.verticalCenter; text: room.many; color: root.c.groundMuted }
                }
            }
        }

        // ---- the keys, or what happens where a window is let go
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.high - 48; height: 40
            spacing: 26
            Say { visible: mouse.dragged; t: root.t; size: 24; anchors.verticalCenter: parent.verticalCenter; color: root.c.onGround; text: mouse.aim < 0 ? "carry it to a card" : `let go: ${Apps.of(mouse.carried).name} moves to ${Windows.called(Windows.teams[root.rooms[mouse.aim].team] ?? root.rooms[mouse.aim].id)}` }
            Repeater {
                model: mouse.dragged ? [] : [["tab", "next"], [root.letters.slice(0, Math.max(1, root.slots.length)).split("").join(" "), "that window"], ["up down", "next workspace"], ["1 to 9", "that workspace"], ["esc", "stay"]]
                Row {
                    required property var modelData
                    spacing: 10
                    anchors.verticalCenter: parent.verticalCenter
                    Say { t: root.t; size: 24; text: parent.modelData[0]; color: root.c.groundHot }
                    Say { t: root.t; size: 24; text: parent.modelData[1]; color: root.c.onGround }
                }
            }
            Say { visible: !mouse.dragged && root.wide > 2400; t: root.t; size: 24; anchors.verticalCenter: parent.verticalCenter; text: "drag moves it, middle click closes it"; color: root.c.groundMuted }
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
            readonly property int aim: { const i = dragged ? room(mouseX, mouseY) : -1; return i >= 0 && root.rooms[i].team !== root.team ? i : -1 }      // the card under it
            function drop() { carried = null; moved = false }
            function room(x, y) { const i = Math.floor((x - root.roomX) / 264); return y >= root.desk && root.rooms[i] ? i : -1 }
            function shot(x, y) { return root.cells.findIndex(c => x >= c.x + root.pageX && x <= c.x + root.pageX + c.w && y >= c.y + root.pageY && y <= c.y + root.pageY + 68 + c.h) }
            function choose(x, y) {
                const window = shot(x, y), at = room(x, y);
                if (window >= 0) root.sel = window;
                else if (at >= 0 && root.rooms[at].team >= 0 && root.rooms[at].team !== root.team) root.show(root.rooms[at].team);
                return window >= 0;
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
                carried = choose(event.x, event.y) ? root.slots[root.sel] ?? null : null;
            }
            onReleased: event => {
                if (event.button === Qt.MiddleButton) { if (!moved) { Windows.close(carried); drop() } return }
                const w = carried, to = root.rooms[aim], was = moved, at = root.rooms[room(event.x, event.y)];
                drop();
                if (was) { if (to) Windows.send(w, Windows.teams[to.team]?.to ?? to.id); return }
                Hyprland.dispatch('hl.dsp.submap("reset")');
                if (at && at.team < 0) { Windows.enter({ to: String(at.id) }); root.leave() } else root.go();
            }
            onCanceled: drop()
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }
        Repeater { model: root.most; Shot { z: held ? 2 : -1 } }
        Repeater { model: root.letters.length; Letter { required property int modelData; index: modelData; z: -1 } }
    }
}
