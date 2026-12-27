import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "layout.js" as Layout

// Super+Tab held. The bands draw apart: every window of every workspace lies in one or two of them, each whole and in its
// own shape, and between them she is nearer, with the chosen window large between her eyes. Tab goes back through the
// windows in the order they were used, a letter goes to its app. Nothing is animated: a key turns the plate on the same frame.
// hypr/init.lua and hypr.lua hold the keys and send them here as "aryshell <verb> <what>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: t.dark         // she only comes out of the dark: the same in the light look
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 1700)     // the window has no size until it is shown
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

    readonly property var letters: { const all = Layout.letters(order.map(w => Apps.of(w).emblem)); return order.map((w, i) => ({ w, letter: all[i] })) }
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
    readonly property var made: Layout.arrange(JSON.parse(sizes), wide)
    readonly property var places: { const all = {}; groups.forEach((g, i) => g.windows.forEach((w, n) => all[w.address] = made.cells[i]?.[n])); return all }
    // ---- dragged to another workspace: into its part of a band, or before her eyes when it has none there or is new
    property var dragged: null
    property var aim: null                  // where it would go: { id, to, mark }
    readonly property var spots: dragged ? [...Windows.teams.filter(s => !groups.some(g => g.id === s.id)), { id: 0, to: String(Windows.fresh), mark: String(Windows.fresh) }] : []
    readonly property real spot: Math.min(260, 1800 / Math.max(1, spots.length) - 24)
    readonly property real strip: Math.round((made.top + made.bottom) / 2 - 170)       // the strip that holds them, 340 high
    function under(x, y) {
        const part = made.marks.find(m => x >= m.x && x < m.to && y >= m.y && y <= m.y + m.h), id = groups[part?.space]?.id;
        if (part) return id === Windows.idOf(dragged.workspace) ? null : Windows.teams.find(s => s.id === id) ?? null;
        const from = wide / 2 - (spots.length * (spot + 24) - 24) / 2, i = Math.floor((x - from) / (spot + 24));
        return y > strip + 90 && y < strip + 290 && x > from && x - from - i * (spot + 24) < spot ? spots[i] ?? null : null;
    }
    function drop() {
        if (aim) { Windows.send(dragged, aim.to); settle.restart() }
        dragged = null;
        aim = null;
    }
    // Hyprland needs a moment until it says how large everything is now.
    Timer { id: settle; property int looks: 0; interval: 80; repeat: true; onRunningChanged: looks = 0; onTriggered: { Hyprland.refreshToplevels(); if (++looks > 2) stop() } }
    readonly property var none: ({ x: 0, y: 0, w: 1, h: 1, cell: 1 })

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
            state: JSON.stringify(root.order.map(w => [w, root.places[w.address]]).filter(p => p[1]).map(([w, p]) => [w.address, ...[p.x, p.y + root.lift / root.unit, p.w, p.h, p.w, p.h].map(v => Math.round(v * root.unit))]))
        }
    }

    component Burnt: Dot { t: root.t; color: root.c.ink; cast: 3 }
    component Dim: Burnt { color: root.c.dim }

    Rectangle { anchors.fill: parent; color: root.c.void }
    Rectangle {
        y: root.lift
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.void

        // ---- the number of each workspace, burnt into the wound
        Repeater {
            model: root.made.marks
            Item {
                id: mark
                required property var modelData
                readonly property var team: root.groups[modelData.space] ?? { id: 0, mark: "" }
                readonly property bool here: team.id === Windows.idOf(root.from?.workspace)
                x: modelData.x; y: modelData.y
                width: modelData.w; height: modelData.h
                Burnt { id: digit; anchors.horizontalCenter: parent.horizontalCenter; y: 20; height: 0.86 * font.pixelSize; text: mark.team.mark.toLowerCase(); cast: 8; elide: Text.ElideNone; font.pixelSize: Math.min(192, 16 * Math.floor(Math.min(mark.width * 1.85, mark.height * 0.6) / 16)) }
                Burnt { visible: mark.here && mark.width > 80; anchors { horizontalCenter: parent.horizontalCenter; top: digit.bottom; topMargin: 10 } horizontalAlignment: Text.AlignHCenter; text: "you are\nhere"; lineHeight: 22; lineHeightMode: Text.FixedHeight; font.pixelSize: 22 }
            }
        }

        // ---- hers
        Item {
            id: hers
            y: root.made.top
            width: parent.width; height: root.made.bottom - y
            clip: true
            Rectangle { anchors.fill: parent; color: "#000000" }
            Picture { x: (parent.width - width) / 2; y: (parent.height - height) / 2; width: Math.max(2560, parent.width); height: width * 1080 / 2560; from: [Look.picture("torn").replace(/[^/]*$/, "near.jpg"), root.t.dir + "art/near.jpg"] }
            Rectangle { width: parent.width; height: 12; color: "#010101" }
            Rip { t: root.t; width: parent.width; height: 12; row: 2 }
            Rectangle { y: parent.height - 12; width: parent.width; height: 12; color: "#010101" }
            Rip { t: root.t; y: parent.height - 12; width: parent.width; height: 12; row: 2; from: 900 }
        }

        Repeater {
            id: members
            model: ScriptModel { values: root.order }
            Member {
                required property var modelData
                readonly property bool carried: root.dragged === modelData
                t: root.t; c: root.c
                still: !!root.dragged
                // It hangs small over the pointer: what is under that stays in view.
                scale: carried ? Math.min(1, 260 / width, 150 / height) : 1
                transformOrigin: Item.TopLeft
                x: carried ? mouse.now.x - mouse.grip * width * scale : cell.x
                y: carried ? mouse.now.y - (height + 36) * scale - 16 : cell.y
                z: carried ? 9 : 0
                w: modelData
                cell: root.places[modelData?.address] ?? root.none
                visible: cell !== root.none
                letter: root.letters.find(l => l.w === modelData)?.letter ?? ""
                on: modelData === root.chosen
                from: modelData === root.from
                capture: root.visible
            }
        }

        // ---- the chosen window between her eyes: whole, never larger than life
        Item {
            id: stage
            visible: !root.dragged
            readonly property var w: root.chosen
            readonly property Item member: { members.count; for (let i = 0; i < root.order.length; i++) if (members.itemAt(i)?.w === w && w) return members.itemAt(i); return null }
            readonly property bool pictured: member?.view.hasContent ?? false
            readonly property var size: { const [a = 0, b = 0] = w?.lastIpcObject.size ?? []; return a > 0 && b > 0 ? [a / root.unit, b / root.unit] : [1600, 1000] }
            // The name of a tall window stands beside it, of any other above it.
            readonly property bool tall: !!w && size[0] / size[1] < 1.2
            readonly property real k: Math.min(1, (tall ? 910 : 1240) / size[0], (hers.height - 80 - (tall ? 0 : 116)) / size[1])
            readonly property real wide: w ? size[0] * k : 900
            readonly property real high: w ? size[1] * k : 0
            readonly property string name: w ? Apps.of(w).name : "empty"
            readonly property string letter: root.letters.find(l => l.w === w)?.letter ?? ""
            readonly property string place: "workspace " + Windows.called(root.space)
            readonly property string kind: !w ? "" : w.lastIpcObject.pinned ? "pinned" : w.lastIpcObject.floating ? "floating" : "tiled"
            // The upper left corner of the window.
            x: Math.round(tall ? (root.wide - wide - 330) / 2 + 330 : (root.wide - wide) / 2)
            y: Math.round(hers.y + (tall ? (hers.height - high) / 2 : (hers.height - high - 116) / 2 + 116) - 8)

            component Letter: Rectangle {
                visible: stage.letter
                width: 64; height: 64
                color: root.c.ink
                Rectangle { z: -1; x: 6; y: 6; width: 64; height: 64; color: "#000000" }
                Dot { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: 62; text: stage.letter.toLowerCase(); color: root.c.void; font.pixelSize: 48 }
            }

            // above
            Rectangle {
                visible: !stage.tall
                x: -70; y: -116
                width: Math.max(named.x + named.width + 22 + (letter.visible ? letter.width + 22 : 0) + 24 + where.width + 64 + Math.min(title.implicitWidth, 360), stage.w ? 660 : 940, stage.wide - 90); height: 116
                color: root.c.void
                Rectangle { x: -28; width: 28; height: 116; color: "#010101" }
                Rip { t: root.t; x: -120; y: -4; width: parent.width + 180; height: 9; from: 700; row: 5 }
                Row {
                    id: above
                    x: 24
                    height: 116
                    spacing: 22
                    Emblem { visible: !!stage.w; t: root.t; w: stage.w; width: 80; height: 80; anchors.verticalCenter: parent.verticalCenter }
                    Burnt { id: named; height: 112; text: stage.name; cast: 8; font.pixelSize: 96; width: Math.min(implicitWidth, root.wide / 4.6) }
                    Letter { id: letter; anchors.verticalCenter: parent.verticalCenter }
                    Burnt { id: title; height: 116; font.pixelSize: 32; text: stage.w ? Apps.title(stage.w) : "nothing open here"; width: Math.max(1, Math.min(implicitWidth, where.x - x - 40)); visible: width > 60 || !stage.w }
                }
                Row { id: where; anchors { right: parent.right; rightMargin: 24 } Burnt { height: 116; width: Math.min(implicitWidth, 330); text: stage.place } Dim { height: 116; visible: stage.kind; text: "  ·  " } Burnt { height: 116; text: stage.kind } }
            }
            // beside
            Rectangle {
                visible: stage.tall
                x: -330; y: Math.min(40, hers.y + hers.height - 24 - stage.y - height)       // it stays in her band
                width: 330; height: beside.height + 56
                color: root.c.void
                Rectangle { y: -28; width: 330; height: 28; color: "#010101" }
                Rip { t: root.t; x: -120; y: -4; width: parent.width + 120; height: 9; from: 700; row: 5 }
                Column {
                    id: beside
                    x: 24; y: 26
                    spacing: 14
                    Emblem { t: root.t; w: stage.w; width: 80; height: 80 }
                    Burnt { text: stage.name; cast: 8; width: 290; font.pixelSize: Math.min(96, 16 * Math.floor(560 / Math.max(1, stage.name.length) / 16)) || 32 }
                    Letter {}
                    Burnt { text: Apps.title(stage.w); width: 284; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 34; lineHeightMode: Text.FixedHeight; font.pixelSize: 32 }
                    Burnt { width: 290; text: stage.place }
                    Dim { text: stage.kind }
                }
            }

            Rectangle { visible: !!stage.w; x: 44; y: 44; width: stage.wide + 5; height: stage.high + 5; color: "#000000" }
            Rectangle { visible: !!stage.w; x: 22; y: 22; width: stage.wide + 5; height: stage.high + 5; color: root.c.hot }
            Rectangle { visible: !!stage.w; x: -5; y: -5; width: stage.wide + 10; height: stage.high + 10; color: root.c.plate }
            Rectangle { visible: !!stage.w && !stage.pictured; width: stage.wide; height: stage.high; color: "#0d0f10"; Emblem { t: root.t; w: stage.w; anchors.centerIn: parent; width: 256; height: 256 } }
            // The capture of its small picture again: it costs no second one and is never behind it.
            ShaderEffectSource {
                visible: stage.pictured
                sourceItem: stage.pictured ? stage.member.view : null
                width: stage.wide; height: stage.high
                textureSize: Qt.size(Math.round(width * root.unit), Math.round(height * root.unit))
            }
        }

        // ---- the corner: the mark, how many, and the keys
        Column {
            x: root.made.corner.x; y: root.made.corner.y + 10
            readonly property int all: Windows.teams.reduce((n, s) => n + s.windows.length, 0)
            readonly property int spaces: Windows.teams.filter(s => s.windows.length).length
            Row { Burnt { height: 48; font.pixelSize: 40; text: Quickshell.env("USER") + "/index"; width: Math.min(implicitWidth, 240) } Burnt { height: 48; font.pixelSize: 40; text: "_"; color: root.c.acid } }
            Burnt { height: 28; font.pixelSize: 22; text: parent.all ? `${parent.all} window${parent.all === 1 ? "" : "s"} · ${parent.spaces} workspace${parent.spaces === 1 ? "" : "s"}` : "nothing is open" }
            Burnt { visible: parent.all > root.order.length; height: 28; font.pixelSize: 22; text: `${parent.all - root.order.length} older ones not shown` }
            Item { width: 1; height: 4 }
            Repeater {
                model: [["tab", "next"], ["shift+tab", "back"], ["a letter", "its app"], ["1 to 9", "workspace"], ["release super", "go"], ["esc", "stay"], ["click", "go"], ["drag", "move it"], ["middle click", "close"]]
                Row { required property var modelData; Burnt { width: 162; height: 24; font.pixelSize: 22; text: modelData[0] } Dim { height: 24; font.pixelSize: 22; text: modelData[1] } }
            }
        }
        // The widest piece of the wound that is left holds the counter.
        Counter {
            readonly property var room: root.made.left
            readonly property int fits: 16 * Math.floor(Math.min(320, room.w / (half ? 3.4 : 2.75), room.h * 0.9) / 16)
            visible: fits >= 96
            x: room.x + (room.w - width) / 2; y: room.y + (room.h - height) / 2 - 8
            t: root.t; ink: root.c.ink; cut: "#000000"
            size: Math.max(16, fits)
            digits: [Settings.hour(clock.date), Qt.formatTime(clock.date, "mm")]
            half: Settings.half(clock.date)
        }
        SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }

        // ---- while a window is dragged: a strip before her eyes asks where to
        Loader {
            active: !!root.dragged
            anchors.fill: parent
            sourceComponent: Item {
                id: ask
                readonly property string name: Apps.of(root.dragged).name
                Rectangle {
                    y: root.strip
                    x: (parent.width - width) / 2
                    width: Math.max(1080, root.spots.length * (root.spot + 24) + 96); height: 340
                    color: root.c.void
                    Rectangle { x: -28; width: 28; height: parent.height; color: "#010101" }
                    Rip { t: root.t; x: -120; y: -4; width: parent.width + 180; height: 9; from: 700; row: 5 }
                    Rip { t: root.t; x: -60; y: parent.height - 4; width: parent.width + 160; height: 9; from: 1300; row: 2 }
                    Burnt { width: parent.width - 48; x: 24; y: 8; height: 76; horizontalAlignment: Text.AlignHCenter; text: "move " + ask.name; cast: 5; font.pixelSize: 64 }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 90
                        spacing: 24
                        Repeater {
                            model: root.spots
                            Item {
                                id: spot
                                required property var modelData
                                readonly property bool on: root.aim?.to === modelData.to
                                width: root.spot; height: 200
                                Rectangle { x: 8; y: 8; width: parent.width; height: parent.height; color: spot.on ? root.c.hot : "#000000" }
                                Rectangle { anchors.fill: parent; color: spot.on ? root.c.plate : root.c.tape; border { width: spot.on ? 0 : 3; color: root.c.ink } }
                                Dot { t: root.t; y: 12; width: parent.width; height: 124; horizontalAlignment: Text.AlignHCenter; text: spot.modelData.mark; color: spot.on ? root.c.void : root.c.ink; font.pixelSize: 128 }
                                Dot { t: root.t; y: 148; width: parent.width; height: 40; horizontalAlignment: Text.AlignHCenter; text: spot.on ? "let go" : spot.modelData.id ? "empty" : "new"; color: spot.on ? root.c.void : root.c.ink; font.pixelSize: 32 }
                            }
                        }
                    }
                    Burnt { y: 300; width: parent.width; height: 34; horizontalAlignment: Text.AlignHCenter; text: root.aim ? `let go: ${ask.name} moves to workspace ${root.aim.mark}` : "drop it on another workspace, or here for a new one" }
                }
                Repeater {
                    model: root.made.marks.filter(mark => root.groups[mark.space]?.id === root.aim?.id)
                    Item {
                        id: part
                        required property var modelData
                        x: modelData.x + 4; y: modelData.y + 4
                        width: modelData.to - modelData.x - 8; height: modelData.h - 8
                        Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; color: "transparent"; border { width: 8; color: root.c.hot } }
                        Rectangle { anchors.fill: parent; color: "transparent"; border { width: 8; color: root.c.plate } }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 44; color: root.c.plate; Dot { t: root.t; x: 8; width: parent.width - 16; height: 44; horizontalAlignment: Text.AlignHCenter; text: "let go" + (part.width > 420 ? `: ${ask.name} moves here` : ""); color: root.c.void; font.pixelSize: 32 } }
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
            function at(event) { return root.order.find(w => { const p = root.places[w.address]; return p && event.x >= p.x - 3 && event.x <= p.x + p.cell + 12 && event.y >= p.y - 48 && event.y <= p.y + p.h + 36 }) ?? null }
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
                if (event.button === Qt.MiddleButton) { Windows.close(w); return }
                if (w) root.choose(w);
                Hyprland.dispatch('hl.dsp.submap("reset")');
                root.go();
            }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }
    }
}
