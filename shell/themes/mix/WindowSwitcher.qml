import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "page.js" as Page

// Koma okuri, frame by frame. On the left every window of every workspace is a band, on the right the windows of the
// chosen workspace are the koma of one page. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real foot: (screen?.height ?? 1440) / unit - 64      // where the bar begins

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property int sel: 0
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    // From the sizes Hyprland reports, not from the captures and not from the choice: nothing on the page ever moves.
    readonly property real pageX: 872
    readonly property var cells: Page.arrange(slots.map(w => {
        const [w1 = 0, h1 = 648] = w?.lastIpcObject?.size ?? [];
        return { w: w1 / unit, h: h1 / unit, pic: w1 > 0 && Apps.of(w).emblem !== "bitwarden" };
    }), wide - pageX - 60, foot - 60)

    visible: false
    color: c.bg
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front

    // Last used first, but the focused window last: the first band is always somewhere else to go.
    function order(team) { const all = Windows.teams[team]?.windows ?? []; return [...all.filter(w => w !== here), ...all.filter(w => w === here)] }

    // ---- the bands: { team, first (of its workspace), w, slot, y, h }
    readonly property var bands: {
        const all = [];
        Windows.teams.forEach((one, i) => {
            const own = i === team ? [...slots, ...order(i).filter(w => !slots.includes(w))] : order(i);
            (own.length ? own : [null]).forEach((w, n) => all.push({ team: i, first: !n, w, slot: i === team && n < slots.length ? n : -1, chosen: i === team && n === sel }));
        });
        const gaps = 4 * (all.length - 1) + 8 * (Windows.teams.length - 1), room = foot - 76, least = 56;      // under them is the place for a new workspace
        const big = (all.length - 1) * least + gaps + 434 <= room ? 434 : 236;                 // without the list of keys
        const small = Math.max(least, Math.min(78, (room - gaps - big) / Math.max(1, all.length - 1)));
        let y = 0;
        for (const band of all) {
            if (band.first && band !== all[0]) y += 8;
            band.y = y;
            band.h = band.chosen ? big : small;
            y += band.h + 4;
        }
        // More than fit: the chosen one stays on the screen.
        const chosen = all.find(band => band.chosen), over = y - 4 - room;
        if (over > 0 && chosen) { const up = Math.max(0, Math.min(over, chosen.y + chosen.h / 2 - room / 2)); for (const band of all) band.y -= up }
        return all;
    }
    // Where each workspace stands on the left, and at the end a new one.
    readonly property var blocks: {
        const all = Windows.teams.map((_, i) => { const own = bands.filter(band => band.team === i), y = own[0]?.y ?? 0, last = own[own.length - 1]; return { y, h: last ? last.y + last.h - y : 0 } });
        const last = all[all.length - 1];
        return [...all, { y: Math.min(last ? last.y + last.h + 12 : 0, foot - 72), h: 64 }];
    }
    readonly property bool roomy: (bands.find(band => band.chosen)?.h ?? 434) > 300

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
    // The next band, across the workspaces and round again.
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
            state: JSON.stringify(root.cells.map((c, i) => [root.slots[i]?.address, ...[c.x + root.pageX, c.y + 14, c.w, c.h, c.pw, c.ph].map(v => Math.round(v * root.unit))]))
        }
    }

    component Said: Mono { t: root.t; color: root.c.muted; font.pixelSize: 15 }

    Item {
        width: root.wide; height: root.foot + 64
        scale: root.unit
        transformOrigin: Item.TopLeft

        // ---- the page: the lines of the tape, and the koma on it
        Item {
            x: 836
            width: parent.width - x; height: root.foot
            Ground { anchors.fill: parent; c: root.c }
            Rectangle { y: 428; width: parent.width; height: 4; color: root.c.acc }
            Rectangle { width: 2; height: parent.height; color: root.c.fg }
        }
        Item {
            x: root.pageX; y: 14
            z: mouse.dragged ? 1 : 0
            Repeater {
                model: 8
                Koma {
                    readonly property bool held: mouse.dragged && w === mouse.carried      // it hangs on the mouse, smaller
                    x: held ? mouse.mouseX + 16 - root.pageX : cell.x
                    y: held ? mouse.mouseY + 2 : cell.y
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
            Column {
                visible: !root.slots.length
                x: (root.wide - root.pageX - 60 - width) / 2; y: 560
                spacing: 14
                Kana { anchors.horizontalCenter: parent.horizontalCenter; text: "一時停止"; color: root.c.fg; font.pixelSize: 96; Rectangle { z: -1; anchors { fill: parent; margins: -24 } color: root.c.bg } }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; t: root.t; text: "an empty page. let go of super to go there"; color: root.c.fg; font.pixelSize: 26; Rectangle { z: -1; anchors { fill: parent; margins: -12 } color: root.c.bg } }
            }
        }

        // ---- the bands
        Item {
            width: 836; height: root.foot
            clip: true

            Repeater {      // the rail: one cell for each workspace, and its number is the key
                model: Windows.teams
                Rectangle {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property var own: root.blocks[index] ?? ({ y: 0, h: 0 })
                    readonly property bool on: index === root.team
                    readonly property color ink: !on ? root.c.fg : mouse.dragged ? root.c.fg : root.t.dark.onAcc
                    y: own.y
                    width: 76; height: own.h
                    color: !on ? "transparent" : mouse.dragged ? root.c.back : root.c.acc
                    Dashes { visible: !cell.on && cell.index > 0; y: -6; width: 76; height: 1; color: root.c.line }
                    Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 10; text: cell.modelData.mark; color: cell.ink; font { pixelSize: 30; bold: true } }
                    Said { visible: cell.modelData.id === Windows.idOf(Hyprland.focusedWorkspace) && cell.height > 66; anchors.horizontalCenter: parent.horizontalCenter; y: 50; text: "here"; color: cell.on ? cell.ink : root.c.muted; font.pixelSize: 14 }
                }
            }
            Repeater {
                model: root.bands.length
                Rectangle {
                    id: band
                    required property int index
                    readonly property var own: root.bands[index] ?? ({ team: 0, w: null, slot: -1, chosen: false, y: 0, h: 0 })
                    readonly property var w: own.w
                    readonly property var app: Apps.of(w)
                    readonly property string letter: own.slot >= 0 ? "JKLMUIOP"[own.slot] ?? "" : ""
                    readonly property string stands: !w ? "" : w === root.here ? "you are here" : w.lastIpcObject?.floating ? "floating" : "tiled"
                    x: 88; y: own.y
                    width: 736; height: own.h
                    color: root.c.bg
                    Dashes { visible: !band.own.chosen; y: parent.height + 1; width: parent.width; height: 1; color: root.c.ghost }

                    Item {      // a small one
                        visible: !band.own.chosen
                        anchors.fill: parent
                        Emblem { visible: !!band.w; x: 16; anchors.verticalCenter: parent.verticalCenter; width: Math.min(48, band.height - 12); height: width; t: root.t; w: band.w }
                        Mono { id: name; t: root.t; x: 82; anchors.verticalCenter: parent.verticalCenter; width: 150; text: band.w ? band.app.name.toLowerCase() : "empty"; color: band.w ? root.c.fg : root.c.muted; font { pixelSize: 20; bold: !!band.w } }
                        Serif { t: root.t; anchors { left: name.right; leftMargin: 14; right: stands.left; rightMargin: 18; verticalCenter: parent.verticalCenter } text: Apps.title(band.w); color: root.c.muted }
                        Said { id: stands; anchors { right: parent.right; rightMargin: 66; verticalCenter: parent.verticalCenter } text: band.stands }
                        Key { t: root.t; c: root.c; visible: band.letter; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } keys: [band.letter] }
                    }
                    Loader {    // the chosen one
                        active: band.own.chosen
                        anchors.fill: parent
                        sourceComponent: Item {
                            Rectangle { width: 6; height: parent.height; color: root.c.acc }
                            Emblem { visible: !!band.w; id: picture; x: 28; y: 26; width: 96; height: 96; t: root.t; w: band.w }
                            Column {
                                x: band.w ? 148 : 28; y: 24
                                width: parent.width - x - 26
                                spacing: 10
                                Row {
                                    spacing: 16
                                    Mono { t: root.t; width: Math.min(implicitWidth, 480); text: band.w ? band.app.name.toLowerCase() : `workspace ${Windows.teams[band.own.team] ? Windows.called(Windows.teams[band.own.team]) : ""}`; color: root.c.fg; font { pixelSize: 38; bold: true } }
                                    Key { t: root.t; c: root.c; visible: band.letter; anchors.verticalCenter: parent.verticalCenter; keys: [band.letter]; lit: true }
                                }
                                Serif { visible: text; t: root.t; width: parent.width; text: band.w ? Apps.title(band.w) : "nothing is open here"; color: root.c.fg; font.pixelSize: 28; wrapMode: Text.Wrap; maximumLineCount: root.roomy ? 2 : 1 }
                                Said { width: parent.width; text: [band.stands, (band.w?.lastIpcObject?.size ?? []).join(" × "), "let go of super to go there"].filter(part => part).join(" · ") }
                            }
                            Column {
                                visible: root.roomy
                                x: 28; y: 218
                                width: parent.width - x - 26
                                spacing: 11
                                Dashes { width: parent.width; height: 1; color: root.c.line }
                                Grid {
                                    topPadding: 6; bottomPadding: 6
                                    columns: 2
                                    columnSpacing: 20; rowSpacing: 11
                                    component Hint: Key { t: root.t; c: root.c; width: 340 }
                                    Hint { keys: ["tab"]; label: "next" }
                                    Hint { keys: ["J", "K", "L", "M", "U", "I", "O", "P"].slice(0, Math.max(1, Math.min(6, root.slots.length))); label: "that window" }
                                    Hint { keys: ["up", "down"]; label: "another workspace" }
                                    Hint { keys: ["1 … 9"]; label: "go to that workspace" }
                                    Hint { keys: ["esc"]; label: root.here ? "stay on " + Apps.of(root.here).name.toLowerCase() : "stay here" }
                                }
                                Dashes { width: parent.width; height: 1; color: root.c.line }
                                Said { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 1.3; text: "mouse: point to choose · click to go · wheel: workspaces · middle click closes · drag a window to another workspace or to a new one" }
                            }
                        }
                    }
                }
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
            readonly property int aim: dragged ? block(mouseX, mouseY) : -1             // the workspace under it, the last of blocks is a new one
            function drop() { carried = null; moved = false }
            // From the end: in a long list the new one lies over the last of the others.
            function block(x, y) {
                for (let i = root.blocks.length - 1; i >= 0 && x < 836; i--) { const one = root.blocks[i]; if (y >= one.y && y <= one.y + one.h) return i === root.team ? -1 : i }
                return -1;
            }
            function band(x, y) { return x >= 76 && x < 836 ? root.bands.find(band => y >= band.y && y < band.y + band.h + 4) ?? null : null }
            function koma(x, y) { return root.cells.findIndex(c => x >= c.x + root.pageX && x <= c.x + root.pageX + c.w && y >= c.y + 14 && y <= c.y + 54 + c.h) }
            function choose(x, y) {
                const band = mouse.band(x, y), koma = mouse.koma(x, y);
                if (koma >= 0) root.sel = koma;
                else if (band) {
                    if (band.team !== root.team) root.show(band.team);
                    if (band.w && root.slots.includes(band.w)) root.sel = root.slots.indexOf(band.w);
                }
                return koma >= 0 || !!band;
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
                carried = null;
                if (event.x >= 76 && choose(event.x, event.y)) carried = root.slots[root.sel] ?? null;
            }
            onReleased: event => {
                if (event.button === Qt.MiddleButton) { if (!moved) { Windows.close(carried); drop() } return }
                const w = carried, to = aim, was = moved;
                drop();
                if (was) { if (to >= 0) Windows.send(w, Windows.teams[to]?.to ?? Windows.fresh); return }
                const rail = event.x < 76 ? root.bands.find(band => event.y >= band.y && event.y <= band.y + band.h + 8) : null, team = Windows.teams[rail?.team];
                if (team) return root.show(rail.team);
                Hyprland.dispatch('hl.dsp.submap("reset")');
                root.go();
            }
            onCanceled: drop()
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }
        // The place for a new workspace, while a window is dragged.
        Rectangle {
            visible: mouse.dragged
            y: root.blocks[root.blocks.length - 1].y
            width: 824; height: 64
            color: root.c.bg
            border { width: 2; color: root.c.fg }
            Mono { t: root.t; width: 76; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: Windows.fresh; color: root.c.fg; font { pixelSize: 30; bold: true } }
            Mono { t: root.t; x: 170; anchors.verticalCenter: parent.verticalCenter; text: "new workspace " + Windows.called(Windows.fresh); color: root.c.fg; font { pixelSize: 20; bold: true } }
        }
        // What happens where it is let go.
        Rectangle {
            readonly property var at: root.blocks[mouse.aim] ?? ({ y: 0, h: 0 })
            visible: mouse.aim >= 0
            z: 2
            y: at.y
            width: 824; height: at.h
            color: "transparent"
            border { width: 6; color: root.c.acc }
            Rectangle {
                width: 76; height: parent.height
                color: root.c.acc
                Mono { t: root.t; anchors.centerIn: parent; text: Windows.teams[mouse.aim]?.mark ?? Windows.fresh; color: root.t.dark.onAcc; font { pixelSize: 30; bold: true } }
            }
            Rectangle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: tells.width + 36; height: 44
                color: root.c.acc
                Mono { id: tells; t: root.t; anchors.centerIn: parent; text: `let go: ${Apps.of(mouse.carried).name.toLowerCase()} moves to ${Windows.called(Windows.teams[mouse.aim] ?? Windows.fresh)}`; color: root.t.dark.onAcc; font { pixelSize: 18; bold: true } }
            }
        }

        Bar { t: root.t; y: root.foot; width: root.wide; shown: root.team; chosen: root.slots[root.sel] ?? null; search: true }
    }
}
