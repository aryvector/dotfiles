import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The table of contents. Every window is a chapter, every workspace a part of the book. hypr/init.lua holds the keys and
// sends them here as "aryshell <verb> <number>": J K L M U I O P are the chapters of the part under the ribbon, Up and
// Down turn to another part. A click on the thumb index opens it for the mouse, "aryshell contents <workspace>".
// It keeps clear of the bar, of whatever theme that is: everything is drawn on a sheet as high as what is left.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: (screen?.height ?? 1440) / 1440   // the window has no size until it is shown
    readonly property real high: height / unit

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property int sel: 0
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property bool mouse: false      // opened with the mouse: it stays until a choice is made, and takes the keys
    property real openedAt          // when the screen was asked for, for the frame log
    readonly property var chosen: slots[sel] ?? null
    property var held: null         // the window under the mouse button
    property var dragged: null      // the same, once the mouse has pulled it off its line
    property int target: -1         // the part it hangs over; as many as there are parts: the new one
    readonly property bool lands: !!dragged && target >= 0 && !Windows.teams[target]?.windows.includes(dragged)
    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front
    readonly property int count: Windows.teams.reduce((all, s) => all + s.windows.length, 0)

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: mouse ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "aryshell-switcher"

    // The focused window comes last: J is always somewhere else to go.
    function membersOf(team) {
        const all = Windows.teams[team]?.windows ?? [];
        return [...all.filter(w => w !== root.here), ...all.filter(w => w === root.here)];
    }

    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        const here = Math.max(0, Windows.current);
        const others = [].concat(...Windows.teams.map(t => t.windows)).filter(w => w !== root.here).sort((a, b) => Windows.age(a) - Windows.age(b));
        // Nobody else in this part: start with the part used last, so a tap always goes back.
        turn(!others.length || others.some(w => Windows.teams[here]?.windows.includes(w))
            ? here : Windows.teams.findIndex(t => t.windows.includes(others[0])));
        mouse = false;
        open = true;
        if (!quiet) show.restart();
    }
    property var rest: null         // where the mouse was last
    function turn(to) {
        team = to;
        space = Windows.teams[to]?.id ?? 0;
        slots = membersOf(to);
        sel = 0;
    }
    function step(by) {
        const next = Math.max(0, Math.min(Windows.teams.length - 1, team + by));
        if (next !== team) turn(next);
    }
    function pick(part, chapter) {
        if (part !== team) turn(part);
        sel = chapter;
    }

    function go() {
        const w = chosen, space = Windows.teams[team];
        if (w) {
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${w.address}" })`);
        } else if (space && team !== Windows.current) {
            Windows.enter(space);
        }
        leave();
    }

    // The mouse waits beside the contents, level with the ribbon: to the right it touches that line. hypr/init.lua puts it
    // back. Only once the screen is there, or it would focus the window under it.
    function park() {
        rest = null;
        if (visible && open && !mouse)
            Hyprland.dispatch(`hl.dsp.cursor.move({ x = ${Math.round(screen.x + screen.width - 880 * unit)}, y = ${Math.round(screen.y + (263 + flick.at - flick.contentY) * unit)} })`);
    }

    // Whether the mouse itself moved, and not what is under it.
    function moved(area, x, y) {
        const at = area.mapToItem(null, x, y), first = !rest;
        const other = !first && (Math.abs(at.x - rest.x) > 0.5 || Math.abs(at.y - rest.y) > 0.5);
        if (first || other) rest = at;
        return other;
    }

    // The part at this place of the sheet, -1 for none.
    function partAt(x, y) {
        const p = sheet.mapToItem(toc, x, y);
        if (p.x < 0) return -1;
        if (p.y >= toc.height - 142) return Windows.teams.length;
        return p.y >= flick.y ? parts.childAt(100, p.y - flick.y + flick.contentY)?.index ?? -1 : -1;
    }

    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = mouse = false;
        held = dragged = null;
        show.stop();
        visible = false;
        enter.stop();
        slots = [];     // windows that close later must not stay in a list that is made anew: Qt crashes on them
    }
    function appear() {
        rest = null;
        openedAt = Date.now();
        visible = true;
        if (Look.motion !== "none") enter.restart();
    }

    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer { id: show; interval: 100; onTriggered: root.appear() }
    NumberAnimation { id: enter; target: toc; property: "slide"; from: 840; to: 0; duration: 120; easing.type: Easing.OutQuad }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openlayer" && event.data === root.WlrLayershell.namespace) return root.park();
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (verb === "contents" && !root.open && !Busy.on) {
                root.start(true);
                root.turn(Math.max(0, Windows.teams.findIndex(s => s.id === +n)));
                root.mouse = true;
                return root.appear();
            }
            if (!root.open) return;
            if (verb === "slot") { if (+n < root.slots.length) root.sel = +n }
            else if (verb === "next") root.sel = (root.sel + 1) % Math.max(1, root.slots.length);
            else if (verb === "team") root.step(+n);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
        }
    }
    Connections { target: Busy; function onOnChanged() { if (Busy.on && root.mouse) root.leave() } }
    // A window opens, closes or moves away while the keys are held: the others keep their order and the choice stays.
    Connections {
        target: Windows
        function onTeamsChanged() {
            if (!root.open) return;
            if (!Windows.teams.some(t => t.windows.includes(root.held))) root.held = root.dragged = null;
            const at = Windows.teams.findIndex(t => t.id === root.space);
            if (at < 0) return root.turn(Math.max(0, Windows.current));
            root.team = at;
            const now = Windows.teams[at].windows, stay = root.slots.filter(w => now.includes(w)), chosen = root.chosen;
            const next = [...stay, ...now.filter(w => !stay.includes(w))];
            if (next.length === root.slots.length && next.every((w, i) => w === root.slots[i])) return;
            root.slots = next;
            root.sel = Math.max(0, next.indexOf(chosen));
            Hyprland.refreshToplevels();
        }
    }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog { openedAt: root.openedAt; running: root.visible }
    }

    Item {
        id: sheet
        width: root.width / root.unit
        height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            const letter = "JKLMUIOP".indexOf(event.text.toUpperCase());
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.go();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                if (root.sel < root.slots.length - 1) root.sel++; else if (root.team < Windows.teams.length - 1) root.turn(root.team + 1);
            } else if (event.key === Qt.Key_Up) {
                if (root.sel > 0) root.sel--; else if (root.team > 0) { root.turn(root.team - 1); root.sel = Math.max(0, root.slots.length - 1) }
            } else if (event.text && letter >= 0 && letter < root.slots.length) root.sel = letter;
        }

        // Pulls a window off its line or off the page. Here and not in the line: the lines are made anew when a window comes or goes.
        DragHandler {
            id: hand
            readonly property point at: centroid.position
            target: null
            dragThreshold: 12
            onAtChanged: if (active) root.target = root.partAt(at.x, at.y)
            onActiveChanged: {
                if (active) { root.dragged = root.held; root.target = root.partAt(at.x, at.y); return }
                const w = root.dragged, to = Windows.teams[root.target]?.to ?? Windows.fresh, lands = root.lands;
                root.held = root.dragged = null;
                if (lands) Windows.send(w, to);
            }
            onCanceled: root.held = root.dragged = null
        }
        // Held over the first or the last line, the contents turn on.
        Timer {
            readonly property int way: !root.dragged || hand.at.x < toc.x ? 0 : hand.at.y < flick.y + 50 ? -1 : hand.at.y > flick.y + flick.height - 50 && hand.at.y < flick.y + flick.height ? 1 : 0
            interval: 16
            repeat: true
            running: way !== 0 && (way < 0 ? flick.contentY > 0 : flick.contentY < flick.contentHeight - flick.height)
            onTriggered: { flick.roll += 9 * way; root.target = root.partAt(hand.at.x, hand.at.y) }
        }

        Rectangle { anchors.fill: parent; color: root.c.veil }
        // Anywhere on the left opens what is shown there; with the mouse alone, a click beside the page closes.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.moved(this, mouseX, mouseY)
            onPositionChanged: event => root.moved(this, event.x, event.y)
            onPressed: event => { const page = views.itemAt(root.sel); root.held = page?.contains(mapToItem(page, event.x, event.y)) ? root.chosen : null }
            onClicked: event => {
                const page = views.itemAt(root.sel), at = page ? mapToItem(page, event.x, event.y) : null;
                if (root.mouse && !(page && page.contains(at))) return root.leave();
                Hyprland.dispatch('hl.dsp.submap("reset")');
                root.go();
            }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }

        // ---- the page: the chapter under the ribbon, whole and live
        Item {
            id: page
            readonly property var app: Apps.of(root.chosen)
            property bool live: false
            readonly property var part: Windows.teams[root.team] ?? null
            readonly property int number: Windows.teams.slice(0, root.team).reduce((all, s) => all + s.windows.length, 0) + root.sel + 1
            x: 110; y: 100
            width: sheet.width - 840 - 2 * x
            height: sheet.height - 190
            Row {
                spacing: 22
                Mono { t: root.t; text: page.part ? "part " + page.part.mark + (page.part.name !== page.part.mark ? " · " + page.part.name : "") : ""; color: root.c.muted; font { pixelSize: 16; letterSpacing: 1.3 } }
                Mono { t: root.t; visible: root.chosen; text: "chapter " + page.number + " of " + root.count; color: root.c.muted; font { pixelSize: 16; letterSpacing: 1.3 } }
                Mono { t: root.t; visible: page.live && !root.dragged; text: "live"; color: root.c.acc; font { pixelSize: 16; letterSpacing: 1.3 } }
            }
            Serif { id: name; t: root.t; y: 40; height: 72; width: Math.min(implicitWidth, page.width); text: root.chosen ? Words.title(page.app.name) : "A blank page"; color: root.c.fg; font { pixelSize: 62; letterSpacing: -0.6 } }
            Serif {
                t: root.t; y: 40; height: 72
                x: name.width + 18
                width: page.width - x
                visible: root.chosen && Apps.title(root.chosen) && width > 120
                text: "— " + Apps.title(root.chosen)
                color: root.c.muted
                font { pixelSize: 62; italic: true; letterSpacing: -0.6 }
            }
            Item {
                id: room
                y: 150
                width: parent.width
                height: parent.height - 150 - 62
                Repeater {
                    id: views
                    model: root.visible ? root.slots.slice(0, 8) : []
                    Rectangle {
                        id: leaf
                        readonly property alias view: view
                        required property var modelData
                        required property int index
                        readonly property bool live: view.hasContent
                        // Before the first picture the size Hyprland names. Never cut, never stretched, never larger than life.
                        // Hyprland squeezes a window among many to nothing, or to less than that.
                        readonly property var told: modelData.lastIpcObject.size ?? [0, 0]
                        readonly property var size: view.hasContent ? [view.sourceSize.width, view.sourceSize.height] : told[0] > 8 && told[1] > 8 ? told : [1280, 720]
                        readonly property real fit: Math.min(1 / root.unit, (room.width - 2) / size[0], (room.height - 2) / size[1])
                        visible: index === root.sel
                        width: size[0] * fit + 2; height: size[1] * fit + 2
                        color: root.c.bg
                        Binding { when: leaf.visible; target: page; property: "live"; value: leaf.live }
                        // The sheets of the part lie under it.
                        Repeater {
                            model: Math.min(3, root.slots.length - 1)
                            Rectangle { required property int index; z: -1 - index; x: 7 * (index + 1); y: 7 * (index + 1); width: leaf.width; height: leaf.height; color: root.c.card; border { width: 1; color: root.c.dots } }
                        }
                        Rectangle { anchors.fill: parent; color: root.c.bg }
                        Seal { visible: !view.hasContent; anchors.centerIn: parent; width: 160; height: 160; t: root.t; w: leaf.modelData; ink: root.c.fg; ground: root.c.bg }
                        WindowView {
                            id: view
                            w: leaf.modelData
                            every: leaf.visible && !root.dragged ? 33 : 0
                            anchors { fill: parent; margins: 1 }
                        }
                        Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: root.c.rule } }
                    }
                }
                // shortcut: eight pictures at most, a ninth window shows its seal.
                Seal { visible: root.sel > 7 && !!root.chosen; anchors.centerIn: parent; width: 160; height: 160; t: root.t; w: root.chosen; ink: root.c.fg; ground: root.c.bg }
                Rectangle {
                    visible: !root.chosen
                    width: parent.width; height: Math.min(parent.height, width * 0.5625)
                    color: root.c.bg
                    border { width: 1; color: root.c.dots }
                    Serif { t: root.t; anchors.centerIn: parent; text: "Nothing is open on this workspace."; color: root.c.muted; font { pixelSize: 34; italic: true } }
                }
            }
            Row {
                anchors.bottom: parent.bottom
                spacing: 28
                Key { t: root.t; ink: root.c.fg; faint: root.c.muted; key: root.mouse ? "enter" : "let go of super"; label: root.chosen ? "open this chapter" : "go to this page" }
                Key { t: root.t; ink: root.c.fg; faint: root.c.muted; key: "esc"; label: "stay where you were" }
            }
        }

        // ---- the contents
        Rectangle {
            id: toc
            property real slide: 0
            x: sheet.width - 840 + slide
            width: 840; height: sheet.height
            color: root.c.card
            Rectangle { width: 1; height: parent.height; color: root.c.rule }
            MouseArea { anchors.fill: parent; onPressed: root.held = null; onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1) }   // a click beside a line is no choice

            Serif { t: root.t; x: 72; y: 64; text: "Contents"; color: root.c.fg; font { pixelSize: 84; letterSpacing: -1.7 } }
            Mono {
                t: root.t; x: 72; y: 164
                text: root.count + (root.count === 1 ? " window · " : " windows · ") + Windows.teams.length + (Windows.teams.length === 1 ? " part" : " parts")
                color: root.c.muted
                font { pixelSize: 17; letterSpacing: 0.7 }
            }
            Tate { x: 840 - 64 - 66; y: 62; size: 52; gap: 0.2; text: "目次"; color: root.c.fg }
            Rectangle { x: 72; y: 230; width: 704; height: 2; color: root.c.rule }

            Flickable {
                id: flick
                y: 232
                width: parent.width
                height: parent.height - y - 150
                contentHeight: parts.height + 24
                clip: true
                interactive: false
                // The ribbon stays in sight.
                readonly property real at: parts.children[root.team]?.y + 52 + 62 * root.sel || 0
                property real roll: 0        // how far a dragged window has turned them on
                contentY: Math.max(0, Math.min(contentHeight - height, at - height / 2 + roll))
                Connections { target: root; function onDraggedChanged() { flick.roll = 0 } }
                // The band goes round the part that gets the window.
                Item {
                    readonly property Item part: root.lands ? parts.children[root.target] ?? null : null
                    visible: root.lands && root.target < Windows.teams.length
                    y: (part?.y ?? 0) + 14
                    width: parent.width; height: (part?.height ?? 0) - 6
                    Rectangle { width: parent.width; height: 40; color: root.t.dark.obi }
                    Rectangle { width: 10; height: parent.height; color: root.t.dark.obi }
                    Rectangle { x: parent.width - 10; width: 10; height: parent.height; color: root.t.dark.obi }
                    Rectangle { y: parent.height - 3; width: parent.width; height: 3; color: root.t.dark.obi }
                    Mono { t: root.t; x: 776 - width; y: 23 - height / 2; width: Math.min(implicitWidth, 440); text: parent.visible ? "let go: " + Apps.of(root.dragged).name + " moves here" : ""; color: root.t.dark.onObi; font { pixelSize: 16; bold: true } }
                }
                Column {
                    id: parts
                    Repeater {
                        model: Windows.teams
                        Column {
                            id: part
                            required property var modelData
                            required property int index
                            readonly property bool on: index === root.team
                            readonly property var chapters: { root.here; return on ? root.slots : root.membersOf(index) }
                            readonly property bool aim: root.lands && root.target === index
                            width: flick.width
                            Row {
                                x: 72
                                height: 52
                                topPadding: 27
                                spacing: 14
                                Mono { t: root.t; text: "part " + part.modelData.mark + (part.modelData.name !== part.modelData.mark ? " · " + part.modelData.name : ""); color: part.aim ? root.t.dark.onObi : root.c.muted; font { pixelSize: 16; letterSpacing: 1.3 } }
                                Mono { t: root.t; visible: part.index === Windows.current && !part.aim; text: "you are here"; color: root.c.acc; font { pixelSize: 16; letterSpacing: 1.3 } }
                            }
                            Repeater {
                                model: part.chapters.length ? part.chapters : [null]
                                MouseArea {
                                    id: line
                                    required property var modelData
                                    required property int index
                                    readonly property bool on: part.on && index === root.sel
                                    readonly property color faint: on ? root.c.fg : root.c.muted
                                    width: flick.width; height: 62
                                    hoverEnabled: true
                                    // Not for a line that came under a mouse that rests.
                                    onEntered: if (root.moved(line, mouseX, mouseY) && !root.dragged) root.pick(part.index, index)
                                    onPositionChanged: event => { if (root.moved(line, event.x, event.y) && !root.dragged) root.pick(part.index, index) }
                                    onPressed: root.held = modelData
                                    onClicked: { root.pick(part.index, index); Hyprland.dispatch('hl.dsp.submap("reset")'); root.go() }
                                    onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)

                                    opacity: root.dragged && modelData === root.dragged ? 0.35 : 1

                                    Ribbon { visible: line.on && !root.dragged; y: 9; color: root.t.dark.obi }
                                    Rectangle {
                                        readonly property string letter: part.on ? "jklmuiop"[line.index] ?? "" : ""
                                        x: 72; y: 11
                                        width: 44; height: 40
                                        visible: line.modelData
                                        color: line.on ? root.c.fg : "transparent"
                                        border { width: letter ? 1 : 0; color: line.faint }
                                        Mono {
                                            t: root.t; anchors.centerIn: parent
                                            // Without a letter: the number of the chapter.
                                            text: parent.letter || Windows.teams.slice(0, part.index).reduce((all, s) => all + s.windows.length, 0) + line.index + 1
                                            color: line.on ? root.c.card : parent.letter ? root.c.fg : root.c.muted
                                            font.bold: line.on
                                        }
                                    }
                                    Serif { t: root.t; visible: !line.modelData; x: 134; y: 16; height: 34; text: "a blank page"; color: line.faint; font { pixelSize: 26; italic: true } }
                                    Row {
                                        id: words
                                        visible: line.modelData
                                        x: 134
                                        height: parent.height
                                        spacing: 18
                                        readonly property var app: Apps.of(line.modelData)
                                        readonly property string title: Apps.title(line.modelData)
                                        readonly property real room: 510 - (loose.visible ? loose.width + 18 : 0)
                                        Serif { id: what; t: root.t; width: Math.min(implicitWidth, words.room); anchors.verticalCenter: parent.verticalCenter; text: Words.title(words.app.name); color: root.c.fg; font.pixelSize: 30 }
                                        Serif {
                                            t: root.t; anchors.verticalCenter: parent.verticalCenter
                                            visible: words.title && words.room - what.width > 60
                                            width: Math.min(implicitWidth, words.room - what.width)
                                            text: words.title
                                            color: line.faint
                                            font { pixelSize: 24; italic: true }
                                        }
                                        Rectangle {
                                            id: loose
                                            visible: line.modelData?.lastIpcObject.floating ?? false
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: leafName.implicitWidth + 16; height: 28
                                            color: "transparent"; border { width: 1; color: line.faint }
                                            Mono { id: leafName; t: root.t; anchors.centerIn: parent; text: "loose leaf"; color: line.faint; font.pixelSize: 16 }
                                        }
                                    }
                                    Dashes {
                                        visible: line.modelData
                                        x: words.x + words.width + 18; y: 38
                                        width: Math.max(0, 728 - x)
                                        pattern: [1, 2]; weight: 2
                                        color: line.on ? root.c.fg : root.c.dots
                                    }
                                    Seal { visible: line.modelData; x: 746; y: 16; width: 30; height: 30; t: root.t; w: line.modelData; ink: root.c.fg; ground: root.c.card; opacity: line.on ? 1 : 0.6 }
                                }
                            }
                        }
                    }
                }
            }

            Dashes { x: 72; y: parent.height - 142; width: 704; color: root.c.muted }
            // A window that is let go here gets a workspace of its own.
            Rectangle {
                readonly property bool aim: root.lands && root.target === Windows.teams.length
                visible: !!root.dragged
                x: 72; y: parent.height - 122
                width: 704; height: 92
                color: aim ? root.t.dark.obi : "transparent"
                Dashes { visible: !parent.aim; width: parent.width; color: root.c.fg }
                Dashes { visible: !parent.aim; y: parent.height; width: parent.width; color: root.c.fg }
                Dashes { visible: !parent.aim; upright: true; width: 1; height: parent.height; color: root.c.fg }
                Dashes { visible: !parent.aim; x: parent.width; upright: true; width: 1; height: parent.height; color: root.c.fg }
                Mono { t: root.t; visible: !parent.aim; x: 28; anchors.verticalCenter: parent.verticalCenter; text: "or drop it here"; color: root.c.muted; font.pixelSize: 16 }
                Serif { t: root.t; anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter } text: (parent.aim ? "let go: new part " : "new part ") + Windows.fresh; color: parent.aim ? root.t.dark.onObi : root.c.fg; font { pixelSize: 34; italic: true } }
            }
            Column {
                visible: !root.dragged
                x: 72; y: parent.height - 122
                spacing: 8
                component Hint: Key { t: root.t; ink: root.c.fg; faint: root.c.muted }
                Row {
                    spacing: 22
                    Row { spacing: 6; Hint { key: "↑" } Hint { key: "↓"; label: root.mouse ? "turn the pages" : "another part" } }
                    Hint { key: "j k l m u i o p"; label: "a chapter" }
                    Hint { visible: !root.mouse; key: "tab"; label: "the next" }
                }
                Row {
                    spacing: 22
                    Hint { key: "mouse"; label: "click opens it, drag moves it" }
                    Hint { visible: !root.mouse; key: "1 … 9"; label: "go to that part" }
                }
            }
        }

        // The page that is pulled out of the book. It shows the picture that is there already.
        Rectangle {
            id: loosePage
            readonly property var view: { root.slots; for (let i = 0; i < views.count; i++) if (views.itemAt(i)?.modelData === root.dragged) return views.itemAt(i).view; return null }
            readonly property size shape: view?.hasContent ? view.sourceSize : Qt.size(16, 10)
            visible: !!root.dragged
            x: hand.at.x - width - 26; y: Math.min(hand.at.y - 60, sheet.height - height - 24)
            width: 300; height: Math.min(260, 298 * shape.height / shape.width) + 46
            rotation: -3
            color: root.c.bg
            border { width: 1; color: root.c.rule }
            Rectangle { z: -1; x: 7; y: 7; width: parent.width; height: parent.height; color: root.t.dark.obi }
            Seal { visible: !loosePage.view?.hasContent; x: (parent.width - width) / 2; y: (parent.height - 46 - height) / 2; width: 84; height: 84; t: root.t; w: root.dragged; ink: root.c.fg; ground: root.c.bg }
            ShaderEffectSource {
                visible: loosePage.view?.hasContent ?? false
                sourceItem: visible ? loosePage.view : null
                height: parent.height - 47; width: Math.min(298, height * loosePage.shape.width / loosePage.shape.height)
                x: (parent.width - width) / 2; y: 1
                textureSize: Qt.size(2 * width, 2 * height)
                mipmap: true
            }
            Rectangle { y: parent.height - 46; width: parent.width; height: 1; color: root.c.rule }
            Seal { x: 10; y: parent.height - 38; width: 30; height: 30; t: root.t; w: root.dragged; ink: root.c.fg; ground: root.c.bg }
            Serif { t: root.t; x: 52; y: parent.height - 35; width: parent.width - 64; text: root.dragged ? Words.title(Apps.of(root.dragged).name) : ""; color: root.c.fg; font.pixelSize: 24 }
        }
    }
}
