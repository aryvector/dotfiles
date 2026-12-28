import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "page.js" as Page
import "signs.js" as Signs

// Every workspace is a small old monitor with its windows in it, and above them stand the windows of the chosen one, each in its
// frame. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit
    readonly property real desk: high - 262           // where the monitors begin
    readonly property string letters: "JKLMUIOP"      // the keys of the first eight; Tab and the mouse go to all
    readonly property int most: 12

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now, and the four after them
    property int sel: 0
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    // From the sizes Hyprland reports, not from the captures and not from the choice: nothing on the page ever moves.
    readonly property real pageX: 40
    readonly property real pageY: 74
    readonly property var cells: Page.arrange(slots.map(w => {
        const [w1 = 0, h1 = 648] = w?.lastIpcObject?.size ?? [];
        return { w: w1 / unit, h: h1 / unit, pic: w1 > 0 && Apps.of(w).emblem !== "bitwarden" };
    }), wide - 2 * pageX, desk - pageY - 76)

    visible: false
    color: "#0b1440"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front

    // Last used first, but the focused window last: the first is always somewhere else to go.
    function order(team) { const all = Windows.teams[team]?.windows ?? []; return [...all.filter(w => w !== here), ...all.filter(w => w === here)] }

    // The monitors: the numbers from 1 on and what else is open. As many as fit, and nobody loses one.
    readonly property int places: Math.floor((wide - 40) / 278)
    readonly property var rooms: {
        const all = Array.from({ length: 9 }, (_, i) => ({ id: i + 1, team: Windows.teams.findIndex(team => team.id === i + 1) }));
        Windows.teams.forEach((team, i) => { if (team.id < 1 || team.id > 9) all.push({ id: team.id, team: i }) });
        for (let i = 8; i >= 0 && all.length > places; i--) if (all[i].team < 0) all.splice(i, 1);
        return all.slice(0, places);
    }
    readonly property real roomX: Math.round((wide - 278 * rooms.length) / 2)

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
        width: Math.round(cell.w); height: Math.round(cell.h) + 60
        title: Apps.title(w) || Apps.of(w).name
        Rectangle { anchors.fill: parent; color: "#0c1444" }        // one sees through some windows
        AppSign { visible: !view.hasContent; t: root.t; c: root.c; w: shot.w; anchors.centerIn: parent; size: Math.min(144, 36 * Math.max(1, Math.floor(shot.cell.h / 72))) }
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
    component Letter: Rectangle {          // its letter, where the flake of the title is
        property int index
        readonly property var cell: root.cells[index] ?? null
        visible: !!cell && index < root.letters.length && !!root.slots[index] && !(mouse.dragged && root.slots[index] === mouse.carried)
        x: Math.round(root.pageX + (cell?.x ?? 0)) + 12; y: Math.round(root.pageY + (cell?.y ?? 0)) + 12
        width: 34; height: 34
        color: index === root.sel ? root.c.lit : root.c.btn
        border { width: 2; color: index === root.sel ? root.c.edge : root.c.edgeOff }
        Mono { t: root.t; anchors.centerIn: parent; bold: true; text: root.letters[parent.index]; color: parent.index === root.sel ? root.c.litFg : root.c.fg }
    }

    Image { anchors.fill: parent; source: Look.picture("coldboot"); sourceSize.width: Math.ceil(Math.max(root.width, root.height * 16 / 9)); fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: "#0b1440"; opacity: 0.45 }
    Shade { x: 0; y: 0; z: 0 }
    Item {
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft

        Bar { t: root.t; width: root.wide }

        Win {
            visible: !root.slots.length
            t: root.t; c: root.c
            anchors.horizontalCenter: parent.horizontalCenter
            y: 2 * Math.round((root.desk - height) / 4)
            width: 640; height: 210
            title: Windows.called(Windows.teams[root.team] ?? 1)
            active: true
            Art { x: 24; y: 34; name: "computer" }
            Mono { t: root.t; bold: true; x: 124; y: 36; text: "No windows here"; color: root.c.fg }
            Mono { t: root.t; x: 124; y: 78; text: "let go of super to go there"; color: root.c.fg }
        }

        // ---- the monitors, on one long board
        Rectangle { y: root.high - 24; width: parent.width; height: 24; color: root.c.barC; Rectangle { width: parent.width; height: 2; color: root.c.edge } Rectangle { y: 2; width: parent.width; height: 6; color: root.c.barB } }
        Repeater {
            model: root.rooms
            Item {
                id: room
                required property var modelData
                required property int index
                readonly property var team: Windows.teams[modelData.team] ?? null
                readonly property bool on: modelData.team === root.team && !mouse.dragged || mouse.aim === index
                readonly property int many: team?.windows.length ?? 0
                readonly property bool here: !!team && team.id === Windows.idOf(Hyprland.focusedWorkspace)
                x: root.roomX + 278 * index + 9; y: root.desk
                width: 260; height: 262
                // the case: pale lavender, darker at the right and below
                Rectangle {
                    y: 10; width: 260; height: 172
                    color: room.on ? "#ffffff" : "#e4e2ff"
                    border { width: 2; color: "#17245a" }
                    Rectangle { x: 252; y: 2; width: 6; height: 168; color: "#b6b4f2" }
                    Rectangle { x: 2; y: 164; width: 256; height: 6; color: "#b6b4f2" }
                    Rectangle { x: 222; y: 154; width: 16; height: 6; color: room.here ? "#ff5f8f" : room.many ? "#86c3f5" : "#9b98e4" }
                    Repeater { model: 5; Rectangle { required property int index; x: 16 + 8 * index; y: 154; width: 4; height: 6; color: "#9b98e4" } }
                    Lies { low: !room.on }
                }
                Rectangle { x: 90; y: 180; width: 80; height: 12; color: "#9b98e4"; border { width: 2; color: "#17245a" } }
                Rectangle {
                    x: 12; y: 22; width: 236; height: 134
                    color: room.on ? root.c.acc : "#17245a"
                    Item {
                        id: glass
                        x: 2; y: 2; width: 232; height: 130
                        clip: true
                        Rectangle { anchors.fill: parent; color: "#0c1444" }
                        Sign { visible: !room.many; anchors.centerIn: parent; name: "flake"; size: 4; ink: "#2b3b91" }
                        Image { visible: room.many > 0; anchors.fill: parent; source: Look.picture("coldboot"); sourceSize.width: 232; fillMode: Image.PreserveAspectCrop; asynchronous: true; opacity: 0.7 }
                        Repeater {      // where its windows stand
                            model: room.many ? room.team.windows.slice(0, 12).sort((a, b) => !!a.lastIpcObject?.floating - !!b.lastIpcObject?.floating || Windows.age(b) - Windows.age(a)) : []
                            Rectangle {
                                required property var modelData
                                readonly property var at: modelData.lastIpcObject?.at ?? [0, 0]
                                readonly property var is: modelData.lastIpcObject?.size ?? [0, 0]
                                readonly property var screen: modelData.monitor ?? null
                                readonly property real part: Math.min(glass.width / (screen?.width ?? 2560), glass.height / (screen?.height ?? 1440))
                                readonly property bool chosen: modelData === root.slots[root.sel]
                                x: 2 * Math.round((at[0] - (screen?.x ?? 0)) * part / 2); y: 2 * Math.round((at[1] - (screen?.y ?? 0)) * part / 2) - 4
                                width: Math.max(20, 2 * Math.round(is[0] * part / 2)); height: Math.max(20, 2 * Math.round(is[1] * part / 2) + 4)
                                color: root.c.bg
                                border { width: 2; color: chosen ? "#ff5f8f" : root.c.edge }
                                Rectangle { x: 2; y: 2; width: parent.width - 4; height: 6; color: parent.chosen ? "#ff5f8f" : root.c.ice }
                                AppSign { visible: parent.width > 40 && parent.height > 44; t: root.t; c: root.c; w: parent.modelData; anchors { centerIn: parent; verticalCenterOffset: 4 } size: 36 }
                            }
                        }
                    }
                }
                Plate {
                    y: 190; width: 260; height: 48
                    c: root.c
                    color: room.on ? root.c.lit : root.c.btn
                    readonly property color ink: room.on ? root.c.litFg : root.c.fg
                    Mono { id: kanji; t: root.t; x: 12; anchors.verticalCenter: parent.verticalCenter; bold: room.on; text: Signs.kanji(room.modelData.id, room.team?.name); color: room.here && !room.on ? root.c.hot : parent.ink; opacity: room.many || room.on ? 1 : 0.6 }
                    Mono { t: root.t; x: 54; anchors.verticalCenter: parent.verticalCenter; width: 200 - 24 - count.width; text: mouse.aim === room.index ? "let go" : room.team?.name ?? Windows.called(room.modelData.id).replace(/^\d+ /, ""); color: parent.ink; opacity: room.many || room.on ? 1 : 0.6 }
                    Mono { id: count; visible: room.many > 0; t: root.t; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: room.many; color: parent.ink }
                }
            }
        }

        // ---- the keys, or what happens where a window is let go
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.desk - 62
            width: 2 * Math.round(hints.width / 2) + 32; height: 46
            color: root.c.bg
            border { width: 2; color: root.c.edge }
            Row {
                id: hints
                anchors.centerIn: parent
                spacing: 24
                Mono { visible: mouse.dragged; t: root.t; anchors.verticalCenter: parent.verticalCenter; color: root.c.fg; text: mouse.aim < 0 ? "carry it to a monitor" : `let go: ${Apps.of(mouse.carried).name} moves to ${Windows.called(Windows.teams[root.rooms[mouse.aim].team] ?? root.rooms[mouse.aim].id)}` }
                Repeater {
                    model: mouse.dragged ? [] : [["tab", "next"], [root.letters.slice(0, Math.max(1, root.slots.length)).split("").join(" "), "that window"], ["up down", "next monitor"], ["1 to 9", "that monitor"], ["esc", "stay"]]
                    Row {
                        required property var modelData
                        spacing: 10
                        anchors.verticalCenter: parent.verticalCenter
                        Mono { t: root.t; bold: true; text: parent.modelData[0]; color: root.c.acc }
                        Mono { t: root.t; text: parent.modelData[1]; color: root.c.fg }
                    }
                }
                Mono { visible: !mouse.dragged && root.wide > 2400; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "drag moves it, middle click closes it"; color: root.c.muted }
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
            readonly property int aim: { const i = dragged ? room(mouseX, mouseY) : -1; return i >= 0 && root.rooms[i].team !== root.team ? i : -1 }      // the monitor under it
            function drop() { carried = null; moved = false }
            function room(x, y) { const i = Math.floor((x - root.roomX) / 278); return y >= root.desk && root.rooms[i] ? i : -1 }
            function shot(x, y) { return root.cells.findIndex(c => x >= c.x + root.pageX && x <= c.x + root.pageX + c.w && y >= c.y + root.pageY && y <= c.y + root.pageY + 60 + c.h) }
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
