import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The dock, large. Every app is a sticker with a letter on it, and the windows of the chosen one fan out above it like cards:
// live and whole, the chosen card upright in front. hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>", hypr.lua the
// letters of the apps. A sticker has the letter it has in the dock; one without takes the first of J K L M U I O P that is free. The same letter again or Up and Down the next window of it, Tab every window by the
// time it was last used. After the line in the dock the apps that are not open: a click starts one. A click on a stack in the dock opens it for the mouse, "aryshell stickers <address>".
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property var letters: {
        const own = Words.letters(Binds.list), found = stickers.map(s => own[s.key] ?? ""), free = [..."jklmuiop"].filter(l => !found.includes(l));
        return found.map(l => l || (free.shift() ?? ""));
    }

    property var stickers: []       // Words.stickers, made when it opens. Only a window that closes changes it.
    property int one: 0             // the sticker
    property var picked: ({})       // key of a sticker: which of its windows
    property var closed: []         // the apps of the dock without a window
    property var recent: []         // every window, last used first, the one in front at the end
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property bool mouse: false      // opened with the mouse: it stays until a choice is made, and takes the keys
    property var rest: null         // where the mouse was last
    property var dragged: null      // the window whose card is under the mouse button
    property point hand             // where the mouse is then
    property int aim: -1            // the workspace it hangs over; as many as there are: a new one
    readonly property bool lands: !!dragged && aim >= 0 && Windows.teams[aim]?.id !== Windows.idOf(dragged.workspace)
    property real openedAt          // when the screen was asked for, for the frame log
    readonly property var sticker: stickers[one] ?? null
    readonly property int card: Math.min(picked[sticker?.key] ?? Words.middle(sticker?.windows.length ?? 1), (sticker?.windows.length ?? 1) - 1)
    readonly property var chosen: sticker?.windows[card] ?? null
    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front

    // The bar of this theme stays readable above it. Another theme's keeps the edge it has.
    readonly property var barShape: Themes.of(Themes.sourceOf("Bar", Themes.now)).bar ?? ({})
    readonly property bool ownDock: Themes.sourceOf("Bar", Themes.now) === "sticker"
    readonly property real barSize: barShape.zone ?? barShape.size ?? 56

    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    margins {
        top: (barShape.edge ?? "top") === "top" ? barSize * unit : 0; bottom: barShape.edge === "bottom" ? barSize * unit : 0
        left: barShape.edge === "left" ? barSize * unit : 0; right: barShape.edge === "right" ? barSize * unit : 0
    }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: mouse ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "aryshell-switcher"

    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        const all = Hyprland.toplevels.values.filter(w => w.workspace), now = root.here, back = (a, b) => (a === now) - (b === now) || Windows.age(a) - Windows.age(b);
        stickers = Words.stickers(all, Apps.of, Windows.age).map(s => ({ key: s.key, app: s.app, windows: Words.turn(s.windows.sort(back)) }));
        closed = Words.closed(stickers, Command.apps, () => true);
        recent = all.sort(back);
        picked = {};
        mouse = false;
        // The window used before this one, so a tap always goes back.
        point(recent[0]);
        open = true;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        if (!quiet) show.restart();
    }
    function point(w) {
        const i = stickers.findIndex(s => s.windows.includes(w));
        if (i >= 0) pick(i, stickers[i].windows.indexOf(w)); else one = 0;
    }
    function pick(sticker, card) {
        one = sticker;
        if (stickers[sticker] && card !== undefined) picked = Object.assign({}, picked, { [stickers[sticker].key]: card });
    }
    // The letter of the sticker that is chosen already: its next window.
    function letter(n) {
        if (n < 0 || n >= stickers.length || dragged) return;
        if (n === one) pick(n, (card + 1) % stickers[n].windows.length); else one = n;
    }
    // Up and Down: through the fan and on to the next sticker.
    function step(by) {
        if (!sticker || dragged) return;
        const to = card + by;
        if (to >= 0 && to < sticker.windows.length) return pick(one, to);
        const next = (one + by + stickers.length) % stickers.length;
        pick(next, by > 0 ? 0 : stickers[next].windows.length - 1);
    }
    function next() { if (!dragged) point(recent[(recent.indexOf(chosen) + 1) % recent.length]) }
    function drop() {
        const w = dragged, there = lands;
        dragged = null;
        rest = { x: hand.x * unit, y: hand.y * unit, free: false };     // the mouse lies on the dock now, and chooses nothing there yet
        if (there) Windows.send(w, Windows.teams[aim]?.to ?? Windows.fresh);
    }
    function go() {
        if (chosen) Windows.go(chosen);
        leave();
    }

    function begin(entry) { Hyprland.dispatch('hl.dsp.submap("reset")'); leave(); Command.run(entry) }

    // Whether the hand moved the mouse here, and not what is under it: 8 pixels for the first time, then every one.
    function moved(area, event) {
        const at = area.mapToItem(null, event.x, event.y);
        if (!rest) { rest = { x: at.x, y: at.y, free: false }; return false }
        if (!rest.free && Math.hypot(at.x - rest.x, at.y - rest.y) < 8) return false;
        const other = !rest.free || at.x !== rest.x || at.y !== rest.y;
        rest = { x: at.x, y: at.y, free: true };
        return other;
    }

    // Two cards that lean over each other could take turns under a mouse that hardly moves.
    property var chose: null        // where the mouse chose a card last
    function far(area, event) {
        const at = area.mapToItem(null, event.x, event.y);
        if (chose && Math.hypot(at.x - chose.x, at.y - chose.y) < 30) return false;
        chose = at;
        return true;
    }

    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        if (mouse) Hyprland.dispatch('hl.dsp.event("aryshell leave")');   // with the keys hypr/init.lua says it
        open = mouse = false;
        dragged = null;
        show.stop();
        visible = false;
        enter.stop();
    }
    function appear() {
        rest = chose = null;
        openedAt = Date.now();
        visible = true;
        if (Look.motion !== "none") enter.restart();
    }

    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer { id: show; interval: 100; onTriggered: root.appear() }
    NumberAnimation { id: enter; target: fan; property: "rise"; from: 90; to: 0; duration: 130; easing.type: Easing.OutBack }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "movewindowv2" && root.open) return Hyprland.refreshToplevels();     // it may have another size there
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (verb === "stickers" && !root.open && !Busy.on) {
                root.start(true);
                root.point(root.recent.find(w => "0x" + w.address === n));
                root.mouse = true;
                return root.appear();
            }
            if (!root.open) return;
            if (verb === "slot") { const at = root.letters.indexOf("jklmuiop"[n]); root.letter(at < 0 ? +n : at) }
            else if (verb === "letter") root.letter(root.letters.indexOf(n));
            else if (verb === "next") root.next();
            else if (verb === "team") root.step(+n);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
        }
    }
    Connections { target: Busy; function onOnChanged() { if (Busy.on && root.mouse) root.leave() } }
    Connections {
        target: Hyprland.toplevels
        function onObjectRemovedPost(gone) {
            if (!root.open) return;
            if (root.dragged === gone) root.dragged = null;
            const chosen = root.chosen === gone ? null : root.chosen, key = root.sticker?.key;
            root.recent = root.recent.filter(w => w !== gone);
            root.stickers = root.stickers.map(s => ({ key: s.key, app: s.app, windows: s.windows.filter(w => w !== gone) })).filter(s => s.windows.length);
            const same = root.stickers.findIndex(s => s.key === key);
            if (chosen) root.point(chosen); else if (same >= 0) root.pick(same, 0); else root.point(root.recent[0]);
        }
    }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog { openedAt: root.openedAt; running: root.visible }
    }

    Item {
        id: sheet
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            const n = event.text ? root.letters.indexOf(event.text.toLowerCase()) : -1;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.go();
            else if (event.key === Qt.Key_Tab) root.next();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) root.step(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) root.step(-1);
            else if (n >= 0) root.letter(n);
        }

        Rectangle { anchors.fill: parent; color: root.c.veil }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: event => root.moved(this, event)
            // Beside the cards: with the keys held it opens what is chosen, with the mouse alone it closes.
            onClicked: { if (root.mouse) return root.leave(); Hyprland.dispatch('hl.dsp.submap("reset")'); root.go() }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }

        // ---- the fan
        Item {
            id: fan
            property real rise: 0
            readonly property var windows: root.visible ? root.sticker?.windows ?? [] : []
            readonly property int many: windows.length
            // Four or fewer leave room for the card that says how it works. Seven still read as a fan; more stand in rows.
            readonly property bool alone: many > 4 || sheet.width < 2300
            readonly property bool fans: Words.fans(many)
            readonly property real roof: 70
            readonly property real room: dock.y - 64 - roof
            readonly property real wide: sheet.width - 80 - (alone ? 0 : 1120)
            readonly property real middle: dock.x + 34 + (root.one + 0.5) * dock.each + root.one * 30
            // The size of each window: what Hyprland names, until its own picture is there.
            readonly property var shapes: windows.map(w => w.lastIpcObject.size ?? [1600, 900])
            // In rows every card gets about the same area, however large its window is.
            readonly property var even: shapes.map(([w, h]) => 700 / Math.sqrt(w * h))
            readonly property var plan: Words.rows(shapes.map(([w, h], i) => [w * even[i], h * even[i]]), wide - 40, room - 90, 34, 48, 1 / root.unit)
            // A hand of cards: every card keeps its place from left to right, so that nothing runs away from the mouse. The
            // chosen one stands up in front, and the others lean away from it on an arc, the further the lower.
            readonly property var hand: {
                const many = shapes.length, sizes = shapes.map(([w, h]) => many > 1 ? Math.min(412 / w, 380 / h, Math.sqrt(97000 / (w * h)), 1 / root.unit) : Math.min(620 / w, 446 / h, 1 / root.unit));
                const at = [0];
                for (let i = 1; i < many; i++) at.push(at[i - 1] + 0.43 * (shapes[i - 1][0] * sizes[i - 1] + shapes[i][0] * sizes[i]));
                const span = at[many - 1] ?? 0, tight = Math.min(1, (wide - 520) / (span || 1)), half = 260 + span * tight / 2;
                const heart = Math.max(40 + half, Math.min(40 + wide - half, middle));
                return at.map((x, i) => ({ x: heart + (x - span / 2) * tight, scale: sizes[i] }));
            }
            function lean(steps) {
                const tilt = Math.sign(steps) * Math.min(28, 14 + 7 * Math.abs(steps));
                return { tilt, low: steps ? 1008 * (1 - Math.cos(tilt * Math.PI / 180)) : -46 };
            }
            readonly property var places: {     // the middle of each card
                if (fans) return hand.map(({ x, scale }, i) => {
                    const { tilt, low } = lean(i - root.card);
                    return { x, y: 622 + low, tilt, scale };
                });
                const all = [], lines = plan.rows, s = plan.scale;
                const highs = lines.map(line => Math.max(...line.map(i => shapes[i][1] * even[i])) * s + 52), high = highs.reduce((a, b) => a + b, 0) + 34 * (lines.length - 1);
                let y = roof + Math.max(10, (room - high) / 2);
                for (const [n, line] of lines.entries()) {
                    const w = line.reduce((sum, i) => sum + shapes[i][0] * even[i] * s, 0) + 34 * (line.length - 1);
                    let x = Math.max(60, Math.min(20 + wide - w, middle - w / 2));
                    for (const [k, i] of line.entries()) {
                        const [wide, tall] = shapes[i].map(v => v * even[i] * s);
                        all[i] = { x: x + wide / 2, y: y + highs[n] - tall / 2 - 26, tilt: i === root.card ? 0 : k % 2 ? 1.6 : -1.6, scale: even[i] * s };
                        x += wide + 34;
                    }
                    y += highs[n] + 34;
                }
                return all;
            }
            y: rise
            z: root.dragged ? 1 : 0
            Repeater {
                model: ScriptModel { values: fan.windows }
                Item {
                    id: leaf
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.card
                    readonly property var place: fan.places[index] ?? { x: 0, y: 0, tilt: 0, scale: 0.1 }
                    readonly property var shape: fan.shapes[index] ?? [16, 9]
                    readonly property bool private_: Apps.of(modelData).emblem === "bitwarden"
                    readonly property bool carried: modelData === root.dragged
                    // In the hand the cards on the right show their right end: there the name stands at that side. `seen` is what is not covered.
                    readonly property bool mirrored: fan.fans && index > root.card
                    readonly property real seen: {
                        const by = mirrored ? -1 : 1, near = fan.places[index + by], w = i => (fan.shapes[i]?.[0] ?? 16) * (fan.places[i]?.scale ?? 0.1) + 8;
                        return on || !fan.fans || carried || !near ? width : Math.max(90, Math.min(width, by * (near.x - by * w(index + by) / 2 - place.x) + width / 2 - (Math.abs(index - root.card) > 1 ? 0 : 24)));
                    }
                    readonly property color frame: on ? root.t.dark.acc : root.c.edge
                    // In the hand it is small and hangs above the pointer, so that the workspace under it can be read.
                    x: (carried ? root.hand.x : place.x) - width / 2
                    y: (carried ? root.hand.y - height * scale / 2 - 90 - fan.y : place.y) - height / 2
                    z: carried ? 100 : 50 - Math.abs(index - root.card)
                    rotation: carried ? 0 : place.tilt
                    scale: carried ? Math.min(1, 300 / width) : 1
                    component Glide: NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                    readonly property bool glides: Look.motion !== "none" && !carried
                    Behavior on scale { enabled: Look.motion !== "none"; NumberAnimation { duration: 90 } }
                    Behavior on rotation { enabled: leaf.glides; Glide {} }
                    Behavior on x { enabled: leaf.glides; Glide {} }
                    Behavior on y { enabled: leaf.glides; Glide {} }
                    width: shape[0] * place.scale + 8
                    height: shape[1] * place.scale + 52
                    Rectangle { x: leaf.on ? 12 : 10; y: x; width: parent.width; height: parent.height; radius: 18; bottomLeftRadius: 12; bottomRightRadius: 12; antialiasing: true; color: leaf.on ? root.t.dark.acc : root.t.dark.ink }
                    Rectangle { anchors { fill: parent; margins: 1 } radius: 17; bottomLeftRadius: 11; bottomRightRadius: 11; antialiasing: true; color: root.c.card }
                    Row {
                        x: leaf.mirrored ? leaf.width - width - 14 : 14; y: 3; height: 43
                        layoutDirection: leaf.mirrored ? Qt.RightToLeft : Qt.LeftToRight
                        spacing: 10
                        Sticker { id: mark; anchors.verticalCenter: parent.verticalCenter; width: 30; height: 30; t: root.t; app: root.sticker?.app ?? ({ emblem: "", name: " " }) }
                        Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, Math.min(implicitWidth, leaf.seen - 68 - (place_.visible ? place_.width + 12 : 0))); text: leaf.modelData.title || root.sticker?.app.name; color: root.c.fg; font { pixelSize: 15; bold: true } }
                    }
                    Mono {
                        id: place_
                        // Only where the name has room beside it.
                        visible: leaf.seen > 420
                        t: root.t
                        anchors { right: parent.right; rightMargin: 16 }
                        y: 3; height: 43; verticalAlignment: Text.AlignVCenter
                        text: Windows.called(Windows.idOf(leaf.modelData.workspace)) + (leaf.modelData === root.here ? " · here" : leaf.modelData.lastIpcObject.floating ? " · floats" : "")
                        color: root.c.muted
                        font.pixelSize: 14
                    }
                    Rectangle { x: 3; y: 45; width: parent.width - 6; height: 3; antialiasing: true; color: root.t.dark.line }
                    Rectangle { x: 3; y: 48; width: parent.width - 6; height: parent.height - 51; antialiasing: true; color: root.t.dark.win }
                    Column {
                        visible: !view.hasContent
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 20 }
                        spacing: 10
                        Sticker { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(160, leaf.height * 0.4); height: width; t: root.t; app: mark.app }
                        Mono { t: root.t; visible: leaf.private_; anchors.horizontalCenter: parent.horizontalCenter; text: "no picture taken"; color: root.t.dark.muted }
                    }
                    WindowView {
                        id: view
                        w: leaf.modelData
                        every: !root.visible ? 0 : leaf.on ? 33 : 400
                        onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * leaf.shape[1] / leaf.shape[0] - 1) > 0.01) Hyprland.refreshToplevels()
                        // Never stretched: a window that changed its size a moment ago stands in the middle, whole.
                        constraintSize: Qt.size(parent.width - 8, parent.height - 52)
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 22 }
                        // Text shrunk by more than half loses strokes otherwise. Made anew only with a new picture, not while the card turns.
                        layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
                    }
                    // Above the picture: its smooth edge is that of the card when it leans.
                    Rectangle { anchors.fill: parent; color: "transparent"; radius: 18; bottomLeftRadius: 12; bottomRightRadius: 12; antialiasing: true; border { width: 4; color: leaf.frame } }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        property point from
                        property bool pulled: false      // this press became a drag, so it is no click
                        onPressed: event => { from = mapToItem(sheet, event.x, event.y); pulled = false }
                        onPositionChanged: event => {
                            if (!pressed) { if (!leaf.on && root.moved(this, event) && root.far(this, event)) root.pick(root.one, leaf.index); return }
                            if (pressedButtons & Qt.MiddleButton) return;
                            root.hand = mapToItem(sheet, event.x, event.y);
                            root.aim = mats.at(root.hand);
                            if (pulled || Math.hypot(root.hand.x - from.x, root.hand.y - from.y) < 12) return;
                            pulled = true;
                            root.pick(root.one, leaf.index);
                            root.dragged = leaf.modelData;
                        }
                        onReleased: if (root.dragged) root.drop()
                        onCanceled: root.dragged = null
                        onClicked: event => {
                            if (pulled) return;
                            if (event.button === Qt.MiddleButton) return Windows.close(leaf.modelData);
                            root.pick(root.one, leaf.index);
                            Hyprland.dispatch('hl.dsp.submap("reset")');
                            root.go();
                        }
                        onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
                    }
                }
            }
            Card {
                visible: root.visible && !root.sticker
                x: (sheet.width - width) / 2; y: 480
                width: 620; height: 190
                t: root.t; c: root.c
                shadow: root.t.dark.acc
                Blink { t: root.t; light: Look.light; x: 0; y: 8; width: 130; mood: "idle" }
                Mono { t: root.t; x: 156; y: 40; text: "no stickers yet"; color: root.c.fg; font { pixelSize: 26; bold: true } }
                Mono { t: root.t; x: 156; y: 80; text: "super + space opens an app."; color: root.c.muted }
            }
        }

        // ---- how it works
        Card {
            id: how
            visible: !fan.alone && !!root.sticker
            x: sheet.width - 1120; y: 420
            width: 900; height: 448
            pad: 39
            t: root.t; c: root.c
            shadow: root.t.dark.acc
            head: root.mouse ? "pick with the mouse or the keys" : "super is held"
            readonly property int many: root.sticker?.windows.length ?? 0
            fact: root.sticker ? `<font color="${root.c.accText}"><b>${root.sticker.app.name.toLowerCase().replace(/[&<]/g, "")}</b></font> ` + (many === 1 ? "has 1 window" : `has ${many} windows, so they fan out`) : ""
            readonly property string key: root.letters[root.one] ?? ""
            Blink { t: root.t; light: Look.light; x: how.inner - 122; y: -142; width: 108; mood: "look" }
            Row {
                y: 4; height: 72
                spacing: 14
                Key { visible: !root.mouse; anchors.verticalCenter: parent.verticalCenter; t: root.t; on: true; size: 21; implicitHeight: 50; text: "super" }
                Mono { t: root.t; visible: !root.mouse && how.key; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: root.c.fg; font { pixelSize: 26; bold: true } }
                Key { visible: how.key; anchors.verticalCenter: parent.verticalCenter; t: root.t; on: true; size: 23; implicitHeight: 50; text: how.key }
                Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; leftPadding: 8; text: how.key ? "the letter is on the sticker" : "tab goes through every window"; color: root.c.fg; font { pixelSize: 24; bold: true } }
            }
            component Hint: Item {
                default property alias content: parts.data
                property int line
                y: 78 + 56 * line; width: how.inner; height: 56
                Dashes { width: parent.width; color: root.c.faint; opacity: 0.6 }
                Row { id: parts; height: 56; spacing: 11 }
            }
            component Cap: Key { anchors.verticalCenter: parent?.verticalCenter; t: root.t; size: 17; implicitHeight: 36 }
            component Says: Mono { t: root.t; anchors.verticalCenter: parent?.verticalCenter; color: root.c.fg; font.pixelSize: 17 }
            Hint { line: 0; Cap { visible: how.many > 1 && how.key; text: how.key } Says { visible: how.many > 1 && how.key; text: "again, or" } Cap { text: "↑" } Cap { text: "↓" } Says { text: how.many > 1 ? "the next card" : "the next sticker" } }
            Hint { line: 1; Cap { text: "tab" } Says { text: "every window, the last one first" } }
            Hint { line: 2; Pill { anchors.verticalCenter: parent.verticalCenter; t: root.t; c: root.c; text: root.mouse ? "enter" : "let go of super" } Says { text: "go to the picked window" } Cap { text: "esc" } Says { text: "stay" } }
            Hint { line: 3; Pill { anchors.verticalCenter: parent.verticalCenter; t: root.t; c: root.c; text: "mouse" } Says { text: "point at a sticker to peek, click a card to go" } }
            Hint { line: 4; Pill { anchors.verticalCenter: parent.verticalCenter; t: root.t; c: root.c; text: "drag" } Says { text: "a card to another workspace, or a new one" } }
        }

        // ---- the dock
        Item {
            id: dock
            readonly property real each: Math.min(104, (sheet.width - 160) / Math.max(1, root.stickers.length + root.closed.length) - 30)
            width: row.width + 68; height: 170
            x: (sheet.width - width) / 2
            y: sheet.height - 20 - height
            visible: root.stickers.length + root.closed.length > 0 && !root.dragged
            Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; radius: 36; color: Look.light ? root.c.ink : root.t.dark.ink }
            Rectangle { anchors.fill: parent; radius: 36; color: root.c.card; border { width: 3; color: root.c.edge } }
            MouseArea { anchors.fill: parent; onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1) }    // a click beside a sticker is no choice
            component Said: Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height + 16; width: dock.each + 24; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14 }
            Row {
                id: row
                x: 34; y: 18
                spacing: 30
                Repeater {
                    model: root.stickers
                    Stack {
                        id: stack
                        required property var modelData
                        required property int index
                        t: root.t
                        size: dock.each
                        app: modelData.app
                        count: modelData.windows.length
                        lit: index === root.one
                        letter: root.letters[index] ?? ""
                        Said { text: stack.app.name.toLowerCase(); color: stack.lit ? root.c.fg : root.c.muted; font.bold: stack.lit }
                        Rectangle { visible: stack.lit; x: 14; y: -20; width: parent.width - 28; height: 8; radius: 4; color: root.t.dark.acc; border { width: Look.light ? 2 : 0; color: root.c.ink } }
                        Pill {
                            visible: stack.modelData.windows.includes(root.here)
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 30 }
                            t: root.t; c: root.c
                            text: "you are here"; on: true; tone: root.t.dark.pink
                        }
                        MouseArea {
                            anchors { fill: parent; margins: -15 }
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.moved(this, event)) root.one = stack.index }
                            onClicked: { root.one = stack.index; if (stack.count === 1 || !root.mouse) { Hyprland.dispatch('hl.dsp.submap("reset")'); root.go() } }
                            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
                        }
                    }
                }
                Rectangle { visible: root.stickers.length > 0 && root.closed.length > 0; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 48; radius: 2; color: root.c.line }
                Repeater {
                    model: root.closed
                    // No letter: with the keys held only the open ones have one.
                    Stack {
                        id: other
                        required property var modelData
                        required property int index
                        t: root.t
                        size: dock.each
                        app: modelData.app
                        faded: !near.containsMouse
                        Said { text: other.app.name.toLowerCase(); color: root.c.muted }
                        Pill {
                            visible: other.index === 0
                            anchors { left: parent.left; bottom: parent.top; bottomMargin: 30 }
                            t: root.t; c: root.c
                            text: "not open: a click starts it"
                        }
                        MouseArea { id: near; anchors { fill: parent; margins: -15 } hoverEnabled: true; onClicked: root.begin(other.modelData) }
                    }
                }
            }
        }

        // ---- while a card is dragged: the workspaces, where the dock is otherwise
        Item {
            id: mats
            readonly property var teams: root.dragged ? [...Windows.teams, { id: 0, mark: String(Windows.fresh), name: "new", windows: [] }] : []
            readonly property real each: Math.min(232, (sheet.width - 120) / Math.max(1, teams.length) - 16)
            function at(p) {
                const i = Math.floor((p.x - x - 10) / (each + 16));
                return p.y > y - 30 && i >= 0 && i < teams.length ? i : -1;
            }
            visible: !!root.dragged
            width: teams.length * (each + 16) + 20; height: 144
            x: (sheet.width - width) / 2; y: dock.y
            Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; radius: 36; color: root.c.ink }
            Rectangle { anchors.fill: parent; radius: 36; color: root.c.card; border { width: 3; color: root.c.edge } }
            Repeater {
                model: mats.teams
                Item {
                    id: mat
                    required property var modelData
                    required property int index
                    readonly property bool lit: root.lands && index === root.aim
                    readonly property bool home: !!root.dragged && modelData.id === Windows.idOf(root.dragged.workspace)
                    x: 18 + index * (mats.each + 16); y: 18
                    width: mats.each; height: 108
                    Rectangle { visible: mat.lit; anchors { fill: parent; margins: -4 } radius: 24; color: root.c.edge }
                    Rectangle { anchors.fill: parent; radius: 20; color: mat.lit ? root.t.dark.acc : root.c.raised; border { width: 3; color: mat.lit ? root.c.ink : mat.modelData.id && !mat.home ? root.c.edge : root.t.dark.faint } }
                    Mono { t: root.t; x: 18; y: 14; width: parent.width - 34; text: mat.modelData.id ? Windows.called(mat.modelData) : mat.modelData.mark + " new"; color: mat.lit ? root.c.ink : root.c.fg; font { pixelSize: 19; bold: true } }
                    Mono { t: root.t; visible: mat.lit || !mat.modelData.windows.length; x: 18; y: 62; width: parent.width - 30; text: mat.lit ? "let go: move here" : mat.modelData.id ? "empty" : "drop it here"; color: mat.lit ? root.c.ink : root.c.muted; font { pixelSize: 16; bold: mat.lit } }
                    Row {
                        visible: !mat.lit
                        x: 16; y: 50
                        spacing: 6
                        Repeater { model: mat.modelData.windows.slice(0, Math.floor((mats.each - 26) / 46)); Sticker { required property var modelData; width: 40; height: 40; t: root.t; w: modelData } }
                    }
                }
            }
        }
    }
}
