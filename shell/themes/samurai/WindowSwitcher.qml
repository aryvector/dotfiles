import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "hang.js" as Hang
import "kit.js" as Kit
import "skin.js" as Skin

// Super+Tab held. Above the chosen window, whole and as large as it fits, between the number of its workspace and her; below every window
// in its own shape on the cord of its workspace. Tab goes back through them in the order they were used, a letter goes to its app.
// hypr/init.lua and hypr.lua hold the keys and send them here as "aryshell <verb> <what>".
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)     // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real lift: ((screen?.height ?? 1440) - 1440 * unit) / 2      // in the middle of an upright screen

    property bool open: false               // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property var order: []                  // the windows, last used first and the one we came from at the end. Fixed while it is open
    property var from: null
    property var chosen: null               // a window, or null on an empty workspace
    property int space: 0                   // the id of its workspace
    property real openedAt

    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front

    readonly property var letters: { const all = Hang.letters(order.map(w => Apps.of(w).emblem)); return order.map((w, i) => ({ w, letter: all[i] })) }
    readonly property var groups: open ? Windows.teams.map(s => ({ id: s.id, mark: s.mark, windows: placed(s.windows.filter(w => order.includes(w))) })).filter(s => s.windows.length) : []
    // From left to right and down, then the floating ones in the order they came.
    function placed(windows) {
        const o = w => w.lastIpcObject, at = w => o(w).at ?? [0, 0];
        return windows.sort((a, b) => !!o(a).floating - !!o(b).floating
            || (o(a).floating ? String(o(a).stableId).localeCompare(String(o(b).stableId)) : at(a)[0] - at(b)[0] || at(a)[1] - at(b)[1]));
    }
    // As text, because Hyprland tells of every window one by one: they are only hung again when a size has changed.
    readonly property string sizes: {
        const size = w => { const [w1 = 0, h1 = 0] = w.lastIpcObject.size ?? []; return { w: (w1 > 0 ? w1 : 1600) / unit, h: (h1 > 0 ? h1 : 1000) / unit } };
        return JSON.stringify(groups.map(g => g.windows.map(size)));
    }
    readonly property var made: Hang.hang(JSON.parse(sizes), wide, 908, 1360)
    readonly property var places: { const all = {}; groups.forEach((g, i) => g.windows.forEach((w, n) => all[w.address] = made.cells[i]?.[n])); return all }
    // ---- dragged to another workspace: to its cord, or to a plate above when it has none there or is new
    property var dragged: null
    property var aim: null                  // where it would go: { id, to, mark }
    readonly property var spots: dragged ? [...Windows.teams.filter(s => !groups.some(g => g.id === s.id)), { id: 0, to: String(Windows.fresh), mark: String(Windows.fresh) }] : []
    function under(x, y) {
        const part = made.cords.find(m => x >= m.x - 30 && x < m.to + 30 && y >= m.y && y <= m.y + made.head + 278), id = groups[part?.group]?.id;
        if (part) return id === Windows.idOf(dragged.workspace) ? null : Windows.teams.find(s => s.id === id) ?? null;
        const i = Math.floor((x - 480) / 230);
        return y > 380 && y < 640 && x > 480 && x - 480 - i * 230 < 206 ? spots[i] ?? null : null;
    }
    function drop() {
        if (aim) { Windows.send(dragged, aim.to); settle.restart() }
        dragged = null;
        aim = null;
    }
    // Hyprland needs a moment until it says how large everything is now.
    Timer { id: settle; property int looks: 0; interval: 80; repeat: true; onRunningChanged: looks = 0; onTriggered: { Hyprland.refreshToplevels(); if (++looks > 2) stop() } }
    readonly property var none: ({ x: 0, y: 0, w: 1, h: 1, room: 1 })

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    // The bar stays in view: this fills what the bar leaves, and everything counts from the top of the screen all the same.
    readonly property real above: visible ? (screen?.height ?? 1440) - height : 0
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
            state: JSON.stringify(root.order.map(w => [w, root.places[w.address]]).filter(p => p[1]).map(([w, p]) => [w.address, ...[p.x, p.y + root.lift / root.unit, p.w, p.h, p.w, p.h].map(v => Math.round(v * root.unit))]))
        }
    }

    Draw { anchors.fill: parent; on: [root.s, root.visible, root.above]; draw: (c, w, h) => { if (!root.visible) return; c.translate(0, -root.above); c.scale(root.unit, root.unit); Kit.ground(c, w / root.unit, (h + root.above) / root.unit, root.s) } }
    Item {
        id: sheet
        y: root.lift - root.above
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real far: width - 2560

        component Art: Image { property string name; source: root.open || root.visible ? Themes.pictures + "samurai/pieces/" + name + ".png" : ""; asynchronous: true; mipmap: true }
        Art { name: "claw-tr"; x: 2130 + sheet.far; y: 40; width: 430; height: 490 }

        // ---- the number of the workspace, in slabs
        Draw {
            id: number
            readonly property var team: Windows.teams.find(s => s.id === root.space) ?? null
            readonly property string mark: /^\d+$/.test(team?.mark ?? "") ? team.mark : ""
            x: 52; y: 92; width: 420; height: 720; pad: 120
            on: [root.s, mark, root.visible]
            draw: (c, w, h) => {
                if (!root.visible) return;
                Kit.claw(c, -112, 548, 418, 468, 80, -30);
                Kit.start(13);
                if (mark) Kit.time(c, mark, { x: 0, y: 0, h, gap: 0, sx: 1.08 / mark.length, cut: [178, 378, 22.5], shift: 22, heat: .2, cols: root.s.light ? Kit.DAY : Kit.TIME, bg: root.s.bg, cracks: [[8, 608, 150, .1, 18]], over: c => Kit.faint(c, .6, () => Kit.blade(c, -92, 808, 368, 368, 110, 40, "#dd3c22")) });
            }
        }
        Image { id: figure; readonly property string file: Look.picture("samurai"); x: 940 + sheet.far; y: 58; scale: 0.971; transformOrigin: Item.TopLeft; source: (root.open || root.visible) && file.endsWith("/" + root.t.picture) ? file : ""; asynchronous: true }
        Loader { active: root.visible && figure.status === Image.Error; x: 1000 + sheet.far; y: 58; scale: 0.971; transformOrigin: Item.TopLeft; sourceComponent: Moon { s: root.s } }

        // ---- the chosen window: whole, never larger than life
        Item {
            id: stage
            readonly property var w: root.chosen
            readonly property Item member: { members.count; for (let i = 0; i < root.order.length; i++) if (members.itemAt(i)?.w === w && w) return members.itemAt(i); return null }
            readonly property bool pictured: member?.view.hasContent ?? false
            readonly property var size: { const [a = 0, b = 0] = w?.lastIpcObject.size ?? []; return a > 0 && b > 0 ? [a / root.unit, b / root.unit] : [1600, 1000] }
            readonly property real space: Math.max(760, 1262 + sheet.far)
            readonly property real k: Math.min(1, space / size[0], 672 / size[1])
            readonly property string app: w ? Apps.of(w).name.toLowerCase() : ""
            readonly property string title: w ? Kit.title(Apps.of(w), Apps.title(w)) || app : "empty"
            visible: !root.dragged
            width: w ? size[0] * k : 700; height: w ? size[1] * k : 300
            x: 471 + (space - width) / 2; y: 176 + (672 - height) / 2
            Draw {
                anchors.fill: parent
                pad: 190
                on: [root.s, stage.width, stage.height, root.visible]
                draw: (c, w, h) => {
                    if (!root.visible) return;
                    Kit.slash(c, -170, h + 46, w * .8, h - 6, 58); Kit.slash(c, w * .3, 6, w + 170, -56, 58); Kit.claw(c, w + 2, h * .3, w + 58, h + 84, 54, -16, Kit.SEAS);
                    c.fillStyle = Kit.C.black; c.fillRect(-14, -14, w + 28, h + 28); c.fillStyle = Kit.C.red; c.fillRect(-9, -9, w + 18, h + 18); c.fillStyle = String(root.s.sheet); c.fillRect(0, 0, w, h);
                }
            }
            Emblem { visible: !!stage.w && !stage.pictured; anchors.centerIn: parent; width: 200; height: 200; s: root.s; w: stage.w }
            Big { visible: !stage.w; anchors.centerIn: parent; s: root.s; color: root.s.muted; font.pixelSize: 44; text: "nothing is open here" }
            // The picture of the small one again: it costs no second one and is never behind it.
            ShaderEffectSource {
                visible: stage.pictured
                anchors.fill: parent
                sourceItem: stage.pictured ? stage.member.view : null
                textureSize: Qt.size(Math.round(width * root.unit), Math.round(height * root.unit))
            }
        }
        Lean {
            id: tag
            visible: !root.dragged
            x: Math.max(471, stage.x) - 10; y: 82; width: name.width + 72; height: 70; by: 20
            ink: "#080607"; fill: root.s.acc
            // What stands beside it ends before her ears.
            Big { id: name; x: 34; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, Math.max(480, 1310 - tag.x)); s: root.s; color: root.s.onRed; font { pixelSize: 58; letterSpacing: 0 } text: stage.title }
        }
        Mono { visible: tag.visible; x: tag.x + tag.width + 20; base: 112; width: Math.min(implicitWidth, Math.max(300, 1830 + sheet.far - x)); s: root.s; font { pixelSize: 20; bold: true } text: [stage.app, "workspace " + Windows.called(root.space)].filter(part => part).join(", ") }
        Mono { visible: tag.visible; x: tag.x + tag.width + 14; base: 140; s: root.s; color: root.s.sub; text: stage.w === root.from ? "you are here" : "let go of super to go there" }

        // ---- all of them, hung on the cord of their workspace
        Draw {
            x: -20; y: 894; width: parent.width + 40; height: 600 + root.lift / root.unit; pad: 10
            on: [root.s, root.visible]
            draw: (c, w, h) => { if (!root.visible) return; Kit.start(5); Kit.faint(c, .93, () => { c.fillStyle = String(root.s.bar); c.fillRect(0, 14, w, h); Kit.dry(c, 0, 8, w, 14, String(root.s.bar), 70) }) }
        }
        Repeater {
            model: root.made.cords
            Item {
                id: cord
                required property var modelData
                readonly property var team: root.groups[modelData.group] ?? { id: 0, mark: "" }
                readonly property bool on: team.id === root.space
                readonly property bool aimed: !!root.aim && root.aim.id === team.id
                x: modelData.x; y: modelData.y + (root.made.head > 120 ? 4 : -4)
                Draw { width: cord.modelData.to - cord.modelData.x; height: 70; pad: 24; draw: (c, w) => Kit.cord(c, [-14, 28], [w / 2, 44], [w + 14, 28], 15) }
                Lean { x: -18; width: Math.max(66, mark.implicitWidth + 40); height: root.made.head > 120 ? 58 : 44; by: 12; ink: "#080607"; fill: cord.on || cord.aimed ? root.s.acc : root.s.light ? "#171415" : "#f3f1ee"
                    Big { id: mark; anchors.centerIn: parent; s: root.s; color: cord.on || cord.aimed || !root.s.light ? "#171415" : "#fdfcf8"; font { family: root.s.number; pixelSize: root.made.head > 120 ? 46 : 32 } text: cord.team.mark.toLowerCase() } }
                Lean { visible: cord.aimed; x: 60; width: 200; height: 34; fill: root.s.acc; ink: "#080607"; Mono { anchors.centerIn: parent; s: root.s; color: root.s.onRed; font.bold: true; text: "let go: here" } }
            }
        }
        Repeater {
            id: members
            model: ScriptModel { values: root.order }
            Item {
                id: member
                required property var modelData
                readonly property var w: modelData
                readonly property alias view: view
                readonly property var cell: root.places[modelData?.address] ?? root.none
                readonly property bool on: modelData === root.chosen
                readonly property bool from: modelData === root.from
                readonly property bool carried: root.dragged === modelData
                readonly property bool tight: root.made.head < 120
                readonly property string app: Apps.of(modelData).name.toLowerCase()
                // It hangs small over the pointer: what is under that stays in view.
                scale: carried ? Math.min(1, 260 / width, 150 / height) : 1
                transformOrigin: Item.TopLeft
                x: carried ? mouse.now.x - mouse.grip * width * scale : cell.x
                y: carried ? mouse.now.y - height * scale - 16 : cell.y
                z: carried ? 9 : on ? 1 : 0
                visible: cell !== root.none
                width: cell.w; height: cell.h
                Draw { visible: member.on; anchors.fill: parent; pad: 40; on: [width, height, visible]; draw: (c, w, h) => { if (!visible) return; Kit.brush(c, -22, -12, w + 22, -12, 15); Kit.brush(c, w + 11, -22, w + 11, h + 22, 15); Kit.brush(c, w + 22, h + 12, -22, h + 12, 15); Kit.brush(c, -11, h + 22, -11, -22, 15) } }
                Rectangle { anchors { fill: parent; margins: -5 } color: member.on ? root.s.acc : member.from ? root.s.sea : root.s.rim }
                Rectangle { anchors.fill: parent; color: root.s.sheet }
                Emblem { visible: !view.hasContent; anchors.centerIn: parent; width: Math.min(90, parent.width * 0.6, parent.height * 0.6); height: width; s: root.s; w: member.w }
                Item {
                    anchors.fill: parent
                    // Text shrunk by more than half loses strokes otherwise.
                    layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
                    WindowView {
                        id: view
                        anchors.fill: parent
                        w: member.w
                        capture: root.visible
                        every: root.dragged ? 0 : member.on ? 33 : 400
                        // The window got another size since Hyprland was asked, and the places come only from there: ask again.
                        onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.02) Hyprland.refreshToplevels()
                    }
                }
                Key { id: cap; readonly property string letter: root.letters.find(l => l.w === member.w)?.letter.toLowerCase() ?? ""; visible: !!letter && !member.carried; y: member.tight ? -40 : -62; s: root.s; text: letter; fill: member.on ? root.s.acc : root.s.light ? "#171415" : "#f3f1ee"; ink: member.on ? "#190402" : root.s.light ? "#fdfcf8" : "#171415" }
                Mono { visible: !member.carried; x: cap.visible ? cap.width + 10 : 0; y: member.tight ? -44 : -66; width: member.cell.room - x; s: root.s; color: member.tight && member.from ? root.s.sea : root.s.fg; font { pixelSize: member.tight ? 15 : 17; bold: true } text: Kit.title(Apps.of(member.w), Apps.title(member.w)) || member.app }
                Mono { visible: !member.carried; x: cap.visible ? cap.width + 10 : 0; y: member.tight ? -25 : -43; width: member.cell.room - x; s: root.s; color: member.from ? root.s.sea : root.s.muted; font.pixelSize: member.tight ? 13 : 15; text: member.app + (member.from ? ", you are here" : member.w?.lastIpcObject.floating ? ", floating" : "") }
            }
        }
        // ---- while one is dragged: the workspaces that have no cord
        Repeater {
            model: root.spots
            Lean {
                id: spot
                required property var modelData
                required property int index
                readonly property bool on: root.aim?.to === modelData.to
                x: 480 + index * 230; y: 380; width: 206; height: 260; by: 36
                ink: "#080607"; fill: on ? root.s.acc : root.s.row; edge: root.s.rim
                Big { anchors.horizontalCenter: parent.horizontalCenter; y: 20; s: root.s; color: spot.on ? root.s.onRed : root.s.fg; font { family: root.s.number; pixelSize: 110 } text: spot.modelData.mark }
                Mono { anchors.horizontalCenter: parent.horizontalCenter; y: 200; s: root.s; color: spot.on ? root.s.onRed : root.s.muted; font.bold: true; text: spot.on ? "let go" : spot.modelData.id ? "empty" : "new" }
            }
        }

        Row {
            x: 78; y: 1386
            spacing: 24
            Repeater {
                model: [["tab", "next"], ["shift+tab", "back"], ["a letter", "that program"], ["1-9", "workspace"], ["esc", "stay"], ["click", "go"], ["drag", "move it"], ["middle click", "close the window"]]
                Row { id: foot; required property var modelData; spacing: 9; Key { s: root.s; text: foot.modelData[0] } Mono { height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.sub; text: foot.modelData[1] } }
            }
        }
        Mono {
            readonly property int all: Windows.teams.reduce((n, s) => n + s.windows.length, 0)
            readonly property int spaces: Windows.teams.filter(s => s.windows.length).length
            end: root.wide - 78; base: 1406; s: root.s; color: root.s.sub
            text: !all ? "nothing is open" : `${all} window${all === 1 ? "" : "s"}, ${spaces} workspace${spaces === 1 ? "" : "s"}` + (all > root.order.length ? `, the last ${root.order.length} shown` : "")
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
            function at(event) { return root.order.find(w => { const p = root.places[w.address]; return p && event.x >= p.x - 5 && event.x <= p.x + p.room + 5 && event.y >= p.y - 66 && event.y <= p.y + p.h + 5 }) ?? null }
            property var held: null         // the window under the left button
            property point began
            property point now
            property real grip              // where in its width it is held, 0 to 1
            property bool moved: false
            onPressed: event => {
                held = event.button === Qt.LeftButton ? at(event) : null;
                began = now = Qt.point(event.x, event.y);
                moved = false;
                const p = root.places[held?.address];
                grip = p ? Math.max(0, Math.min(1, (event.x - p.x) / p.w)) : 0;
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
                const w = event.x !== still.x || event.y !== still.y ? at(event) : null;
                if (w && w !== root.chosen) root.choose(w);
            }
            onClicked: event => {
                if (moved) return;
                const w = at(event);
                if (event.button === Qt.MiddleButton) { Windows.close(w ?? (stage.contains(mapToItem(stage, event.x, event.y)) ? root.chosen : null)); return }
                if (w) root.choose(w);
                Hyprland.dispatch('hl.dsp.submap("reset")');
                root.go();
            }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }
    }
}
