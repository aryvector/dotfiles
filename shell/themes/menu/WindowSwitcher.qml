import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "ranks.js" as Ranks
import "skin.js" as Skin

// Party select. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>".
// Everything is drawn on a sheet 1440 units high and scaled to the screen.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var night: Skin.of(root.t, false)   // for words on the blue band and on the stage, which are dark in both looks
    readonly property var c: s.now
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2200)   // the window has no size until it is shown
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real rise: ((screen?.height ?? 1440) / unit - 1440) / 2      // the room above and below on a screen that stands upright

    property int team: 0            // index in Windows.teams
    property int space: 0           // its workspace: the index moves when another workspace comes or goes
    property var slots: []          // what J K L M U I O P mean right now
    property int sel: 0
    // From the sizes Hyprland reports, not from the captures: nothing moves when a picture arrives.
    readonly property var layout: Ranks.arrange(slots.map(w => {
        const [w1 = 0, h1 = 648] = w?.lastIpcObject.size ?? [];
        return { w: w1 / unit, h: h1 / unit, pic: w1 > 0 && Apps.of(w).emblem !== "bitwarden" };
    }), wide)
    readonly property var none: ({ x: 0, y: 0, w: 0, h: 0, plate: 0, pw: 0, ph: 0, full: 0 })
    property real entry: 1          // 0 to 1 while band, stage and name come in. The members stand from the first frame
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property real openedAt          // when the screen was asked for, for the frame log
    property var dragged: null      // the window under the mouse button
    property int aim: -1            // the team it hangs over; as many as there are teams: a new one
    readonly property bool lands: !!dragged && aim >= 0 && aim !== team

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-switcher"

    readonly property var here: Windows.front

    function show(index) {
        team = index;
        space = Windows.teams[index]?.id ?? 0;
        slots = Ranks.members(Windows.teams[index]?.windows ?? [], here);
        sel = 0;
        rests = true;
    }

    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        const now = Math.max(0, Windows.current);
        const others = [].concat(...Windows.teams.map(t => t.windows)).filter(w => w !== here).sort((a, b) => Windows.age(a) - Windows.age(b));
        // Nobody else in this team: start with the team used last, so a tap always goes back.
        show(!others.length || others.some(w => Windows.teams[now]?.windows.includes(w))
            ? now : Windows.teams.findIndex(t => t.windows.includes(others[0])));
        open = true;
        if (quiet) return;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        hold.restart();
    }

    function step(by) {
        if (dragged) return;
        const next = Math.max(0, Math.min(Windows.teams.length - 1, team + by));
        if (next === team) return;
        show(next);
        enter.restart();
    }

    function go() {
        const w = slots[sel], space = Windows.teams[team];
        if (w) {
            Windows.go(w);
        } else if (space && team !== Windows.current) {
            Windows.enter(space);
        }
        leave();
    }

    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = false;
        dragged = null;
        hold.stop();
        visible = false;
        enter.stop();
    }

    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer {
        id: hold
        interval: 100
        onTriggered: {
            root.openedAt = Date.now();
            root.visible = true;
            enter.restart();
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openlayer" && event.data === root.WlrLayershell.namespace) return root.rest();
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (!root.open) return;
            if (verb === "slot") { if (+n < root.slots.length) root.sel = +n }
            else if (verb === "next") root.sel = (root.sel + 1) % Math.max(1, root.slots.length);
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
            if (root.dragged && !Windows.teams.some(t => t.windows.includes(root.dragged))) root.dragged = null;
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

    // The mouse starts on the diamond, and goes with it while it rests there. Only once the screen is there, or the
    // pointer would focus the window under it.
    property bool rests: true
    readonly property real hubX: layout.hub?.x ?? 0
    readonly property real hubY: layout.hub?.y ?? 0
    onHubYChanged: rest()
    function rest() {
        if (visible && open && rests && layout.hub)
            Hyprland.dispatch(`hl.dsp.cursor.move({ x = ${Math.round(screen.x + hubX * unit)}, y = ${Math.round(screen.y + (rise + hubY) * unit)} })`);
    }

    // 40 to 130 from the diamond the direction chooses, further away the member under the pointer.
    function point(x, y) {
        const hub = layout.hub, far = hub ? Math.hypot(x - hub.x, y - hub.y) : 999;
        rests = far < 40;
        if (rests) return;
        const angle = far > 130 ? 0 : (Math.atan2(y - hub.y, x - hub.x) * 180 / Math.PI + 360) % 360;
        const i = far > 130 ? over(x, y) : layout.cells.findIndex(c => angle >= c.from && angle <= c.to);
        if (i >= 0) sel = i;
    }
    function teamAt(x, y) {
        const i = list.first + Math.floor((y - list.y) / (148 * list.scale));
        return x < 480 && y >= list.y && i <= Windows.teams.length ? i : -1;
    }
    function drop() {
        const w = dragged, there = lands;
        dragged = null;
        if (there) Windows.send(w, Windows.teams[aim]?.to ?? Windows.fresh);
    }
    function over(x, y) { return layout.cells.findIndex(c => x >= c.x && x <= c.x + c.w && y >= c.y && y <= c.y + c.h + c.plate) }

    NumberAnimation { id: enter; target: root; property: "entry"; from: 0; to: 1; duration: Look.motion === "none" ? 0 : 120; easing.type: Easing.OutQuad }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog {
            openedAt: root.openedAt
            running: root.visible
            state: JSON.stringify(root.layout.cells.map((c, i) => [root.slots[i]?.address, ...[c.x, root.rise + c.y, c.w, c.h, c.pw, c.ph].map(v => Math.round(v * root.unit))]))
        }
    }

    Item {
        y: root.rise * root.unit
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { y: -root.rise; width: parent.width; height: 1440 + 2 * root.rise; color: root.c.bg }

        Slant {
            lean: 0.1405
            x: 64; y: 70
            width: 1000; height: 400
            Display { t: root.s; text: "party"; font.pixelSize: 400; renderType: Text.CurveRendering; color: root.c.ghost }
        }

        // the back rank stands on this
        Slant {
            readonly property var box: root.layout.band ?? root.none
            visible: root.layout.band
            x: box.x + (1 - root.entry) * (root.wide - box.x)
            y: box.y
            width: root.wide
            height: box.h
            Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.deep }
        }

        Text {
            x: 76; y: 392
            text: "// team <font face='Noto Sans CJK JP'><b>編成</b></font> · whole workspace"
            textFormat: Text.StyledText
            color: root.c.muted
            font { family: root.t.fonts.mono; pixelSize: 14; letterSpacing: 1.1 }
        }

        // teams
        Item {
            id: list
            // While a member is carried every team is there, and one more: a new one.
            readonly property int first: root.dragged ? 0 : Math.max(0, Math.min(root.team - 2, Windows.teams.length - 5))
            readonly property int at: root.lands ? root.aim : root.team
            y: 440
            scale: root.dragged ? Math.min(1, 6 / (Windows.teams.length + 1)) : 1
            transformOrigin: Item.TopLeft
            Slant {
                visible: !!root.dragged
                x: -60
                y: 148 * Windows.teams.length
                width: 450; height: 132
                Rectangle { anchors.fill: parent; antialiasing: true; color: "transparent"; border { width: 3; color: root.c.muted } }
            }
            Slant {
                x: -60
                y: 148 * (list.at - list.first)
                width: 450; height: 132
                Behavior on y { enabled: root.visible; NumberAnimation { duration: Look.motion === "none" ? 0 : 90 } }
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc }
            }
            Repeater {
                model: root.dragged ? [...Windows.teams, { mark: String(Windows.fresh), name: "new", windows: [] }] : Windows.teams.slice(list.first, list.first + 5)
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool on: index + list.first === list.at
                    readonly property bool lit: on && root.lands
                    readonly property color ink: on ? root.c.black : modelData.windows.length ? root.c.fg : root.c.muted
                    y: 148 * index
                    Slant {
                        lean: 0.1405
                        x: 76; y: 8
                        width: 90; height: 116
                        Display { t: root.s; text: row.modelData.mark; font.pixelSize: 116; color: row.ink }
                    }
                    Slant {
                        lean: 0.1405
                        x: 172; y: 20
                        width: 210; height: 44
                        Display { t: root.s; text: row.modelData.name; font.pixelSize: 44; color: row.ink; width: 210; elide: Text.ElideRight }
                    }
                    Row {
                        x: 166; y: 78
                        spacing: 4
                        Repeater {
                            model: row.lit ? [] : row.modelData.windows.slice(0, row.modelData.windows.length > 6 ? 5 : 6)   // six fit on the plate
                            Emblem { required property var modelData; t: root.s; w: modelData }
                        }
                        Text {
                            visible: row.lit || !row.modelData.windows.length || row.modelData.windows.length > 6
                            height: 32
                            verticalAlignment: Text.AlignVCenter
                            text: row.lit ? "let go: it moves here" : row.index === Windows.teams.length - list.first ? "drop it here" : row.modelData.windows.length ? "+" + (row.modelData.windows.length - 5) : "empty"
                            color: row.ink
                            font { family: root.t.fonts.mono; pixelSize: 14 }
                        }
                    }
                }
            }
        }
        Column {
            visible: !root.dragged
            x: 76; y: 1220
            spacing: 24
            Chip { t: root.s; key: "↑ ↓"; label: "or wheel: next team" }
            Chip { t: root.s; key: "super 1…9"; label: "go to that team" }
            Chip { t: root.s; key: "drag"; label: "a member to a team, or a new one" }
        }

        // the chosen one, in the room the ranks leave
        Caption {
            readonly property var box: root.layout.caption ?? root.none
            visible: root.layout.caption
            t: root.layout.band ? root.night : root.s
            index: root.sel
            w: root.slots[root.sel] ?? null
            entry: root.entry
            x: box.x; y: box.y
            width: box.w
            room: box.h
        }
        Stage {
            visible: root.layout.stage
            t: root.night
            unit: root.unit
            box: root.layout.stage ?? root.none
            member: visible ? members.itemAt(root.sel) : null
            entry: root.entry
        }

        Repeater {
            id: members
            model: 8
            Member {
                t: root.s
                readonly property bool carried: !!w && w === root.dragged
                cell: root.layout.cells[index] ?? root.none
                w: root.slots[index] ?? null
                // In the hand it is small and hangs below the pointer, so that the team under it can be read.
                x: carried ? hand.mouseX + 20 : cell.x
                y: carried ? hand.mouseY + 40 : cell.y
                z: carried ? 2 : on ? 1 : 0
                scale: carried ? Math.min(1, 260 / width) : 1
                transformOrigin: Item.TopLeft
                Behavior on scale { enabled: Look.motion !== "none"; NumberAnimation { duration: 90 } }
                on: index === root.sel && !!w
                capture: root.visible
            }
        }

        // the diamond, and around it the direction of every member
        Repeater {
            model: root.layout.hub ? root.layout.cells : []
            Shape {
                id: arc
                required property var modelData
                required property int index
                readonly property bool on: index === root.sel
                x: root.hubX; y: root.hubY
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: arc.on ? root.c.acc : root.c.muted
                    strokeWidth: arc.on ? 8 : 4
                    capStyle: ShapePath.FlatCap
                    fillColor: "transparent"
                    PathAngleArc { radiusX: 40; radiusY: 40; startAngle: arc.modelData.from + 4; sweepAngle: arc.modelData.to - arc.modelData.from - 8 }
                }
            }
        }
        Rectangle {
            visible: root.layout.hub
            x: root.hubX - width / 2; y: root.hubY - width / 2
            width: 41; height: 41
            rotation: 45
            antialiasing: true
            color: root.c.bg
            border { width: 4; color: root.c.acc }
        }

        Row {
            x: 560; y: 1384
            spacing: 36
            Chip { t: root.s; key: "J K L M"; label: "front rank"; fill: root.c.acc }
            Chip { t: root.s; visible: root.slots.length > 4; key: "U I O P"; label: "back rank" }
            Chip { t: root.s; visible: root.layout.hub; key: "flick"; label: "the mouse from the diamond toward a member" }
            Chip { t: root.s; key: "release super"; label: "go" }
            Chip { t: root.s; key: "esc"; label: "stay" }
            Chip {
                readonly property int more: (Windows.teams[root.team]?.windows.length ?? 0) - root.slots.length
                visible: more > 0
                t: root.s; key: "+" + more; label: "more in this team, not shown"
            }
        }

        MouseArea {
            id: hand
            anchors.fill: parent
            hoverEnabled: true
            property point from
            property var held: null
            property bool pulled: false     // this press became a drag, so it is no click
            // The first event is the old place of the pointer, from before Hyprland moved it to the diamond.
            property point entry
            onEntered: entry = Qt.point(mouseX, mouseY)
            onPressed: event => {
                const box = root.layout.stage, i = root.over(event.x, event.y);
                from = Qt.point(event.x, event.y);
                pulled = false;
                held = root.slots[i >= 0 ? i : box && event.x > box.x && event.x < box.x + box.w && event.y > box.y && event.y < box.y + box.h ? root.sel : -1] ?? null;
            }
            onPositionChanged: event => {
                if (!pressed) { if (event.x !== entry.x || event.y !== entry.y) root.point(event.x, event.y); return }
                if (held && !pulled && Math.hypot(event.x - from.x, event.y - from.y) > 12) { pulled = true; root.rests = false; root.dragged = held }
                if (root.dragged) root.aim = root.teamAt(event.x, event.y);
            }
            onReleased: if (root.dragged) root.drop()
            onCanceled: root.dragged = null
            onClicked: event => {
                if (pulled) return;
                const row = event.x < 480 ? Math.floor((event.y - 440) / 148) : -1;
                if (row >= 0 && row < 5) return root.step(list.first + row - root.team);
                const i = root.over(event.x, event.y);
                if (i >= 0) root.sel = i;
                Hyprland.dispatch('hl.dsp.submap("reset")');
                root.go();
            }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }

        Bar {
            t: root.s
            y: -root.rise
            width: root.wide
            shown: root.team
            chosen: root.slots[root.sel] ?? null
            app: "party select · " + (root.dragged ? Apps.of(root.dragged).name + (root.lands ? " moves to team " + (Windows.teams[root.aim]?.mark ?? Windows.fresh) : ": drop it on a team") : chosen ? "JKLMUIOP"[root.sel] + " · " + Apps.of(chosen).name : "no windows here")
            title: root.dragged ? "" : Apps.title(chosen)
        }
    }
}
