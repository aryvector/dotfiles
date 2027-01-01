import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "cut.js" as Shapes
import "page.js" as Page

// The workspaces are leaning slices of the screen. The chosen one is open: the pictures of its windows, each with its key on a red
// plate. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit
    readonly property real floor: high - 42           // the ground, where the bar is
    readonly property string letters: "JKLMUIOP"      // the keys of the first eight; Tab and the mouse go to all
    readonly property int most: 12

    // ---- the slices. Everything about one is measured from its lower left corner; `lean` is how far its top stands to the right.
    readonly property real lean: 150
    readonly property int chosen: rooms.findIndex(room => room.team === team)
    readonly property real broad: Math.max(900, wide * 0.395)
    // The first and the last are half outside the screen, so they get a little more while they are closed.
    readonly property real side: 90
    readonly property int last: rooms.length - 1
    readonly property real narrow: (wide + lean - (chosen < 0 ? 0 : broad) - side * ((chosen !== 0) + (chosen !== last))) / Math.max(1, last + (chosen < 0))
    function start_(i) { return -lean + i * narrow + (i > 0 && chosen !== 0 ? side : 0) + (i > last && chosen !== last ? side : 0) + (chosen >= 0 && i > chosen ? broad - narrow : 0) }
    function slant(y) { return lean * (1 - y / floor) }

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now, and the four after them
    property int sel: 0
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    // From the sizes Hyprland reports, not from the captures and not from the choice.
    readonly property real pageX: Math.max(0, start_(Math.max(0, chosen)) + lean) + 56
    readonly property real pageY: 30
    readonly property var cells: Page.arrange(slots.map(w => {
        const [w1 = 0, h1 = 648] = w?.lastIpcObject?.size ?? [];
        return { w: w1 / unit, h: h1 / unit, pic: w1 > 0 && Apps.of(w).emblem !== "bitwarden" };
    }), broad - 210, floor - 300 - pageY)

    visible: false
    color: c.ink
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front

    // Last used first, but the focused window last: the first is always somewhere else to go.
    function order(team) { const all = Windows.teams[team]?.windows ?? []; return [...all.filter(w => w !== here), ...all.filter(w => w === here)] }

    // The numbers from 1 on and what else is open. As many as fit, and nobody loses one.
    readonly property int places: Math.floor((wide + lean - broad - 2 * side) / 112) + 1
    readonly property var rooms: {
        const all = Array.from({ length: 9 }, (_, i) => ({ id: i + 1, team: Windows.teams.findIndex(team => team.id === i + 1) }));
        Windows.teams.forEach((team, i) => { if (team.id < 1 || team.id > 9) all.push({ id: team.id, team: i }) });
        for (let i = 8; i >= 0 && all.length > places; i--) if (all[i].team < 0) all.splice(i, 1);
        return all.slice(0, places);
    }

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

    component Letter: Slab {          // a key, on red
        property alias text: name.text
        width: 54; height: 46
        lean: 13; lit: true
        fill: root.c.lit
        Big { id: name; t: root.t; size: 38; anchors { centerIn: parent; verticalCenterOffset: 1 } color: root.c.litFg }
    }
    component Shot: Item {       // one window of the chosen workspace
        id: shot
        required property int index
        readonly property var cell: root.cells[index] ?? ({ x: 0, y: 0, w: 0, h: 0, pw: 0, ph: 0 })
        readonly property var w: root.slots[index] ?? null
        readonly property bool held: mouse.dragged && w === mouse.carried      // it hangs on the mouse, smaller
        readonly property bool active: index === root.sel && !!w
        visible: !!w
        x: Math.round(held ? mouse.mouseX + 16 : root.pageX + cell.x)
        y: Math.round(held ? mouse.mouseY + 2 : root.pageY + cell.y + 60)
        scale: held ? Math.min(1, 420 / width, 300 / height) : 1
        transformOrigin: Item.TopLeft
        width: Math.max(1, Math.round(cell.w)); height: Math.max(1, Math.round(cell.h))
        readonly property string outer: Shapes.sheet(width, height, 24)
        Glow { visible: shot.active; anchors.fill: parent; blur: 26 }
        Item {
            anchors.fill: parent
            layer { enabled: shot.visible; effect: MultiEffect { maskEnabled: true; maskSource: stencil; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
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
        // Not a Cut: that draws nothing while it is not to be seen.
        Shape { id: stencil; anchors.fill: parent; visible: false; layer.enabled: true; ShapePath { strokeWidth: -1; fillColor: "#ffffff"; PathSvg { path: root.visible ? shot.outer : "" } } }
        Cut { path: shot.outer; ink: shot.active ? root.t.dark.rim : "#8a4a4e"; thick: shot.active ? 4 : 2 }
        Big { t: root.t; x: 52; y: -42; width: parent.width - x; size: 32; text: Apps.title(shot.w) || Apps.of(shot.w).name; color: shot.active ? root.c.over : "#ffffff"; style: Text.Outline; styleColor: "#c0000000" }
        Letter { visible: shot.index < root.letters.length && !shot.held; x: -18; y: -22; text: root.letters[shot.index] ?? "" }
    }

    Item {
        width: root.wide; height: root.high
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { anchors.fill: parent; color: root.c.bg }

        Repeater {
            model: root.rooms
            Item {
                id: room
                required property var modelData
                required property int index
                readonly property var team: Windows.teams[modelData.team] ?? null
                readonly property bool on: index === root.chosen
                readonly property bool aimed: mouse.aim === index
                readonly property var windows: team?.windows ?? []
                readonly property bool full: windows.length > 0
                readonly property bool dark: full || on      // a picture hangs in it, so the words are pale
                readonly property bool here: !!team && team.id === Windows.idOf(Hyprland.focusedWorkspace)
                readonly property string short_: Windows.called(team ?? modelData.id, true)
                readonly property string word: modelData.id > 0 ? Windows.called(team ?? modelData.id).slice(short_.length).trim() : ""
                x: root.start_(index); width: root.start_(index + 1) - x; height: root.floor
                function edge(y) { return Math.max(-x, root.slant(y)) }                           // where one sees it begin at this height, and how much of it
                function seen(y) { return Math.min(root.wide - x, root.slant(y) + width) - edge(y) }
                // The slice: a box that leans, and what is in it stands straight again.
                Item {
                    width: parent.width; height: parent.height
                    clip: true
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean / room.height, 0, root.lean, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Item {
                        width: room.width + root.lean; height: parent.height
                        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, root.lean / room.height, 0, -root.lean, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Look.light && !room.dark ? root.c.bg : "#16090b" } GradientStop { position: 1; color: Look.light && !room.dark ? root.c.ghost : "#0c0608" } } }
                        Image { visible: room.full && !room.on; anchors.fill: parent; source: visible ? `${Themes.pictures}inari/pieces/slice-${1 + (room.index + 3) % 4}.jpg` : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; retainWhileLoading: true }
                        Rectangle { visible: room.dark; anchors.fill: parent; z: 1; gradient: Gradient { GradientStop { position: 0; color: room.on ? "#a00a0507" : "#800a0507" } GradientStop { position: 1; color: room.on ? "#d80a0507" : "#c00a0507" } } }
                        Loader { active: room.on; anchors.fill: parent; sourceComponent: Hung { t: root.t; sourceSize.height: Math.min(1440, root.screen?.height ?? 1440); fillMode: Image.PreserveAspectCrop; horizontalAlignment: Image.AlignHCenter } }
                        Rectangle { visible: room.aimed; z: 2; anchors.fill: parent; color: root.t.dark.lit; opacity: 0.35 }
                    }
                }

                // ---- its number, and what it is called
                Slash { visible: room.here; x1: number.x - 10; y1: number.y + number.height * 0.5 + number.font.pixelSize * 0.42; x2: number.x + number.width + 26; y2: y1 - 14; thick: 7 }
                Big {
                    id: number
                    readonly property bool known: room.modelData.id > 0
                    readonly property int most: known ? room.on ? 230 : 150 : room.on ? 110 : 48
                    t: root.t; size: known && room.short_.length > 1 ? most * 0.62 : most
                    x: Math.max(room.on ? 60 - room.x : 0, room.edge(root.floor - 160) + (room.on ? 60 : known ? 30 : 16)); width: known ? implicitWidth : Math.min(implicitWidth, room.seen(root.floor) - 26)
                    y: root.floor - (room.on ? 154 : 138) - height / 2
                    text: room.short_
                    color: room.on ? root.c.over : room.full ? "#ffffff" : Look.light ? root.c.sleeps : "#4a2a2e"
                }
                Column {
                    visible: room.on
                    x: number.x + number.width + 44; y: root.floor - 170
                    width: room.width - x - 20
                    Big { visible: text; t: root.t; width: parent.width; size: 38; text: room.word; color: "#ffffff" }
                    Say { t: root.t; text: !room.full ? "nobody here" : room.windows.length + (room.windows.length === 1 ? " window" : " windows"); color: "#fbf4ea" }
                    Say { t: root.t; size: 24; width: parent.width; text: !room.full ? "let go of super to go there" : "press a letter to go there"; color: "#c8b4ac" }
                }
                Say {
                    visible: !room.on && (!room.full || !!room.word || room.aimed)
                    t: root.t; size: 24
                    x: room.edge(root.floor - 310) + 24; y: root.floor - 298 - height; width: Math.min(room.seen(root.floor - 300), room.width) - 14
                    wrapMode: Text.WordWrap; maximumLineCount: 2; lineHeight: 0.9
                    text: room.aimed ? "let go" : room.word || "nobody here"
                    color: room.aimed ? root.c.litFg : room.full ? "#fbf4ea" : Look.light ? root.c.muted : "#8a6a68"
                }

                // ---- who is in it, while it is closed
                Repeater {
                    model: room.on ? 0 : Math.min(5, room.windows.length)
                    Item {
                        id: one
                        required property int index
                        readonly property var w: room.windows[index] ?? null
                        readonly property bool rest: index === 4 && room.windows.length > 5      // no room for all of them
                        readonly property int pitch: Math.min(260, Math.floor((root.floor - 460) / Math.min(5, room.windows.length)))
                        readonly property int size: pitch > 200 ? 76 : 60
                        y: Math.min(360, root.floor - 340 - pitch * Math.min(5, room.windows.length)) + index * pitch; x: room.edge(y + 50); width: room.seen(y + 50); height: 140
                        AppSign { visible: !one.rest; anchors.horizontalCenter: parent.horizontalCenter; t: root.t; w: one.w; size: one.size; ink: "#fbf4ea" }
                        Say { t: root.t; size: 24; y: one.size + 12; x: 20; width: parent.width - 40; horizontalAlignment: Text.AlignHCenter; text: one.rest ? `and ${room.windows.length - 4} more` : Apps.title(one.w) || Apps.of(one.w).name; color: "#fbf4ea"; style: Text.Outline; styleColor: "#a0000000" }
                    }
                }
            }
        }
        // ---- the cuts between them
        Repeater {
            model: root.rooms.length + 1
            Slash {
                required property int index
                readonly property bool near: index === root.chosen || index === root.chosen + 1
                readonly property real at: root.start_(index)
                x1: at + root.lean; y1: -30; x2: at - 3; y2: root.floor + 20; thick: near ? 8 : 4
            }
        }
        Runner { visible: root.visible && Look.motion !== "none"; by: 3; foot: root.floor; from: to - 420; to: Math.max(0, root.start_(Math.max(0, root.chosen))) + Math.min(560, root.broad - 340); lively: Look.motion === "full" }

        // ---- the ground, with the keys, or what happens where a window is let go
        Item {
            y: root.floor; width: parent.width; height: 42
            Cut { path: Shapes.leaves(root.wide, 24, 90, 5); fill: "#b0182a" }
            Cut { path: Shapes.leaves(root.wide, 18, 60, 9, true); fill: "#7d1020" }
            Rectangle { anchors.fill: parent; color: root.c.ground }
            Rectangle { width: parent.width; height: 2; color: root.c.red }
            Cut { x: parent.width / 2 - 130; y: -22; path: "M0 23L40 0H220L260 23V64H0Z"; fill: root.c.ground }
            Cut { x: parent.width / 2 - 130; y: -22; path: "M0 23L40 1H220L260 23"; ink: root.c.red; thick: 2 }
            Crest { anchors.horizontalCenter: parent.horizontalCenter; y: 42 - 128; high: 116 }
            component Hint: Row {
                property var list: []
                height: parent.height
                spacing: 28
                Repeater {
                    model: parent.list
                    Row {
                        required property var modelData
                        spacing: 10
                        anchors.verticalCenter: parent.verticalCenter
                        Say { t: root.t; size: 22; text: parent.modelData[0]; color: root.c.groundHot }
                        Say { t: root.t; size: 22; text: parent.modelData[1]; color: root.c.onGround }
                    }
                }
            }
            Hint { visible: !mouse.dragged; x: 30; list: [["tab", "next"], [root.letters.slice(0, Math.max(1, root.slots.length)).split("").join(" "), "that window"], ["up down", "next workspace"]] }
            Hint { visible: !mouse.dragged; x: parent.width - 30 - width; list: [["1 to 9", "that workspace"], ["esc", "stay"], ...(root.wide > 2300 ? [["drag", "moves it"], ["middle click", "closes it"]] : [])] }
            Say { visible: mouse.dragged; t: root.t; size: 23; x: 30; height: 42; width: parent.width / 2 - 180; verticalAlignment: Text.AlignVCenter; color: root.c.onGround; text: mouse.aim < 0 ? "carry it to another slice" : `let go: ${Apps.of(mouse.carried).name} moves to ${Windows.called(Windows.teams[root.rooms[mouse.aim].team] ?? root.rooms[mouse.aim].id)}` }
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
            readonly property int aim: { const i = dragged ? room(mouseX, mouseY) : -1; return i >= 0 && root.rooms[i].team !== root.team ? i : -1 }      // the slice under it
            function drop() { carried = null; moved = false }
            function room(x, y) {
                if (y >= root.floor) return -1;
                for (let i = root.rooms.length - 1; i >= 0; i--) if (x >= root.start_(i) + root.slant(y)) return i;
                return 0;
            }
            function shot(x, y) { return root.cells.findIndex(c => x >= c.x + root.pageX && x <= c.x + root.pageX + c.w && y >= c.y + root.pageY + 14 && y <= c.y + root.pageY + 60 + c.h) }
            // The slice under the pointer opens around it, so it stays under it.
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
        Repeater { model: root.most; Shot { z: held ? 2 : 0 } }
    }
}
