import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "hair.js" as Red

// The parting: every open window whole and in its own shape, in the order of the workspaces, with the hair behind the
// rows. The red hair lies round the one you land in. hypr/init.lua holds the keys and sends them here as
// "aryshell <verb> <word>"; the letters of the apps come with this theme's hypr.lua. On a sheet 1440 units high.
PanelWindow {
    id: root
    required property var t
    // Ink, day and night.
    readonly property var k: Object.assign({}, t, { c: t.dark })
    readonly property var c: k.c
    readonly property real unit: (screen?.height ?? 1440) / 1440   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property bool home: Themes.now.theme === t.id         // the keys of this theme are there too

    property var order: []          // every window, as it stands on the sheet
    property var lock: null         // the one you land in
    property var from: null         // the one you come from
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    property real entry: 1

    visible: false
    color: c.bg
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front

    function sorted() {
        const at = w => w.lastIpcObject.at ?? [0, 0];
        return [].concat(...Windows.teams.map(team => [...team.windows].sort((a, b) => at(a)[0] - at(b)[0] || at(a)[1] - at(b)[1] || (a.address < b.address ? -1 : 1))));
    }
    // An app has the letter Super opens it with. What has none gets one that is free.
    readonly property var letters: {
        const own = { brave: "b", kitty: "t", dolphin: "e", code: "c", editor: "n", steam: "g", heroic: "h", blender: "r", obs: "o", mpv: "m", bitwarden: "k", claude: "i" };
        const free = [..."jlup"], given = {}, all = {};
        for (const w of order) {
            const app = Apps.of(w), name = app.emblem || app.name;
            if (!(name in given)) given[name] = own[app.emblem] ?? free.shift() ?? "";
            all[w.address] = given[name];
        }
        return all;
    }
    readonly property var used: order.filter(w => w !== from).sort((a, b) => Windows.age(a) - Windows.age(b)).concat(from ? [from] : [])   // last used first, and where you come from last

    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        from = here;
        order = sorted();
        // The window used last on this workspace, or else the one used last anywhere: a tap always goes back.
        lock = used.find(w => w !== from && w.workspace === Hyprland.focusedWorkspace) ?? used[0] ?? null;
        open = true;
        if (quiet) return;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        hold.restart();
    }
    // Left and right the way one reads, up and down to the nearest place in the row there.
    function move(by) { const i = order.indexOf(lock); lock = order[Math.max(0, Math.min(order.length - 1, i + by))] ?? null }
    function climb(by) {
        const i = order.indexOf(lock), row = Math.floor(i / plan.cols) + by;
        if (i >= 0 && row >= 0 && row < plan.rows) lock = order[Math.min(order.length - 1, i + by * plan.cols)];
    }
    // The app with that letter; again for its next window.
    function letter(which) {
        const all = used.filter(w => letters[w.address] === which);
        if (all.length) lock = all[(all.indexOf(lock) + 1) % all.length];
    }
    function go() {
        if (lock) Windows.go(lock);
        leave();
    }
    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = false;
        hold.stop();
        visible = false;
        dragged = null;
        over = -1;
        aim = null;
    }
    // A click: the submap ends here and not with the release of Super.
    function pick() { Hyprland.dispatch('hl.dsp.submap("reset")'); go() }

    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer {
        id: hold
        interval: 100
        onTriggered: {
            root.openedAt = Date.now();
            root.visible = true;
            if (Look.motion === "full") fade.restart();
        }
    }
    NumberAnimation { id: fade; target: root; property: "entry"; from: 0.3; to: 1; duration: 120 }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (!root.open) return;
            if (verb === "slot") root.letter("jklmuiop"[n]);
            else if (verb === "letter") root.letter(n);
            else if (verb === "next") root.lock = root.used[(root.used.indexOf(root.lock) + 1) % Math.max(1, root.used.length)] ?? null;
            else if (verb === "team") root.climb(+n);
            else if (verb === "move") root.move(+n);
            else if (verb === "close") Windows.close(root.lock);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
        }
    }
    // A window opens or closes while the keys are held: the others keep their order.
    Connections {
        target: Windows
        function onTeamsChanged() {
            if (!root.open) return;
            const all = root.sorted(), at = root.order.indexOf(root.lock);
            root.order = [...root.order.filter(w => all.includes(w)), ...all.filter(w => !root.order.includes(w))];
            if (root.from && !all.includes(root.from)) root.from = null;
            if (root.dragged && !all.includes(root.dragged)) { root.dragged = null; root.over = -1; root.aim = null }
            if (!root.lock || !all.includes(root.lock)) root.lock = root.order[Math.min(Math.max(0, at), root.order.length - 1)] ?? null;
            again.restart();
        }
    }
    Timer { id: again; interval: 60; onTriggered: Hyprland.refreshToplevels() }
    Timer { id: anew; interval: 1500 }        // after a drop many have another size: new pictures of all of them
    // After a drop the windows stand in their new order. Hyprland needs a moment until it says where they are.
    Timer {
        id: settle
        property int looks: 0
        interval: 80
        repeat: true
        onRunningChanged: looks = 0
        onTriggered: { Hyprland.refreshToplevels(); if (looks) root.order = root.sorted(); if (++looks > 3 || !root.open) stop() }
    }

    // ---------- where everything stands: rows of cells, a line of words under each
    readonly property var plan: {
        const n = order.length, cols = Math.min(Math.max(1, Math.floor((wide - 96) / 344)), n < 3 ? Math.max(1, n) : n < 7 ? 3 : n < 13 ? 4 : 5), rows = Math.max(1, Math.ceil(n / cols)), seen = Math.min(4, rows);
        const w = Math.min(1188, (wide - 140 - 44 * (cols - 1)) / cols), h = Math.min(w * 0.5625, 1226 / seen - 88);
        const x = (wide - cols * w - 44 * (cols - 1)) / 2, y = 104 + (1226 - seen * (h + 88)) / 2;
        // Above twenty the rows scroll with the chosen one.
        const row = Math.floor(Math.max(0, order.indexOf(lock)) / cols), top = Math.max(0, Math.min(rows - seen, row - 1));
        return { cols, rows, seen, w, h, x, y, top, at: i => Qt.point(x + (i % cols) * (w + 44), y + (Math.floor(i / cols) - top) * (h + 88)) };
    }
    // A window in its cell: whole, never larger than it is, standing on the lower edge.
    function spot(i) {
        const size = order[i]?.lastIpcObject?.size ?? [16, 9], o = plan.at(i);
        const fit = Math.min(plan.w / size[0], plan.h / size[1], 1 / unit), w = size[0] * fit, h = size[1] * fit;
        return Qt.rect(o.x + (plan.w - w) / 2, o.y + plan.h - h, w, h);
    }
    readonly property int chosen: order.indexOf(lock)
    readonly property int spaces: Windows.teams.filter(team => team.windows.length).length

    property var dragged: null
    property int over: -1           // the window under a dragged one
    property var aim: null          // or the workspace: { to, mark }
    readonly property string says: {
        const name = w => Apps.of(w).name.toLowerCase(), to = order[over];
        return aim ? `let go: ${name(dragged)} moves to ${aim.windows ? Windows.called(aim) : "a new workspace"}` : to ? `let go: ${name(dragged)} and ${name(to)} swap places` : "drop it on an eye below to move it, or on a window to swap the two";
    }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog {
            // What check-party.py asks for: address, the room for the picture on the screen and the size of the picture.
            state: JSON.stringify(root.order.slice(0, 8).map((w, i) => {
                const p = root.spot(i);
                return [w.address, ...[p.x, p.y, p.width, p.height, p.width, p.height].map(v => Math.round(v * root.unit))];
            }))
            openedAt: root.openedAt
            running: root.visible
        }
    }

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted }

    Item {
        id: sheet
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        MouseArea {
            anchors.fill: parent
            onClicked: { Hyprland.dispatch('hl.dsp.submap("reset")'); root.leave() }
            onWheel: event => root.move(event.angleDelta.y < 0 ? 1 : -1)
        }

        // ---------- the hair: behind every row, and at the edges where nothing is said
        component Band: Image { source: root.k.dir + "art/curtain.png"; width: root.wide; smooth: true }
        Repeater {
            model: root.plan.seen
            Band {
                required property int index
                readonly property real f: root.plan.h / 350
                y: root.plan.at((index + root.plan.top) * root.plan.cols).y - 46 * f
                height: 440 * f
                mirror: index % 2
            }
        }
        Item { x: parent.width * 0.72; width: parent.width - x; height: 130; clip: true; Band { x: -parent.x; y: -300; height: 440 } }
        Item { y: 1364; width: parent.width * 0.16; height: 76; clip: true; Band { height: 440; y: -36 } }
        Item { x: parent.width * 0.845; y: 1364; width: parent.width - x; height: 76; clip: true; Band { x: -parent.x; height: 440; y: -36 } }

        Row {
            x: 70; y: 40
            spacing: 0
            M { text: "// the parting"; font.pixelSize: 18 }
            Dim {
                readonly property int loose: root.order.filter(w => w.lastIpcObject.floating).length
                font.pixelSize: 18
                color: root.dragged ? root.c.fg : root.c.muted
                text: root.dragged ? " · " + root.says : ` · ${root.order.length} ${root.order.length === 1 ? "window" : "windows"} on ${root.spaces} ${root.spaces === 1 ? "workspace" : "workspaces"}` + (loose && root.wide > 1000 ? ` · ${loose} ${loose === 1 ? "floats" : "float"}` : "") + (root.wide > 1500 ? " · the red hair is around the window you land in" : "")
            }
        }
        Column {
            visible: !root.order.length
            anchors.centerIn: parent
            spacing: 14
            Rectangle { width: none.width + 80; height: 150; color: root.c.bg; Brush { id: none; k: root.k; anchors.centerIn: parent; text: "No window is open."; font.pixelSize: 64 } }
        }

        // ---------- the windows
        Repeater {
            model: ScriptModel { values: root.open || root.visible ? root.order : [] }
            Item {
                id: win
                required property var modelData
                required property int index
                readonly property var w: modelData
                readonly property var app: Apps.of(w)
                readonly property bool on: w === root.lock
                readonly property point cell: root.plan.at(index)
                readonly property rect at: root.spot(index)
                readonly property bool grabbed: root.dragged === w
                visible: Math.floor(index / root.plan.cols) >= root.plan.top && Math.floor(index / root.plan.cols) < root.plan.top + root.plan.seen
                z: grabbed ? 3 : 0

                Rectangle {
                    id: frame
                    // While it is dragged it hangs small over the pointer: what is under that stays in view.
                    readonly property real small: win.grabbed ? Math.min(1, 320 / width, 200 / height) : 1
                    x: win.grabbed ? press.began.x + press.moved.x - (press.began.x - win.at.x) * small : win.at.x
                    y: win.grabbed ? Math.min(press.began.y + press.moved.y - 12, places.y - 8) - height * small : win.at.y
                    scale: small
                    transformOrigin: Item.TopLeft
                    width: win.at.width; height: win.at.height
                    color: root.c.bg
                    WindowView {
                        id: view
                        w: win.w
                        capture: root.visible
                        every: root.dragged ? 0 : win.on ? 33 : anew.running ? 400 : 0
                        anchors.fill: parent
                        opacity: root.entry
                    }
                    Emblem { visible: !view.hasContent; k: root.k; w: win.w; anchors.centerIn: parent; width: Math.min(110, parent.height * 0.5, parent.width * 0.5); height: width }
                    Rectangle { anchors { fill: parent; margins: -1 } color: "transparent"; border { width: win.grabbed ? 2 / frame.small : root.over === win.index ? 4 : 1; color: win.grabbed ? root.c.fg : root.over === win.index ? root.c.deep : root.c.line } }
                }
                MouseArea {
                    id: press
                    property point began
                    property point moved
                    property point entered
                    x: win.at.x; y: win.at.y
                    width: win.at.width; height: win.at.height
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    // The sheet opens under a pointer that rests: only one that moves chooses.
                    onEntered: entered = mapToItem(sheet, mouseX, mouseY)
                    onPressed: event => { began = mapToItem(sheet, event.x, event.y); moved = Qt.point(0, 0) }
                    onPositionChanged: event => {
                        const p = mapToItem(sheet, event.x, event.y);
                        if (pressedButtons & Qt.LeftButton) {
                            moved = Qt.point(p.x - began.x, p.y - began.y);
                            if (!root.dragged && Math.hypot(moved.x, moved.y) > 12) root.dragged = root.lock = win.w;
                            root.aim = root.dragged ? places.under(p.x, p.y) : null;
                            root.over = root.dragged && !root.aim ? root.order.findIndex((w, i) => { const r = root.spot(i); return w !== win.w && p.x > r.x && p.x < r.x + r.width && p.y > r.y && p.y < r.y + r.height }) : -1;
                        } else if (Math.hypot(p.x - entered.x, p.y - entered.y) > 6) root.lock = win.w;
                    }
                    onReleased: event => {
                        if (!root.open) return;
                        const drag = root.dragged, to = root.order[root.over], aim = root.aim;
                        root.dragged = null; root.over = -1; root.aim = null;
                        if (event.button === Qt.MiddleButton) return Windows.close(win.w);
                        if (!drag) { root.lock = win.w; return root.pick() }
                        if (aim) Windows.send(win.w, aim.to); else if (to) root.swap(win.w, to);
                        if (aim || to) { settle.restart(); anew.restart() }
                    }
                    onCanceled: { root.dragged = null; root.over = -1; root.aim = null }
                    onWheel: event => root.move(event.angleDelta.y < 0 ? 1 : -1)
                }

                Item {
                    x: win.cell.x; y: win.cell.y + root.plan.h + 9
                    width: root.plan.w; height: 34
                    Row {
                        height: 34
                        spacing: 10
                        Emblem { k: root.k; w: win.w; width: 30; height: 30; anchors.verticalCenter: parent.verticalCenter }
                        Key { id: key; visible: text && root.home; k: root.k; text: root.letters[win.w.address] ?? ""; on: win.on; anchors.verticalCenter: parent.verticalCenter }
                        M { id: name; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, where.x - x - 14); text: win.app.name.toLowerCase(); font.bold: win.on }
                    }
                    // The title has a line of its own: with twelve windows there is no room beside the name.
                    Dim { y: 34; width: Math.min(implicitWidth, parent.width); text: Apps.title(win.w); color: win.on ? root.c.fg : root.c.muted; Rectangle { z: -1; anchors { fill: parent; margins: -3 } color: root.c.bg } }
                    Dim {
                        id: where
                        readonly property var o: win.w.lastIpcObject
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: Windows.called(Windows.idOf(win.w.workspace), root.plan.w < 460) + " · " + (win.w === root.from ? "you are here" : o.fullscreen ? "fullscreen" : o.floating ? "floats" : "tiled")
                    }
                }
            }
        }

        // ---------- the one red hair, from the top edge down between the cells and once round the window
        Hair {
            visible: root.chosen >= 0 && !root.dragged
            anchors.fill: parent
            path: {
                if (root.chosen < 0) return [];
                const r = root.spot(root.chosen);
                return Red.loop(r.x - 11, r.y - 11, r.x + r.width + 11, r.y + r.height + 11, 3, 11, [root.chosen < root.plan.cols ? r.x - 19 : root.plan.at(root.chosen).x - 22, -10]);
            }
        }

        // ---------- while a window is dragged: an eye for every workspace, and a shut one for a new one
        Row {
            id: places
            readonly property var all: [...Windows.teams, { id: 0, to: String(Windows.fresh), mark: String(Windows.fresh) }]
            readonly property int home: Windows.idOf(root.dragged?.workspace)
            readonly property real side: Math.min(290, (parent.width - 140) / all.length - spacing)
            function under(x, y) { const i = Math.floor((x - places.x) / (side + spacing)); return y < places.y - 10 || !all[i] || all[i].id === home ? null : all[i] }
            visible: !!root.dragged
            anchors.horizontalCenter: parent.horizontalCenter
            y: 1334
            spacing: 14
            Repeater {
                model: root.dragged ? places.all : []
                Rectangle {
                    id: place
                    required property var modelData
                    readonly property bool aimed: root.aim?.to === modelData.to
                    readonly property bool mine: modelData.id === places.home
                    readonly property int count: modelData.windows?.length ?? 0
                    width: places.side; height: 92
                    color: aimed ? root.c.ghost : root.c.bg
                    border { width: aimed ? 4 : 1; color: aimed ? root.c.deep : root.c.muted }
                    opacity: mine ? 0.5 : 1
                    Image { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 68; height: 40; sourceSize: Qt.size(68, 40); source: root.k.dir + `art/bar-${place.aimed ? "here" : place.count ? "open" : "shut"}.svg` }
                    Brush { id: mark; k: root.k; x: 104; anchors.verticalCenter: parent.verticalCenter; text: place.modelData.mark; font.pixelSize: 46 }
                    Column {
                        anchors { left: mark.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
                        width: parent.width - x - 10
                        M { width: parent.width; text: !place.modelData.name ? "new" : Windows.called(place.modelData).replace(/^\d+ /, "").replace(/^\d+$/, "workspace"); font.bold: true }
                        Dim { width: parent.width; color: place.aimed ? root.c.fg : root.c.muted; text: place.aimed ? "let go" : place.mine ? "it is here" : !place.modelData.name ? "workspace" : !place.count ? "empty" : place.count === 1 ? "1 window" : place.count + " windows" }
                    }
                }
            }
        }

        // ---------- the keys
        Row {
            visible: !root.dragged && width < root.wide
            y: 1352
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 22
            Repeater {
                // The arrows to the sides, the letters and q come with this theme's hypr.lua.
                model: root.home ? [["arrows", "move"], ["letter", "that app"], ["tab", "the one before"], ["1–9", "that workspace"], ["q", "close it"], ["esc", "stay"]]
                    : [["↑ ↓", "move"], ["tab", "the one before"], ["1–9", "that workspace"], ["esc", "stay"]]
                Row {
                    id: hint
                    required property var modelData
                    spacing: 10
                    Key { k: root.k; text: hint.modelData[0] }
                    M { anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[1]; font.pixelSize: 16 }
                }
            }
        }
        Dim { visible: !root.dragged && implicitWidth < root.wide; y: 1392; anchors.horizontalCenter: parent.horizontalCenter; text: "mouse: point to choose · click to go in · middle click closes · drag a window: onto another to swap the two, or down to a workspace" }
    }

    // On one workspace two tiled windows change places. On two, each goes where the other was.
    function swap(a, b) {
        if (a.workspace === b.workspace) return Hyprland.dispatch(`hl.dsp.window.swap({ window = "address:0x${a.address}", target = "address:0x${b.address}" })`);
        const space = w => Windows.teams.find(team => team.id === Windows.idOf(w.workspace)).to, one = space(a), two = space(b);
        for (const [w, to] of [[a, two], [b, one]]) Windows.send(w, to);
    }
}
