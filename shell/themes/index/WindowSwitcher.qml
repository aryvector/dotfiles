import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "pages.js" as Pages
import "skin.js" as Skin
import "words.js" as Words

// Hop letters: every window has a letter. On the workspace you are on it lies over the window itself, which stays where it is and is only
// dimmed; another one that is looked at has its windows on the stage. The others are miniatures on the shelf. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>".
// Everything is drawn on a sheet 1440 units high and scaled to the screen.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real rise: ((screen?.height ?? 1440) / unit - 1440) / 2      // the room above and below on a screen that stands upright

    property int page: 0            // index in Windows.teams of the workspace on the stage
    property int space: 0           // its id: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property int sel: -1            // -1: the workspace itself, which is empty
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    property var dragged: null      // the window in the hand
    property point hand             // where the pointer is on the sheet then
    property int aim: -1            // the workspace that takes it when it is dropped now; as many as there are: a new one
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front
    readonly property var chosen: slots[sel] ?? null

    // ---- the letters over the real windows. Not while a special workspace lies over them.
    readonly property bool near: rise < 1 && page === Windows.current && !!Windows.teams[page]?.windows.length
        && !(Windows.special[Hyprland.focusedMonitor?.name] ?? Hyprland.focusedMonitor?.lastIpcObject.specialWorkspace?.name)
    readonly property real strip: Themes.sourceOf("Desktop", Themes.now) === "index" ? 35 : 0      // Desktop.qml draws it over a tiled window

    // ---- the stage: as wide as the screen is at that height, and the entry of the chosen window beside it
    readonly property real tall: 1000
    readonly property real broad: Math.min(wide - 560, 1850)
    readonly property var cells: near ? Pages.stand(Windows.teams[page].windows, Hyprland.focusedMonitor, unit, wide, 1090, strip, Windows.age) : Pages.lay(Windows.teams[page]?.windows ?? [], Hyprland.focusedMonitor, broad, tall, 24, unit)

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
        still = null;
        if (quiet) return;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        hold.restart();
    }
    function step(by) {
        if (dragged) return;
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
    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = false;
        dragged = null;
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
            if (root.dragged && !Windows.teams.some(t => t.windows.includes(root.dragged))) root.dragged = null;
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
            // The windows on the stage: address, place and size, and the size of the picture in them.
            state: JSON.stringify(root.slots.map(w => root.cells.find(c => c.window === w)).filter(c => c).map(c =>
                [c.window.address, ...[stage.x + c.x, root.rise + stage.y + c.y, c.w, c.h, c.w, c.h].map(v => Math.round(v * root.unit))]))
        }
    }

    function pull(w, at) {
        dragged = w;
        hand = at;
        const i = at.y > shelf.y ? shelf.at(at.x) : -1;
        aim = Windows.teams[i]?.windows.includes(w) ? -1 : i;
    }
    function drop() {
        if (dragged && aim >= 0) Windows.send(dragged, Windows.teams[aim]?.to ?? Windows.fresh);
        dragged = null;
    }
    onDraggedChanged: if (!dragged) aim = -1
    function moved(w, area, event) {
        const at = area.mapToItem(null, event.x, event.y), i = slots.indexOf(w);
        if (still && (at.x !== still.x || at.y !== still.y)) { if (i >= 0) sel = i }
        else still = still ?? at;
    }

    Item {
        id: sheet_
        y: root.rise * root.unit
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { y: -root.rise; width: parent.width; height: 1440 + 2 * root.rise; color: root.s.bg; opacity: !root.near ? 1 : root.s.light ? 0.8 : 0.65 }
        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: root.moved(null, this, Qt.point(mouseX, mouseY)); onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1) }

        Item {
            id: stage
            x: root.near ? 0 : 24; y: root.near ? 0 : 72
            width: root.near ? root.wide : root.broad; height: root.near ? 1090 : root.tall
            z: root.dragged && root.cells.some(c => c.window === root.dragged) ? 1 : 0
            Repeater {
                model: ScriptModel { values: root.cells.map(cell => cell.window) }
                Shot {
                    required property var modelData
                    readonly property var cell: root.cells.find(c => c.window === modelData) ?? null
                    readonly property int slot: root.slots.indexOf(modelData)
                    s: root.s
                    w: modelData
                    over: root.near ? letters : null
                    spot: cell
                    letter: Words.LETTERS[slot] ?? ""
                    on: slot >= 0 && slot === root.sel
                    capture: root.visible
                    x: cell?.x ?? 0; y: cell?.y ?? 0
                    width: cell?.w ?? 0; height: cell?.h ?? 0
                    sheet: sheet_
                    carried: modelData === root.dragged
                    hand: root.hand
                    onPulled: at => root.pull(modelData, at)
                    onDropped: root.drop()
                    onLost: root.dragged = null
                    onPressed: root.jump(modelData)
                    onMoved: (area, event) => root.moved(modelData, area, event)
                }
            }
            Item { id: letters; anchors.fill: parent; z: 2 }
            Item {
                anchors.fill: parent
                visible: !root.cells.length
                Dash { width: parent.width; ink: root.s.muted }
                Dash { y: parent.height; width: parent.width; ink: root.s.muted }
                Serif { anchors.centerIn: parent; s: root.s; color: root.s.muted; font.pixelSize: 44; text: "nothing is open here." }
            }
        }

        // ---- the entry of the chosen one
        Column {
            id: entry
            visible: !root.near
            readonly property var w: root.chosen
            readonly property var app: Apps.of(w)
            readonly property var team: Windows.teams.find(team => team.windows.includes(w)) ?? Windows.teams[root.page] ?? null
            x: 24 + root.broad + 40; y: 72
            width: root.wide - 24 - x
            Section { width: parent.width; s: root.s; title: "you go to"; count: entry.w ? Words.LETTERS[root.sel] : "" }
            Item { width: 1; height: 26 }
            Tile { visible: !!entry.w; width: 96; height: 96; s: root.s; w: entry.w; on: true }
            Serif {
                width: parent.width
                topPadding: 20
                s: root.s
                font.pixelSize: 44
                wrapMode: Text.Wrap
                maximumLineCount: 4
                text: entry.w ? Words.crumbs(entry.app, entry.w.title).pop() : `the empty workspace ${entry.team?.mark ?? ""}.`
            }
            Crumbs { visible: !!entry.w; topPadding: 8; s: root.s; size: 16; most: parent.width; parts: entry.w ? Words.crumbs(entry.app, entry.w.title).slice(0, -1).concat([""]) : [] }
            Item { width: 1; height: 26 }
            Repeater {
                model: [["workspace", entry.team ? Windows.called(entry.team) : ""], ["size", entry.w?.lastIpcObject.size ? entry.w.lastIpcObject.size.join(" × ") : ""],
                    ["stands", !entry.w ? "" : entry.w.lastIpcObject.fullscreen ? "over the whole screen" : entry.w.lastIpcObject.floating ? "floating" : "tiled"],
                    ["now", !entry.w ? "" : entry.w === root.here ? "in front" : entry.team === Windows.teams[Windows.current] ? "on this workspace" : "elsewhere"]].filter(row => row[1])
                Item {
                    id: row
                    required property var modelData
                    width: entry.width; height: 44
                    Mono { height: 43; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: row.modelData[0] }
                    Mono { anchors.right: parent.right; height: 43; verticalAlignment: Text.AlignVCenter; s: root.s; text: row.modelData[1] }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                }
            }
        }
        Column {
            visible: !root.near
            x: entry.x; y: 1072 - height
            width: entry.width
            spacing: 10
            Section { width: parent.width; s: root.s; title: "keys" }
            Repeater {
                model: [[["j k l m", "u i o p"], "that window"], [["tab"], "the next one"], [["↑", "↓"], "another workspace"], [["drag"], "a window to a workspace, or a new one"], [["esc"], "stay"]]
                Row {
                    id: hint
                    required property var modelData
                    spacing: 8
                    Repeater { model: hint.modelData[0]; Key { required property string modelData; s: root.s; text: modelData } }
                    Mono { height: 24; leftPadding: 6; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: hint.modelData[1] }
                }
            }
            Mono { s: root.s; color: root.s.accText; font.pixelSize: 16; text: "let go of super to go there" }
        }

        // ---- the shelf
        Rectangle { y: 1090; width: parent.width; height: 294; color: root.s.bg }
        Rectangle { y: 1090; width: parent.width; height: 2; color: root.s.fg }
        Shelf {
            id: shelf
            y: 1090
            sheet: sheet_
            dragged: root.dragged
            hand: root.hand
            aim: root.aim
            onPulled: (w, at) => root.pull(w, at)
            onDropped: root.drop()
            onLost: root.dragged = null
            width: parent.width; height: 294
            s: root.s
            skip: root.page
            near: root.near
            slots: root.slots
            sel: root.sel
            capture: root.visible
            hint: !root.dragged ? root.near ? "press the letter, let go of super → you are there  ·  tab → the next one  ·  ↑ ↓ → another workspace  ·  drag → move it  ·  esc → stay" : "press a letter to go there" : root.aim < 0 ? "drop it on a workspace here" : `${Apps.of(root.dragged).name.toLowerCase()} moves to ${Windows.teams[root.aim] ? Windows.called(Windows.teams[root.aim]) : "a new workspace"}`
            onPicked: w => root.jump(w)
            onEntered: index => root.jump(null, index)
            onMoved: (w, area, event) => root.moved(w, area, event)
        }
        Dock { y: 1384 + root.rise; width: parent.width; height: 56; s: root.s }
        Bar { t: root.t; y: -root.rise; width: parent.width; height: 52; shown: root.page; way: ["hop"] }
    }
}
