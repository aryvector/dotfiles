import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "pages.js" as Pages
import "skin.js" as Skin

// The overview: every workspace is a page and every window a panel on it. hypr/init.lua holds the keys and sends them
// here as "aryshell <verb> <number>". Everything is drawn on a sheet 1440 units high and scaled to the screen.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2200)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real rise: ((screen?.height ?? 1440) / unit - 1440) / 2      // the room above and below on a screen that stands upright

    property int page: 0            // index in Windows.teams of the chosen page
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property int sel: -1            // -1: the page itself, which is empty
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    property var dragged: null      // the panel under the mouse button
    property int target: -1         // the page it hangs over; as many as there are pages: the new one

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front
    readonly property int windows: Windows.teams.reduce((sum, team) => sum + team.windows.length, 0)

    // ---- where the pages and the panels stand
    readonly property int sheets: Windows.teams.length + 1            // and an empty one to drop a panel on
    readonly property int columns: sheets > 12 ? 5 : sheets > 6 ? 4 : 3
    readonly property int rows: Math.max(2, Math.ceil(sheets / columns))
    readonly property real gapX: 60
    readonly property real sheetW: Math.min((wide - 160 - gapX * (columns - 1)) / columns, ((1090 - 34 * (rows - 1)) / rows - 50) * 16 / 9)
    readonly property real sheetH: sheetW * 9 / 16
    readonly property real left: (wide - columns * sheetW - (columns - 1) * gapX) / 2
    function sheetAt(i) { return Qt.point(left + (i % columns) * (sheetW + gapX), 186 + 50 + Math.floor(i / columns) * (sheetH + 50 + Math.min(56, (1090 - rows * (sheetH + 50)) / Math.max(1, rows - 1)))) }
    readonly property var cells: {
        const all = [];
        Windows.teams.forEach((team, page) => {
            const at = sheetAt(page), pad = 12;
            Pages.lay(team.windows, Hyprland.focusedMonitor, sheetW - 2 * pad - 6, sheetH - 2 * pad - 6, 16, 40).forEach(c => all.push({
                w: c.window, page, x: at.x + pad + c.x, y: at.y + pad + c.y, wide: c.w, tall: c.h, shape: c.shape }));
        });
        return all;
    }
    function pageAt(x, y) {
        for (let i = 0; i < sheets; i++) { const p = sheetAt(i); if (x >= p.x - 20 && x <= p.x + sheetW + 20 && y >= p.y - 50 && y <= p.y + sheetH + 20) return i }
        return -1;
    }

    // ---- choosing
    function show(index) {
        page = index;
        space = Windows.teams[index]?.id ?? 0;
        slots = Pages.slots(Windows.teams, index, here);
        sel = Windows.teams[index]?.windows.length ? 0 : -1;
    }
    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        const now = Math.max(0, Windows.current);
        const others = [].concat(...Windows.teams.map(t => t.windows)).filter(w => w !== here).sort((a, b) => Windows.age(a) - Windows.age(b));
        // Nobody else on this page: start with the page used last, so a tap always goes back.
        show(!others.length || others.some(w => Windows.teams[now]?.windows.includes(w))
            ? now : Windows.teams.findIndex(t => t.windows.includes(others[0])));
        open = true;
        dragged = null;
        if (quiet) return;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        hold.restart();
    }
    function step(by) {
        const next = Math.max(0, Math.min(Windows.teams.length - 1, page + by));
        if (next !== page) show(next);
    }
    function go() {
        const w = slots[sel], space = Windows.teams[page];
        if (w) Windows.go(w);
        else if (space && page !== Windows.current) Windows.enter(space);
        leave();
    }
    // By mouse: out of the key mode too.
    function jump(w, at) {
        if (w) { if (!slots.includes(w)) slots = [w]; sel = slots.indexOf(w) } else show(at);
        Hyprland.dispatch('hl.dsp.submap("reset")');
        go();
    }
    function drop(w, i) {
        const team = Windows.teams[i];
        if (i < 0 || team?.windows.includes(w)) return;
        Windows.send(w, team?.to ?? Windows.fresh);
    }

    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = false;
        hold.stop();
        visible = false;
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
            if (verb === "slot") { if (+n < root.slots.length) root.sel = +n }
            else if (verb === "next") root.sel = (root.sel + 1) % Math.max(1, root.slots.length);
            else if (verb === "team") root.step(+n);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
            else if (verb === "panels") Hyprland.refreshToplevels();
        }
    }
    // A window opens, closes or moves while the keys are held: the others keep their letters and the choice stays.
    Connections {
        target: Windows
        function onTeamsChanged() {
            if (!root.open) return;
            // The panel under the mouse button has closed.
            if (hand.held && !Windows.teams.some(t => t.windows.includes(hand.held.w))) { hand.held = root.dragged = null; hand.gone = true; }
            const at = Windows.teams.findIndex(t => t.id === root.space);
            if (at < 0) return root.show(Math.max(0, Windows.current));
            root.page = at;
            const now = Pages.slots(Windows.teams, at, root.here), all = [].concat(...Windows.teams.map(team => team.windows));
            const stay = root.slots.filter(w => all.includes(w)), chosen = root.slots[root.sel];
            // A new one on this page gets a letter, if need be that of a panel on another page.
            const come = now.filter(w => !stay.includes(w)), here = Windows.teams[at].windows, own = come.filter(w => here.includes(w)).length;
            for (let i = stay.length - 1; i >= 0 && stay.length + own > 8; i--) if (!here.includes(stay[i]) && stay[i] !== chosen) stay.splice(i, 1);
            const next = [...stay, ...come].slice(0, 8);
            if (next.length !== root.slots.length || next.some((w, i) => w !== root.slots[i])) {
                root.slots = next;
                if (root.sel >= 0) root.sel = next.length ? Math.max(0, next.indexOf(chosen)) : -1;
            }
        }
    }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog {
            openedAt: root.openedAt
            running: root.visible
            // The panels on the chosen page: address, place and size, and the size of the picture in them.
            state: JSON.stringify(root.slots.map(w => root.cells.find(c => c.w === w)).filter(c => c?.page === root.page).map(c => {
                const wide = Math.min(c.wide - 6, (c.tall - 46) * c.shape);
                return [c.w.address, ...[c.x, root.rise + c.y, c.wide, c.tall, wide, wide / c.shape].map(v => Math.round(v * root.unit))];
            }))
        }
    }

    Item {
        y: root.rise * root.unit
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { y: -root.rise; width: parent.width; height: 1440 + 2 * root.rise; color: root.s.bg }

        Row {
            x: 80; y: 96
            spacing: 26
            Dela { id: heading; s: root.s; font.pixelSize: 54; text: "overview" }
            Mono {
                anchors { baseline: heading.baseline }
                s: root.s
                color: root.s.muted
                text: `${root.windows} ${root.windows === 1 ? "panel" : "panels"} on ${Windows.teams.length} ${Windows.teams.length === 1 ? "page" : "pages"}`
            }
            Mono {
                readonly property var w: root.dragged?.w ?? null
                anchors { baseline: heading.baseline }
                visible: !!w && root.target >= 0
                s: root.s
                color: root.s.accText
                text: w ? `moving ${Apps.of(w).name} to page ${Windows.teams[root.target]?.mark ?? Windows.fresh}` : ""
            }
        }

        Repeater {
            model: root.sheets
            Item {
                id: sheet
                required property int index
                readonly property var team: Windows.teams[index] ?? null
                readonly property int count: team?.windows.length ?? 0
                readonly property bool current: !!team && index === Windows.current
                readonly property bool chosen: !!team && index === root.page
                readonly property bool aim: !!root.dragged && index === root.target && root.dragged.page !== index
                readonly property point at: root.sheetAt(index)
                x: at.x; y: at.y
                width: root.sheetW; height: root.sheetH

                Dela { id: number; y: -48; s: root.s; font.pixelSize: 34; color: sheet.team ? root.s.fg : root.s.muted; text: sheet.team?.mark ?? Windows.fresh }
                Mono { anchors { left: number.right; leftMargin: 14; baseline: number.baseline } s: root.s; font.bold: true; text: sheet.team && sheet.team.name !== sheet.team.mark ? sheet.team.name : "" }
                Rectangle { visible: sheet.current && !sheet.aim; anchors { right: parent.right } y: -42; width: you.implicitWidth + 20; height: 30; color: root.s.acc; Mono { id: you; anchors.centerIn: parent; s: root.s; color: root.s.black; font.bold: true; text: "you are here" } }
                Mono {
                    visible: !sheet.current || sheet.aim
                    anchors.right: parent.right
                    y: -36
                    s: root.s
                    color: sheet.aim ? root.s.accText : root.s.muted
                    font.bold: sheet.aim
                    text: sheet.aim ? "drop here" : !sheet.team ? "new" : !sheet.count ? "empty" : sheet.count === 1 ? "1 panel" : sheet.count + " panels"
                }
                Poly {
                    readonly property bool solid: sheet.count > 0 || sheet.chosen || sheet.aim
                    readonly property real edge: sheet.chosen || sheet.aim ? 3 : 1.5
                    points: [[edge, edge], [parent.width - edge, edge], [parent.width - edge, parent.height - edge], [edge, parent.height - edge]]
                    fill: sheet.aim ? Qt.tint(root.s.bg, Qt.alpha(root.s.acc, 0.12)) : root.s.bg
                    stroke: sheet.aim ? root.s.acc : solid ? root.s.fg : root.s.muted
                    thick: 2 * edge
                    dashed: !solid
                }
                Mono {
                    anchors.centerIn: parent
                    visible: !sheet.count
                    s: root.s
                    color: sheet.aim ? root.s.accText : root.s.muted
                    text: sheet.aim ? "let go: " + Apps.of(root.dragged.w).name + " comes here" : sheet.team ? "empty page" : "new page · drop a panel to make it"
                }
                MouseArea { anchors.fill: parent; enabled: !!sheet.team; onClicked: root.jump(null, sheet.index) }
            }
        }

        // The room that is left in the last row shows the chosen panel close up.
        CloseUp {
            readonly property int free: root.rows * root.columns - root.sheets
            readonly property point at: root.sheetAt(root.sheets)
            visible: free > 0 && root.sel >= 0
            s: root.s
            unit: root.unit
            thumb: visible ? [...root.cells.keys()].map(i => panels.itemAt(i)).find(item => item?.on) ?? null : null
            place: Windows.teams.find(team => team.windows.includes(root.slots[root.sel]))?.mark ?? ""
            x: at.x; y: at.y
            width: free * root.sheetW + (free - 1) * root.gapX
            height: root.sheetH
        }

        // The panels, in one layer over all pages, so that one can be dragged from page to page.
        Repeater {
            id: panels
            model: ScriptModel { values: root.cells.map(cell => cell.w) }
            Thumb {
                id: panel
                required property var modelData
                readonly property var cell: root.cells.find(c => c.w === modelData) ?? null
                readonly property int slot: root.slots.indexOf(modelData)
                s: root.s
                w: modelData
                letter: Pages.LETTERS[slot] ?? ""
                on: slot >= 0 && slot === root.sel
                capture: root.visible
                still: !!root.dragged
                shape: cell?.shape ?? 1
                carried: root.dragged?.w === modelData
                x: (cell?.x ?? 0) + (carried ? hand.dx : 0)
                y: (cell?.y ?? 0) + (carried ? hand.dy : 0)
                width: cell?.wide ?? 0
                height: cell?.tall ?? 0
            }
        }

        MouseArea {
            id: hand
            anchors.fill: parent
            hoverEnabled: true
            property real dx: 0
            property real dy: 0
            property point from
            property var held: null
            property bool gone: false    // it closed; letting go is no click then
            // The first event is the old place of the pointer, from before the screen was there.
            property point entry
            function under(x, y) { return [...root.cells].reverse().find(c => x >= c.x && x <= c.x + c.wide && y >= c.y && y <= c.y + c.tall) ?? null }
            onEntered: entry = Qt.point(mouseX, mouseY)
            onPressed: event => { from = Qt.point(event.x, event.y); held = under(event.x, event.y); gone = false; dx = dy = 0 }
            onPositionChanged: event => {
                if (event.x === entry.x && event.y === entry.y) return;
                if (!pressed) {
                    const i = root.slots.indexOf(under(event.x, event.y)?.w);
                    if (i >= 0) root.sel = i;
                    return;
                }
                if (!held) return;
                dx = event.x - from.x; dy = event.y - from.y;
                if (!root.dragged && Math.hypot(dx, dy) > 12) root.dragged = held;
                if (root.dragged) root.target = root.pageAt(event.x, event.y);
            }
            onReleased: event => {
                const w = held?.w, moved = root.dragged, at = root.target;
                held = null;
                root.dragged = null;
                root.target = -1;
                if (gone) return;
                if (moved) return root.drop(w, at);
                if (w) return root.jump(w);
                const page = root.pageAt(event.x, event.y);
                if (page >= 0 && page < Windows.teams.length) root.jump(null, page);
            }
            onCanceled: { held = null; root.dragged = null; root.target = -1 }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }

        Rectangle { x: 80; y: 1302; width: root.wide - 160; height: 4; color: root.s.fg }
        Row {
            x: 80; y: 1327
            spacing: 40
            component Hint: Row {
                property alias key: cap.text
                property alias label: words.text
                property alias on: cap.on
                spacing: 12
                Key { id: cap; s: root.s; size: 18 }
                Mono { id: words; anchors.verticalCenter: parent.verticalCenter; s: root.s; font.pixelSize: 17 }
            }
            Hint { key: "J K L M · U I O P"; label: "that panel"; on: true }
            Hint { key: "tab"; label: "the next one" }
            Hint { key: "↑ ↓"; label: "another page" }
            Hint { key: "let go of super"; label: "go there" }
            Hint { key: "click"; label: "the same, by mouse" }
            Hint { key: "drag"; label: "move it to another page" }
            Hint { key: "esc"; label: "stay" }
        }

        Bar {
            t: root.t
            y: -root.rise
            width: root.wide
            height: 72
            shown: root.page
            app: "overview"
            title: "every page, every panel"
        }
    }
}
