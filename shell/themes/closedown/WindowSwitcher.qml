import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "layout.js" as Layout

// Super+Tab held. Every window of every workspace stands in the two columns, each whole and in its own shape, and the
// chosen one stands large in the circle, which is a lamp now. Tab goes back through the windows in the order they were
// used, a letter goes to its app. Nothing is animated: a key moves the frame on the same frame of the screen.
// hypr/init.lua and hypr.lua hold the keys and send them here as "aryshell <verb> <what>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: t.dark         // the lamp is lit in the light look too
    readonly property bool upright: !!screen && screen.width < 1.2 * screen.height        // the lamp stands under the columns
    readonly property real unit: upright ? screen.width / 1300 : (screen?.height ?? 1440) / 1440     // the window has no size until it is shown
    readonly property real high: (screen?.height ?? 1440) / unit
    readonly property real wide: (screen?.width ?? 2560) / unit

    property bool open: false               // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property var order: []                  // the windows, last used first and the one we came from at the end. Fixed while it is open
    property var from: null
    property var chosen: null               // a window, or null on an empty workspace
    property int space: 0                   // the id of its workspace
    property real openedAt

    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front

    readonly property var letters: { const all = Layout.letters(order.map(w => Apps.of(w).emblem)); return order.map((w, i) => ({ w, letter: all[i] })) }
    readonly property var groups: open ? Windows.teams.filter(s => s.windows.some(w => order.includes(w))).map(s => ({ id: s.id, mark: s.mark, windows: Layout.numbered(s.windows.filter(w => order.includes(w))) })) : []
    // As text, because Hyprland tells of every window one by one: the columns are only laid again when something has changed.
    readonly property string sizes: {
        const size = w => { const o = w.lastIpcObject, [w1 = 0, h1 = 0] = o.size ?? []; return { address: w.address, w: (w1 > 0 ? w1 : 1600) / unit, h: (h1 > 0 ? h1 : 1000) / unit, float: !!o.floating } };
        return JSON.stringify(groups.map(g => ({ id: g.id, mark: g.mark, windows: g.windows.map(size) })));
    }
    readonly property var places: {
        const groups = JSON.parse(sizes), left = 103, right = wide - 595, made = Layout.arrange(groups.map(g => g.windows), wide), all = {};
        groups.forEach((g, i) => g.windows.forEach((w, n) => {
            const cell = made.cells[i][n];
            all[w.address] = Object.assign({}, cell, { x: (cell.side ? right : left) + cell.x, y: 60 + cell.y, n: n + 1, space: g.id });
        }));
        return { all, edges: made.edges.map(s => ({ mark: groups[s.space].mark, id: groups[s.space].id, x: s.side ? wide - 88 : 44, y: 60 + s.y, h: s.h })) };
    }
    // ---- dragged to another workspace: over its stretch of a column, or in the lamp when it has none there or is new
    property var dragged: null
    property var aim: null                  // where it would go: { id, to, mark }
    readonly property var spots: dragged ? [...Windows.teams.filter(s => !groups.some(g => g.id === s.id)), { id: 0, to: String(Windows.fresh), mark: String(Windows.fresh) }] : []
    readonly property real spot: Math.min(280, 1120 / Math.max(1, spots.length) - 24)
    function under(x, y) {
        const lies = s => y >= s.y - 8 && y <= s.y + s.h + 8 && (s.x < wide / 2 ? x < 612 : x > wide - 612);
        const edge = places.edges.find(lies);
        if (edge) return edge.id === Windows.idOf(dragged.workspace) ? null : Windows.teams.find(s => s.id === edge.id) ?? null;
        const k = card.radius / 660;
        x = wide / 2 + (x - wide / 2) / k;
        y = card.centre + (y - card.centre) / k;
        const from = wide / 2 - (spots.length * (spot + 24) - 24) / 2, i = Math.floor((x - from) / (spot + 24));
        return Math.abs(y - card.centre) < 150 && x > from && x - from - i * (spot + 24) < spot ? spots[i] ?? null : null;
    }
    function drop() {
        if (aim) { Windows.send(dragged, aim.to); settle.restart() }
        dragged = null;
        aim = null;
    }
    // Hyprland needs a moment until it says how large everything is now.
    Timer { id: settle; property int looks: 0; interval: 80; repeat: true; onRunningChanged: looks = 0; onTriggered: { Hyprland.refreshToplevels(); if (++looks > 2) stop() } }
    readonly property var none: ({ x: 0, y: 0, w: 1, h: 1, cell: 1, n: 1 })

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
            state: JSON.stringify(root.order.map(w => [w, root.places.all[w.address]]).filter(p => p[1]).map(([w, p]) => [w.address, ...[p.x, p.y, p.w, p.h, p.w, p.h].map(v => Math.round(v * root.unit))]))
        }
    }

    Item {
        width: root.wide
        height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft

        Card { id: card; t: root.t; c: root.c; width: parent.width; height: parent.height; centre: root.upright ? 1830 : 720; radius: root.upright ? 420 : Math.min(660, middle - 620); picture: root.t.dir + "art/lamp.jpg" }
        Month { t: root.t; c: root.c; width: parent.width }
        Hours { t: root.t; c: root.c; y: parent.height - 44; width: parent.width }

        // A workspace owns a stretch of the edge in its colour.
        Repeater {
            model: root.places.edges
            Rectangle {
                required property var modelData
                x: modelData.x; y: modelData.y
                width: 44; height: modelData.h
                color: Layout.bars(root.t.wedge.dark, root.c.wound)[Math.max(0, modelData.id - 1) % 6]
                Anton { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 6; text: modelData.mark; color: "#0a0a08"; font.pixelSize: 44 }
            }
        }

        Repeater {
            id: members
            model: ScriptModel { values: root.open ? root.order : [] }
            Member {
                required property var modelData
                t: root.t; c: root.c
                still: !!root.dragged
                carried: root.dragged === modelData
                // It hangs small over the pointer: what is under that stays in view.
                scale: carried ? Math.min(1, 260 / width, 150 / height) : 1
                transformOrigin: Item.TopLeft
                x: carried ? mouse.now.x - mouse.grip * width * scale : cell.x
                y: carried ? mouse.now.y - height * scale - 14 : cell.y
                z: carried ? 9 : on ? 1 : 0
                w: modelData
                cell: root.places.all[modelData?.address] ?? root.none
                visible: cell !== root.none
                number: cell.n
                letter: root.letters.find(l => l.w === modelData)?.letter ?? ""
                on: modelData === root.chosen
                from: modelData === root.from
                capture: root.visible
            }
        }

        // ---- the lamp, and in it the chosen window: whole, never larger than life
        Item {
            id: stage
            visible: !root.dragged
            readonly property var w: root.chosen
            readonly property var cell: root.places.all[w?.address] ?? null
            readonly property Item member: { members.count; for (let i = 0; i < root.order.length; i++) if (members.itemAt(i)?.w === w && w) return members.itemAt(i); return null }
            readonly property bool pictured: member?.view.hasContent ?? false
            readonly property var size: { const [a = 0, b = 0] = w?.lastIpcObject.size ?? []; return a > 0 && b > 0 ? [a / root.unit, b / root.unit] : [1600, 1000] }
            readonly property real k: Math.min(1, 1260 / Math.hypot(size[0], size[1]), 620 / size[1])
            readonly property real tall: w ? size[1] * k : 0
            // Their middle is a little under that of the circle: the name above needs more room than the lines below.
            x: card.middle; y: card.centre
            scale: card.radius / 660
            transformOrigin: Item.TopLeft

            Row {
                id: head
                y: -parent.tall / 2 - 250
                x: -width / 2
                spacing: 30
                readonly property real fits: Math.min(1, 640 / Math.max(1, metrics.advanceWidth))
                TextMetrics { id: metrics; font { family: root.t.fonts.display; pixelSize: 212; letterSpacing: 2 } text: name.text }
                Rectangle {
                    width: digit.implicitWidth + 52; height: 212
                    color: "#0a0a08"
                    Anton { id: digit; t: root.t; anchors.centerIn: parent; text: stage.w ? stage.cell?.n ?? "" : root.space > 0 ? root.space : Windows.label(root.space)[0] ?? ""; color: root.t.dark.acc; font.pixelSize: 212 }
                }
                Anton {
                    id: name
                    t: root.t
                    height: 212
                    verticalAlignment: Text.AlignVCenter
                    text: stage.w ? Apps.of(stage.w).name.toLowerCase() : "empty"
                    color: "#0a0a08"
                    font { pixelSize: Math.floor(212 * head.fits); letterSpacing: 2 }
                }
            }
            Repeater {
                model: stage.w ? [[11, "#0a0a08"], [9, root.c.fg], [4, "#0a0a08"]] : []
                Rectangle {
                    required property var modelData
                    x: picture.x - modelData[0]; y: picture.y - modelData[0]
                    width: picture.width + 2 * modelData[0]; height: picture.height + 2 * modelData[0]
                    color: modelData[1]
                }
            }
            // The capture of its small picture again: it costs no second one and is never behind it.
            ShaderEffectSource {
                id: picture
                visible: stage.pictured
                sourceItem: stage.pictured ? stage.member.view : null
                width: stage.size[0] * stage.k; height: stage.tall
                x: -width / 2; y: -height / 2
                textureSize: Qt.size(Math.round(width * root.unit), Math.round(height * root.unit))
            }
            Rectangle { visible: !!stage.w && !stage.pictured; anchors.fill: picture; color: root.c.card; Emblem { t: root.t; w: stage.w; anchors.centerIn: parent; width: 0.5 * Math.min(parent.width, parent.height); height: width } }

            component Ink: Mono { t: root.t; color: "#0a0a08"; height: 38; font { pixelSize: 20; bold: true } }
            component Cap: Key { t: root.t; ink: "#0a0a08"; size: 18; anchors.verticalCenter: parent.verticalCenter }
            Column {
                y: parent.tall / 2 + 28
                x: -width / 2
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 44
                    spacing: 14
                    readonly property string letter: root.letters.find(l => l.w === stage.w)?.letter.toLowerCase() ?? ""
                    Ink { height: 44; width: Math.min(implicitWidth, 560); text: stage.w ? Apps.title(stage.w) || Apps.of(stage.w).name : "nothing open here"; font.pixelSize: 32 }
                    Ink { height: 44; text: "· " + Windows.called(root.space) + (parent.letter ? " ·" : ""); font.pixelSize: 32 }
                    Key { visible: parent.letter; t: root.t; anchors.verticalCenter: parent.verticalCenter; ink: "#0a0a08"; size: 26; text: parent.letter }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 40
                    spacing: 8
                    Cap { text: "tab" } Ink { text: "next  " }
                    Cap { text: "shift+tab" } Ink { text: "back  " }
                    Cap { text: "a letter" } Ink { text: "that app  " }
                    Cap { text: "↑ ↓" } Ink { text: "workspace" }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 40
                    spacing: 8
                    Cap { text: "release super" } Ink { text: "go  " }
                    Cap { text: "esc" } Ink { text: "stay  " }
                    Ink { text: "click: go · drag: move · middle click: close" }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    readonly property int all: Windows.teams.reduce((n, s) => n + s.windows.length, 0)
                    readonly property int spaces: Windows.teams.filter(s => s.windows.length).length
                    Ink { height: 40; text: Quickshell.env("USER") + "/index"; font.pixelSize: 22 }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 19; height: 30; color: "#0a0a08"; Rectangle { x: 3; y: 23; width: 13; height: 3; color: root.t.dark.acc } }
                    Ink { height: 40; font.pixelSize: 22; text: ` · ${parent.all} window${parent.all === 1 ? "" : "s"} on ${parent.spaces} workspace${parent.spaces === 1 ? "" : "s"}` + (parent.all > root.order.length ? ` · ${parent.all - root.order.length} not shown` : "") }
                }
            }
        }

        // ---- while a window is dragged: the lamp asks where to
        Loader {
            active: !!root.dragged
            anchors.fill: parent
            sourceComponent: Item {
                id: ask
                readonly property string name: Apps.of(root.dragged).name.toLowerCase()
                Item {
                    x: card.middle - 720; y: card.centre - 720
                    width: 1440; height: 1440
                    scale: card.radius / 660
                    component Line: Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; color: "#0a0a08"; height: 44; font { pixelSize: 26; bold: true } }
                    Anton { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 330; width: 900; height: 200; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 60; text: "move " + ask.name; color: "#0a0a08"; font { pixelSize: 180; letterSpacing: 2 } }
                    Row {
                        anchors.centerIn: parent
                        spacing: 24
                        Repeater {
                            model: root.spots
                            Rectangle {
                                id: spot
                                required property var modelData
                                readonly property bool on: root.aim?.to === modelData.to
                                width: root.spot; height: 280
                                color: "#0a0a08"
                                Rectangle { visible: spot.on; anchors { fill: parent; margins: 8 } color: root.c.acc }
                                Anton { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 26; text: spot.modelData.mark; color: spot.on ? "#0a0a08" : root.c.acc; font.pixelSize: 170 }
                                Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 218; height: 34; text: spot.on ? "let go" : spot.modelData.id ? "empty" : "new"; color: spot.on ? "#0a0a08" : root.c.fg; font { pixelSize: 26; bold: true } }
                            }
                        }
                    }
                    Line { y: 900; text: root.aim ? `let go: ${ask.name} moves to ${Windows.called(root.aim.id || Number(root.aim.to))}` : "drop it on a workspace at the side" }
                    Line { y: 944; text: root.aim ? "" : "or here for a new one" }
                }

                Repeater {
                    model: root.places.edges.filter(edge => edge.id === root.aim?.id)
                    Rectangle {
                        required property var modelData
                        x: modelData.x > root.wide / 2 ? root.wide - 612 : 36; y: modelData.y - 8
                        width: 576; height: modelData.h + 16
                        color: "transparent"
                        border { width: 8; color: root.c.acc }
                        Rectangle { anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 52; color: root.c.acc; Mono { t: root.t; anchors.centerIn: parent; text: `let go: ${ask.name} moves here`; color: "#0a0a08"; font { pixelSize: 24; bold: true } } }
                    }
                }
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
            function at(event) { return root.order.find(w => { const p = root.places.all[w.address]; return p && event.x >= p.x - 3 && event.x <= p.x + p.w + 3 && event.y >= p.y - 63 && event.y <= p.y + p.h + 3 }) ?? null }
            property var held: null         // the window under the left button
            property point began
            property point now
            property real grip              // where in its width it is held, 0 to 1
            property bool moved: false
            onPressed: event => {
                held = event.button === Qt.LeftButton ? at(event) : null;
                began = now = Qt.point(event.x, event.y);
                moved = false;
                const p = root.places.all[held?.address];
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
                if (event.button === Qt.MiddleButton) { Windows.close(w); return }
                if (w) root.choose(w);
                Hyprland.dispatch('hl.dsp.submap("reset")');
                root.go();
            }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }
    }
}
