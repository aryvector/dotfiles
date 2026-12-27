import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "page.js" as Page
import "signs.js" as Signs

// The house with nine windows: each workspace is a room, lit while somebody is in, with its windows small behind the glass. Above
// it stand the windows of the chosen room. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit
    readonly property real house: high - 270          // where the house begins

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property int sel: 0
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    // From the sizes Hyprland reports, not from the captures and not from the choice: nothing on the page ever moves.
    readonly property real pageX: 48
    readonly property real pageY: 58
    readonly property var cells: Page.arrange(slots.map(w => {
        const [w1 = 0, h1 = 648] = w?.lastIpcObject?.size ?? [];
        return { w: w1 / unit, h: h1 / unit, pic: w1 > 0 && Apps.of(w).emblem !== "bitwarden" };
    }), wide - 2 * pageX, house - pageY - 60)

    visible: false
    color: c.ink
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front

    // Last used first, but the focused window last: the first is always somewhere else to go.
    function order(team) { const all = Windows.teams[team]?.windows ?? []; return [...all.filter(w => w !== here), ...all.filter(w => w === here)] }

    // The rooms of the house: the numbers from 1 on and what else is open. As many as fit, and nobody loses a room.
    readonly property int most: Math.floor((wide - 40) / 278)
    readonly property var rooms: {
        const all = Array.from({ length: 9 }, (_, i) => ({ id: i + 1, team: Windows.teams.findIndex(team => team.id === i + 1) }));
        Windows.teams.forEach((team, i) => { if (team.id < 1 || team.id > 9) all.push({ id: team.id, team: i }) });
        for (let i = 8; i >= 0 && all.length > most; i--) if (all[i].team < 0) all.splice(i, 1);
        return all.slice(0, most);
    }
    readonly property real roomX: Math.round((wide - 278 * rooms.length) / 2)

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
            state: JSON.stringify(root.cells.map((c, i) => [root.slots[i]?.address, ...[c.x + root.pageX, c.y + root.pageY, c.w, c.h, c.pw, c.ph].map(v => Math.round(v * root.unit))]))
        }
    }

    component Shot: Win {       // one window of the chosen room
        id: shot
        required property int index
        readonly property var cell: root.cells[index] ?? ({ x: 0, y: 0, w: 0, h: 0, pw: 0, ph: 0 })
        readonly property var w: root.slots[index] ?? null
        readonly property bool held: mouse.dragged && w === mouse.carried      // it hangs on the mouse, smaller
        t: root.t; c: root.c
        visible: !!w
        active: index === root.sel && !!w
        x: held ? mouse.mouseX + 16 : root.pageX + cell.x
        y: held ? mouse.mouseY + 2 : root.pageY + cell.y
        z: held ? 1 : 0
        scale: held ? Math.min(1, 420 / width, 300 / height) : 1
        transformOrigin: Item.TopLeft
        width: cell.w; height: cell.h + 38
        title: ("JKLMUIOP"[index] ?? "") + "  " + (Apps.title(w) || Apps.of(w).name.toLowerCase())
        sub: Apps.title(w) ? Apps.of(w).name.toLowerCase() : ""
        icon: Signs.of(Apps.of(w))
        Emblem { visible: !view.hasContent; t: root.t; w: shot.w; anchors.centerIn: parent; width: Math.min(128, 0.5 * Math.min(shot.width, shot.height)); height: width }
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

    Image { anchors.fill: parent; source: Themes.pictures + "mix/place/wall.png"; fillMode: Image.PreserveAspectCrop; smooth: false }
    Item {
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft

        Bar { t: root.t; width: root.wide; shown: root.team; chosen: root.slots[root.sel] ?? null }

        Column {
            visible: !root.slots.length
            anchors.horizontalCenter: parent.horizontalCenter
            y: (root.house - height) / 2
            spacing: 14
            Hand { anchors.horizontalCenter: parent.horizontalCenter; size: 46; text: "nobody in"; color: root.c.fg }
            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: "let go of super to move in"; color: root.c.muted }
        }

        // ---- the house
        Rectangle { x: root.roomX - 12; y: root.house; width: 278 * root.rooms.length + 24; height: 260; color: root.c.bg; border { width: 2; color: root.c.acc } Image { anchors { fill: parent; margins: 2 } source: Qt.resolvedUrl("art/night/bricks.png"); fillMode: Image.Tile; smooth: false } }
        Rectangle { x: root.roomX - 20; y: root.house - 8; width: 278 * root.rooms.length + 40; height: 16; color: root.c.shade; border { width: 2; color: root.c.acc } Snow {} }
        Repeater {
            model: root.rooms
            Item {
                id: room
                required property var modelData
                required property int index
                readonly property var team: Windows.teams[modelData.team] ?? null
                readonly property bool on: modelData.team === root.team && !mouse.dragged || mouse.aim === index
                readonly property int many: team?.windows.length ?? 0
                x: root.roomX + 278 * index + 9; y: root.house + 26
                width: 260; height: 222
                Glow { visible: room.on; lit: true }
                Rectangle { anchors.fill: glass; anchors.margins: -4; color: room.on ? root.c.lit : room.many ? root.c.acc : root.c.shade }
                Item {
                    id: glass
                    width: 260; height: 144
                    clip: true
                    Art { name: "pane" }
                    Image {
                        visible: room.many > 0
                        width: 264; height: 144
                        source: visible ? `${Themes.pictures}mix/small/th-${["roof", "corner", "train", "shop", "hill", "cafe"][(room.index * 5 + 1) % 6]}.png` : ""
                        fillMode: Image.PreserveAspectCrop
                        smooth: false
                    }
                    Repeater {      // where its windows stand
                        model: room.many ? room.team.windows.slice(0, 8) : []
                        Rectangle {
                            required property var modelData
                            readonly property var at: modelData.lastIpcObject?.at ?? [0, 0]
                            readonly property var is: modelData.lastIpcObject?.size ?? [0, 0]
                            readonly property var on: modelData.monitor ?? null
                            x: 30 + Math.round((at[0] - (on?.x ?? 0)) / (root.screen?.width ?? 2560) * 200); y: 14 + Math.round((at[1] - (on?.y ?? 0)) / (root.screen?.height ?? 1440) * 122)
                            width: Math.max(12, Math.round(is[0] / (root.screen?.width ?? 2560) * 200)); height: Math.max(10, Math.round(is[1] / (root.screen?.height ?? 1440) * 122))
                            color: root.c.bg
                            border { width: 2; color: modelData === root.slots[root.sel] ? root.c.fg : root.c.acc }
                            Rectangle { x: 2; y: 2; width: parent.width - 4; height: 4; color: parent.border.color }
                        }
                    }
                    Art { visible: room.many > 0; name: visible ? "curtain" : "" }
                    Art { visible: room.many > 0; name: visible ? "curtain" : ""; x: 212; mirror: true }
                }
                Rectangle {
                    y: 154
                    width: 260; height: 66
                    color: room.on ? root.c.lit : root.c.ink
                    border { width: 2; color: root.c.shade }
                    Hand { id: number; x: 14; anchors.verticalCenter: parent.verticalCenter; size: 24; text: room.modelData.id > 0 ? room.modelData.id : room.team?.mark ?? ""; color: room.on ? root.c.ink : room.many ? root.c.fg : root.c.muted }
                    Mono { t: root.t; x: 66; y: room.many || room.team ? 8 : 20; width: 186; text: room.team?.name ?? "nobody in"; color: room.on ? root.c.ink : room.many ? root.c.fg : root.c.muted }
                    Mono { t: root.t; visible: !!room.team; x: 66; y: 34; width: 150; text: mouse.aim === room.index ? "let go" : room.many ? room.many + (room.many === 1 ? " window" : " windows") : "nobody in"; color: room.on ? root.c.litSoft : root.c.muted }
                    Hearts { visible: !!room.team && room.team.id === Windows.idOf(Hyprland.focusedWorkspace); anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } count: 1; size: 13; value: 1; on: room.on ? "lit" : "" }
                }
            }
        }

        // ---- the keys, or what happens where a window is let go
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.house - 60
            width: hints.width + 36; height: 42
            color: root.c.bg
            border { width: 2; color: root.c.shade }
            Row {
                id: hints
                anchors.centerIn: parent
                spacing: 26
                Mono { visible: mouse.dragged; t: root.t; anchors.verticalCenter: parent.verticalCenter; color: root.c.fg; text: mouse.aim < 0 ? "carry it to a room of the house" : `let go: ${Apps.of(mouse.carried).name.toLowerCase()} moves to ${Windows.called(Windows.teams[root.rooms[mouse.aim].team] ?? root.rooms[mouse.aim].id)}` }
                component Hint: Key { t: root.t; c: root.c; visible: !mouse.dragged }
                Hint { keys: ["tab"]; label: "next" }
                Hint { keys: ["J", "K", "L", "M", "U", "I", "O", "P"].slice(0, Math.max(1, root.slots.length)); label: "that window" }
                Hint { keys: ["up", "down"]; label: "next room" }
                Hint { keys: ["1 … 9"]; label: "that room" }
                Hint { keys: ["esc"]; label: "stay" }
                Mono { visible: !mouse.dragged && root.wide > 2400; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "drag a window to a room, middle click closes it"; color: root.c.muted }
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
            readonly property int aim: { const i = dragged ? room(mouseX, mouseY) : -1; return i >= 0 && root.rooms[i].team !== root.team ? i : -1 }      // the room under it
            function drop() { carried = null; moved = false }
            function room(x, y) { const i = Math.floor((x - root.roomX) / 278); return y >= root.house && root.rooms[i] ? i : -1 }
            function shot(x, y) { return root.cells.findIndex(c => x >= c.x + root.pageX && x <= c.x + root.pageX + c.w && y >= c.y + root.pageY && y <= c.y + root.pageY + 38 + c.h) }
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
        Repeater { model: 8; Shot { z: held ? 2 : -1 } }
    }
}
