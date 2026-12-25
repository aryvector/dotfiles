import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "map.js" as Map

// The tactical map: every workspace is a sector, every window stands in it where it stands on the screen, whole and
// upright. The bracket is the lock; only what it holds is in colour. hypr/init.lua holds the keys and sends them here
// as "aryshell <verb> <number>". Drawn on a sheet 1440 units high and scaled to the screen.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real tall: (screen?.height ?? 1440) / unit
    readonly property bool home: Themes.now.theme === t.id         // the bars and the keys of this theme are there too

    property int team: 0            // index in Windows.teams: the sector with the keys
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property var lock: null         // the window in the bracket, null in an empty sector
    property var from: null         // the window the owner comes from
    property var trail: []          // where the lock has been since
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    property real entry: 1

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front

    // The focused window comes last: J is always somewhere else to go.
    function membersOf(team) {
        const all = Windows.teams[team]?.windows ?? [];
        return [...all.filter(w => w !== here), ...all.filter(w => w === here)];
    }
    function enter(index, w) {
        team = index;
        space = Windows.teams[index]?.id ?? 0;
        slots = membersOf(index);
        aim(w ?? slots[0] ?? null);
    }
    function aim(w) {
        if (w === lock) return;
        if (lock) trail = [...trail.filter(old => old !== lock && old !== w), lock].slice(-3);
        lock = w;
    }

    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        const now = Math.max(0, Windows.current);
        const others = [].concat(...Windows.teams.map(t => t.windows)).filter(w => w !== here).sort((a, b) => Windows.age(a) - Windows.age(b));
        from = here;
        lock = null;
        // Nobody else in this sector: start with the window used last, so a tap always goes back.
        enter(!others.length || others.some(w => Windows.teams[now]?.windows.includes(w))
            ? now : Windows.teams.findIndex(t => t.windows.includes(others[0])));
        trail = [];
        open = true;
        if (quiet) return;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        hold.restart();
    }
    function step(by) {
        const next = Math.max(0, Math.min(Windows.teams.length - 1, team + by));
        if (next !== team) enter(next);
    }
    // Left and right go through all windows the way one reads the map. An empty sector is passed.
    function move(by) {
        const all = [].concat(...Windows.teams.map((team, index) => [...team.windows].sort(Map.reading).map(w => ({ w, index }))));
        if (!all.length) return;
        const at = all.findIndex(one => one.w === lock);
        const next = all[at < 0 ? all.findIndex(one => one.index > team) : Math.max(0, Math.min(all.length - 1, at + by))] ?? all[0];
        if (next.index === team) aim(next.w); else enter(next.index, next.w);
    }
    function go() {
        const space = Windows.teams[team];
        if (lock) {
            Windows.go(lock);
        } else if (space && team !== Windows.current) {
            Windows.enter(space);
        }
        leave();
    }
    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = false;
        hold.stop();
        visible = false;
        dragged = null;
        over = -1;
    }

    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer {
        id: hold
        interval: 100
        onTriggered: {
            root.openedAt = Date.now();
            root.visible = true;
            if (Look.motion === "full") close.restart();
        }
    }
    NumberAnimation { id: close; target: root; property: "entry"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (!root.open) return;
            if (verb === "slot") { if (root.slots[n]) root.aim(root.slots[n]) }
            else if (verb === "next") root.aim(root.slots[(root.slots.indexOf(root.lock) + 1) % Math.max(1, root.slots.length)] ?? null);
            else if (verb === "team") root.step(+n);
            else if (verb === "move") root.move(+n);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
        }
    }
    // A window opens, closes or moves while the keys are held: the letters stay where they are and so does the lock.
    Connections {
        target: Windows
        function onTeamsChanged() {
            if (!root.open) return;
            const all = [].concat(...Windows.teams.map(t => t.windows));
            root.trail = root.trail.filter(w => all.includes(w));
            if (root.from && !all.includes(root.from)) root.from = null;
            if (!all.includes(root.dragged)) root.dragged = null;       // closed under the mouse button
            const home = root.lock ? Windows.teams.findIndex(t => t.windows.includes(root.lock)) : -1;
            const at = home >= 0 ? home : Windows.teams.findIndex(t => t.id === root.space);
            if (at < 0) return root.enter(Math.max(0, Windows.current));
            const now = Windows.teams[at].windows, stay = root.slots.filter(w => now.includes(w));
            root.team = at;
            root.space = Windows.teams[at].id;
            root.slots = [...stay, ...now.filter(w => !stay.includes(w))];
            if (!root.lock || home < 0) { root.lock = null; root.aim(root.slots[0] ?? null) }
            again.restart();
        }
    }
    Timer { id: again; interval: 60; onTriggered: Hyprland.refreshToplevels() }

    // ---------- where everything stands
    readonly property var plan: {
        const n = Math.max(1, Windows.teams.length), room = Map.room(Hyprland.focusedMonitor ?? { width: 2560, height: 1440, scale: 1, lastIpcObject: {} });
        const shape = room.w / room.h, cols = n < 7 ? 3 : n < 13 ? 4 : 5, rows = Math.ceil(n / cols);
        const most = Qt.size(wide - 432, tall - 352), other = 82 + (rows > 1 ? 142 : 88), gap = rows === 2 ? 78 : 36;
        const w = Math.min(800, (most.width - 64 - 48 * (cols - 1)) / cols, ((most.height - other - gap * (rows - 1)) / rows - 32) * shape), h = w / shape;
        // Up to three sectors leave the second row to what the lock holds, large.
        const stage = rows > 1 ? 0 : most.height - other - h - 32;
        const width = Math.max(1700, cols * w + 48 * (cols - 1) + 64), height = other + stage + rows * (h + 32) + gap * (rows - 1);
        const inset = (width - cols * w - 48 * (cols - 1)) / 2;
        return { w, h, stage, x: (wide - width) / 2, y: 54 + (tall - 108 - height) / 2, width, height,
            at: i => Qt.point(inset + (i % cols) * (w + 48), 82 + Math.floor(i / cols) * (h + 32 + gap) + 32) };
    }
    readonly property var places: Windows.teams.map(team => Map.arrange(team.windows, [126 / plan.w, 62 / plan.h]))      // room for the drawing, a name and the key
    // The place of a window on the sheet of the map, null when it is not known.
    function spot(w) {
        const i = Windows.teams.findIndex(team => team.windows.includes(w)), at = places[i]?.find(one => one[0] === w)?.[1];
        if (!at) return null;
        const o = plan.at(i), g = 4;
        return Qt.rect(o.x + g + at[0] * (plan.w - 2 * g), o.y + g + at[1] * (plan.h - 2 * g), Math.max(44, at[2] * (plan.w - 2 * g) - g), Math.max(34, at[3] * (plan.h - 2 * g) - g));
    }
    readonly property var held: { const o = plan.at(team); return (lock && spot(lock)) ?? Qt.rect(o.x, o.y, plan.w, plan.h) }
    // While a window is dragged the place under it has the lock: a sector, or the plate at the bottom that makes a new one.
    readonly property bool lands: !!dragged && over >= 0 && !Windows.teams[over]?.windows.includes(dragged)
    readonly property rect fresh: Qt.rect(32, plan.height - (plan.stage ? 74 : 128), plan.width - 64, plan.stage ? 60 : 110)
    readonly property rect goal: { if (!lands) return held; if (over >= Windows.teams.length) return fresh; const o = plan.at(over); return Qt.rect(o.x, o.y, plan.w, plan.h) }

    property var dragged: null
    property int over: -1           // the sector under a dragged window; as many as there are sectors: the new one

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog {
            // What check-party.py asks for: address, the room for the picture on the screen and the size of the picture, for all with a letter.
            state: JSON.stringify(root.slots.slice(0, 8).map(w => {
                const p = root.spot(w), size = w.lastIpcObject?.size;
                if (!p || !size) return [w.address];
                const strip = p.height > 120 ? 36 : 26, wide = p.width - 10, high = p.height - strip - 5, fit = Math.min(wide / size[0], high / size[1], 1 / root.unit);
                return [w.address, ...[root.plan.x + p.x + 5, root.plan.y + p.y + strip, wide, high, size[0] * fit, size[1] * fit].map(v => Math.round(v * root.unit))];
            }))
            openedAt: root.openedAt
            running: root.visible
        }
    }

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }

    Item {
        width: root.wide
        height: root.tall
        scale: root.unit
        transformOrigin: Item.TopLeft

        // The bars stay in view: the small map and the status line belong to this one.
        Rectangle { y: root.home ? 64 : 0; width: parent.width; height: root.home ? parent.height - 108 : parent.height; color: Qt.alpha(root.c.bg, 0.86) }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: { Hyprland.dispatch('hl.dsp.submap("reset")'); root.leave() }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }

        Rectangle {
            id: map
            x: root.plan.x; y: root.plan.y
            width: root.plan.width; height: root.plan.height
            color: root.c.bg
            border { width: 1; color: root.c.edge }
            Bracket {
                anchors { fill: parent; margins: -14 - 26 * (1 - root.entry) }
                ink: root.c.acc; arm: 44; thick: 4
            }

            Row {
                x: 32; y: 24; spacing: 24
                M { id: name; text: "// tactical map"; font { pixelSize: 20; bold: true } }
                Dim {
                    readonly property var all: Hyprland.toplevels.values
                    readonly property int loose: all.filter(w => w.lastIpcObject.floating).length
                    anchors.baseline: name.baseline
                    text: `${Windows.teams.length} sectors · ${all.length} ${all.length === 1 ? "window" : "windows"}` + (loose ? ` · ${loose} floating` : "")
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: 32 }
                y: 24; spacing: 10
                Key { k: root.k; text: "super"; on: true }
                Dim { anchors.verticalCenter: parent.verticalCenter; text: "held: the map stays open. release to go to the lock." }
            }

            // ---------- sectors
            Repeater {
                model: Windows.teams
                Item {
                    id: sector
                    required property var modelData
                    required property int index
                    readonly property point at: root.plan.at(index)
                    readonly property bool here: index === Windows.current
                    readonly property bool on: index === root.team
                    x: at.x; y: at.y
                    width: root.plan.w; height: root.plan.h
                    M { id: mark; y: -32; text: sector.modelData.mark; font { pixelSize: 18; bold: true } color: sector.on ? root.c.accText : root.c.fg }
                    Dim { anchors { left: mark.right; leftMargin: 12; baseline: mark.baseline } text: sector.modelData.name; font.pixelSize: 16; width: sector.width * 0.45 }
                    Dim {
                        readonly property int n: sector.modelData.windows.length
                        anchors { right: parent.right; baseline: mark.baseline }
                        readonly property bool aim: root.lands && root.over === sector.index
                        color: aim ? root.c.accText : root.c.muted
                        font.bold: aim
                        text: aim ? "let go: " + Apps.of(root.dragged).name.toLowerCase() + " moves here" : (sector.here ? "on screen · " : "") + (n ? n + (n === 1 ? " window" : " windows") : "empty")
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: root.lands && root.over === sector.index ? root.c.lit : Look.light ? root.c.track : "#0a0a0a"
                        border { width: 1; color: root.lands && root.over === sector.index ? root.c.acc : sector.here ? root.c.muted : root.c.line }
                        M {
                            visible: !sector.modelData.windows.length
                            anchors { right: parent.right; rightMargin: 18; bottom: parent.bottom; bottomMargin: -6 }
                            text: sector.modelData.mark
                            color: root.c.line
                            font { pixelSize: Math.min(120, sector.height * 0.45); bold: true }
                        }
                        Dim { visible: !sector.modelData.windows.length; x: 18; y: 14; text: "no window here" }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { root.enter(sector.index); root.pick() } }
                }
            }

            Rectangle {
                readonly property bool aim: root.lands && root.over === Windows.teams.length
                visible: !!root.dragged
                x: root.fresh.x; y: root.fresh.y
                width: root.fresh.width; height: root.fresh.height
                color: aim ? root.c.lit : root.c.card
                border { width: 1; color: aim ? root.c.acc : root.c.edge }
                // Words at both ends: the window in hand hides the middle.
                M { x: 24; anchors.verticalCenter: parent.verticalCenter; text: Windows.fresh; color: parent.aim ? root.c.accText : root.c.muted; font { pixelSize: 36; bold: true } }
                M { x: 72; anchors.verticalCenter: parent.verticalCenter; text: "new sector"; font { pixelSize: 18; bold: true } }
                M { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } text: parent.aim ? "let go: " + Apps.of(root.dragged).name.toLowerCase() + " moves here" : "drop it here"; color: parent.aim ? root.c.accText : root.c.muted; font { pixelSize: 18; bold: parent.aim } }
            }

            // ---------- windows
            Repeater {
                id: windows
                model: ScriptModel { values: root.open ? Hyprland.toplevels.values.filter(w => w.workspace) : [] }
                Rectangle {
                    id: win
                    required property var modelData
                    readonly property var w: modelData
                    readonly property alias view: view
                    readonly property var at: root.spot(w)
                    readonly property var app: Apps.of(w)
                    readonly property bool on: w === root.lock
                    readonly property bool floats: w.lastIpcObject.floating ?? false
                    readonly property int slot: root.slots.indexOf(w)
                    readonly property bool grabbed: root.dragged === w
                    readonly property int strip: height > 120 ? 36 : 26
                    visible: at
                    x: (at?.x ?? 0) + (grabbed ? press.moved.x : 0); y: (at?.y ?? 0) + (grabbed ? press.moved.y : 0)
                    z: grabbed ? 4 : on ? 3 : floats ? 2 : 1
                    width: at?.width ?? 0; height: at?.height ?? 0
                    color: on ? root.c.lit : root.c.card
                    border { width: on ? 2 : 1; color: on || w === root.from ? root.c.acc : floats ? root.c.fg : root.c.edge }
                    clip: true

                    // Under its strip the window is drawn whole, as large as fits.
                    Item {
                        id: stage
                        anchors { fill: parent; topMargin: win.strip; leftMargin: 5; rightMargin: 5; bottomMargin: 5 }
                        readonly property var size: view.hasContent ? view.sourceSize : null
                        WindowView {
                            id: view
                            w: win.w
                            capture: root.visible
                            every: win.on && !root.dragged ? 33 : 0
                            readonly property size shape: hasContent ? sourceSize : Qt.size(16, 9)
                            readonly property real fit: Math.min(stage.width / shape.width, stage.height / shape.height, root.unit > 0 ? 1 / root.unit : 1)
                            anchors.centerIn: parent
                            width: shape.width * fit; height: shape.height * fit
                            layer { enabled: !win.on && hasContent; effect: MultiEffect { saturation: -1; brightness: Look.light ? 0.05 : -0.08 } }
                        }
                        Emblem { visible: !view.hasContent; k: root.k; w: win.w; on: win.on; anchors.centerIn: parent; width: Math.min(96, stage.height * 0.7, stage.width * 0.7); height: width }
                    }

                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: win.border.width }
                        height: win.strip - 2
                        color: win.on ? root.c.acc : root.c.card
                        Emblem { id: icon; k: root.k; w: win.w; x: 4; anchors.verticalCenter: parent.verticalCenter; width: win.strip - 8; height: width }
                        M {
                            id: called
                            anchors { left: icon.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
                            width: Math.min(implicitWidth, marks.x - x - 6)
                            text: win.app.name.toLowerCase()
                            color: win.on ? root.c.onAcc : root.c.fg
                            font { bold: true; pixelSize: win.strip > 30 ? 16 : 14 }
                        }
                        M {
                            id: said
                            anchors { left: called.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                            width: marks.x - x - 6
                            visible: width > 50
                            text: Apps.title(win.w)
                            color: win.on ? root.c.onAcc : root.c.muted
                            font.pixelSize: 14
                        }
                        Row {
                            id: marks
                            anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            Tag { k: root.k; visible: win.w === root.from && win.width > 230; hollow: true; text: "from" }
                            Key { k: root.k; visible: win.slot >= 0 && win.slot < 8 && win.width > 90; text: "JKLMUIOP"[win.slot] ?? ""; implicitHeight: win.strip - 10; implicitWidth: 24 }
                        }
                    }

                    // A narrow one has its title at the foot.
                    Rectangle {
                        visible: !said.visible && foot.text && win.height > 74
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: win.border.width }
                        height: 21
                        color: win.on ? root.c.lit : root.c.card
                        M { id: foot; x: 6; width: parent.width - 10; anchors.verticalCenter: parent.verticalCenter; text: Apps.title(win.w); color: win.on ? root.c.fg : root.c.muted; font.pixelSize: 13 }
                    }

                    MouseArea {
                        id: press
                        property point began
                        property point moved
                        property point entered
                        anchors.fill: parent
                        hoverEnabled: true
                        // The map opens under a pointer that rests: only one that moves takes the lock.
                        onEntered: entered = mapToItem(map, mouseX, mouseY)
                        onPressed: event => { began = mapToItem(map, event.x, event.y); moved = Qt.point(0, 0) }
                        onPositionChanged: event => {
                            const p = mapToItem(map, event.x, event.y);
                            if (pressed) {
                                moved = Qt.point(p.x - began.x, p.y - began.y);
                                if (!root.dragged && Math.hypot(moved.x, moved.y) > 14) root.dragged = win.w;
                                if (root.dragged) root.over = root.sectorAt(p.x, p.y);
                            } else if (Math.hypot(p.x - entered.x, p.y - entered.y) > 6 && win.w !== root.lock) root.point(win.w);
                        }
                        onReleased: {
                            const to = Windows.teams[root.over]?.to ?? Windows.fresh, mine = win.w;
                            const drag = root.dragged, lands = root.lands;
                            root.dragged = null; root.over = -1;
                            if (!drag) { root.point(mine); return root.pick() }
                            if (lands) Windows.send(mine, to);
                        }
                        onCanceled: { root.dragged = null; root.over = -1 }
                        onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
                    }
                }
            }

            // ---------- the way of the lock, from where the owner comes
            Shape {
                id: way
                readonly property var stops: root.dragged ? [] : [root.from, ...root.trail.filter(w => w !== root.from && w !== root.lock), root.lock].filter(w => w).map(w => root.spot(w)).filter(p => p).map(p => Qt.point(p.x + p.width / 2, p.y + p.height / 2))
                visible: stops.length > 1
                z: 5
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: root.c.acc
                    strokeWidth: 2
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [5, 4]
                    fillColor: "transparent"
                    PathPolyline { path: way.stops }
                }
                Repeater {
                    model: way.stops
                    Rectangle {
                        required property point modelData
                        required property int index
                        x: modelData.x - 6; y: modelData.y - 6
                        width: 12; height: 12
                        color: index === way.stops.length - 1 ? root.c.acc : root.c.bg
                        border { width: 2; color: root.c.acc }
                    }
                }
            }
            Bracket {
                z: 6
                visible: !root.dragged || root.lands
                x: root.goal.x - 9; y: root.goal.y - 9
                width: root.goal.width + 18; height: root.goal.height + 18
                ink: root.c.acc; arm: 26; thick: 4
                Behavior on x { enabled: root.entry === 1 && Look.motion !== "none"; NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
                Behavior on y { enabled: root.entry === 1 && Look.motion !== "none"; NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
                Behavior on width { enabled: root.entry === 1 && Look.motion !== "none"; NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
                Behavior on height { enabled: root.entry === 1 && Look.motion !== "none"; NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
            }

            // ---------- what the lock holds
            Stage {
                visible: root.plan.stage > 0
                x: 32; y: 82 + 32 + root.plan.h + 26
                width: parent.width - 64; height: root.plan.stage - 26
                k: root.k
                unit: root.unit
                w: root.lock
                team: Windows.teams[root.team] ?? null
                view: { for (let i = 0; i < windows.count; i++) if (windows.itemAt(i)?.on) return windows.itemAt(i).view; return null }
                entry: root.entry
            }
            Row {
                id: info
                visible: !root.plan.stage && !root.dragged
                readonly property var o: root.lock?.lastIpcObject
                readonly property var sector: Windows.teams[root.team]
                x: 32; y: parent.height - 122
                height: 44
                spacing: 20
                Tag { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "lock" }
                Emblem { visible: root.lock; k: root.k; w: root.lock; width: 40; height: 40; anchors.verticalCenter: parent.verticalCenter }
                M {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, map.width * 0.42)
                    text: root.lock ? Apps.of(root.lock).name.toLowerCase() + (Apps.title(root.lock) ? " · " + Apps.title(root.lock) : "") : "an empty sector"
                    font { pixelSize: 20; bold: true }
                }
                Dim {
                    anchors.verticalCenter: parent.verticalCenter
                    text: `sector ${info.sector?.mark ?? ""} ${info.sector?.name ?? ""}` + (info.o?.size ? ` · ${info.o.fullscreen ? "fullscreen" : info.o.floating ? "floating" : "tiled"} ${info.o.size[0]} × ${info.o.size[1]}` : "")
                    font.pixelSize: 16
                }
            }
            Dim {
                anchors { right: parent.right; rightMargin: 32; verticalCenter: info.verticalCenter }
                visible: info.visible && root.from && root.from !== root.lock && x > info.x + info.width + 30
                text: root.from ? "from " + Apps.of(root.from).name.toLowerCase() + ", sector " + (Windows.teams.find(team => team.windows.includes(root.from))?.mark ?? "") : ""
                font.pixelSize: 16
            }
            Dash { visible: !root.dragged; k: root.k; x: 32; y: parent.height - 68; width: parent.width - 64 }
            Row {
                visible: !root.dragged
                id: hints
                x: 32; y: parent.height - 48
                spacing: 26
                Repeater {
                    // The binds for left and right come with this theme's hypr.lua.
                    model: [["J", "…", "P", "a window of this sector"], ...root.home ? [["←", "→", "the next window"]] : [], ["↑", "↓", "another sector"], ["tab", "the one before"], ["1", "…", "9", "go to a sector"], ["drag", "move a window"], ["esc", "stay here"]]
                    Row {
                        id: hint
                        required property var modelData
                        spacing: 8
                        Repeater {
                            model: hint.modelData.slice(0, -1)
                            Item {
                                id: cap
                                required property string modelData
                                readonly property bool gap: modelData === "…"
                                width: gap ? 14 : key.implicitWidth; height: 28
                                Key { id: key; visible: !cap.gap; k: root.k; text: cap.modelData }
                                Dim { visible: cap.gap; anchors.centerIn: parent; text: "to" ; font.pixelSize: 14 }
                            }
                        }
                        M { anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[hint.modelData.length - 1] }
                    }
                }
            }
            Dim {
                anchors { right: parent.right; rightMargin: 32 }
                y: parent.height - 44
                visible: !root.dragged && x > hints.x + hints.width + 24
                text: "a click goes there"
            }
        }
    }

    function sectorAt(x, y) {
        if (y >= fresh.y && x >= fresh.x && x <= fresh.x + fresh.width && y <= fresh.y + fresh.height) return Windows.teams.length;
        return Windows.teams.findIndex((team, i) => { const o = plan.at(i); return x >= o.x && x <= o.x + plan.w && y >= o.y - 32 && y <= o.y + plan.h });
    }
    function point(w) {
        const i = Windows.teams.findIndex(team => team.windows.includes(w));
        if (i === team) aim(w); else if (i >= 0) enter(i, w);
    }
    // A click: the submap ends here and not with the release of Super.
    function pick() { Hyprland.dispatch('hl.dsp.submap("reset")'); go() }
}
