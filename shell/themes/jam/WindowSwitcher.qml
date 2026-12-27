import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "words.js" as Words

// The whole table: every window as a card, live, whole and upright, workspace after workspace, and the chosen one on checked cloth.
// hypr/init.lua holds the keys and sends them here as "aryshell <verb> <number>", hypr.lua the letters of the apps. The first eight cards
// have the letters J K L M U I O P; Tab goes through all by the time they were last used, Up and Down to the next row. A card can be
// dragged to another workspace, the middle button closes its window.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)   // the window has no size until it is shown
    readonly property string letters: "jklmuiop"
    property var cards: []          // every window, in the order they lie on the table. Only a window that closes changes it
    property var recent: []         // the same, last used first, the one in front at the end
    property var chosen: null
    property bool open: false       // Super+Tab is held. Not always visible: see "quiet" in hypr/init.lua
    property var rest: null         // where the mouse was last
    property var dragged: null      // the window whose card is under the mouse button
    property point hand             // where the mouse is then
    property int aim: -1            // the workspace it hangs over; as many as there are: a new one
    readonly property bool lands: !!dragged && aim >= 0 && Windows.teams[aim]?.id !== Windows.idOf(dragged.workspace)
    property real openedAt          // when the screen was asked for, for the frame log
    // Hyprland still names the last window after a switch to an empty workspace: there it is not where we are.
    readonly property var here: Windows.front

    // The bar of this theme stays readable above it. Another theme's keeps the edge it has.
    readonly property bool ownBar: Themes.sourceOf("Bar", Themes.now) === "jam"
    readonly property var barShape: Themes.of(Themes.sourceOf("Bar", Themes.now)).bar ?? ({})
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
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "aryshell-switcher"

    function start(quiet) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        const all = Windows.all.filter(w => w.workspace), now = root.here;
        const order = w => Windows.teams.findIndex(team => team.id === Windows.idOf(w.workspace)), left = w => w.lastIpcObject.at?.[0] ?? 0;
        cards = [...all].sort((a, b) => order(a) - order(b) || left(a) - left(b));
        recent = [...all].sort((a, b) => (a === now) - (b === now) || Windows.age(a) - Windows.age(b));
        // The window used before this one, so a tap always goes back.
        chosen = recent[0] ?? null;
        open = true;
        Hyprland.refreshToplevels();   // Quickshell does not follow a window that changes its size
        if (!quiet) show.restart();
    }
    // The letter of an app: its window, and again: its next one.
    function letter(which) {
        const own = Words.letters(Binds.list), all = cards.filter(w => own[Apps.of(w).emblem] === which);
        if (all.length && !dragged) chosen = all[(all.indexOf(chosen) + 1) % all.length];
    }
    function next() { if (!dragged && recent.length) chosen = recent[(recent.indexOf(chosen) + 1) % recent.length] }
    // Up and Down: the card above or below; with one row the one beside it.
    function step(by) {
        const at = cards.indexOf(chosen), rows = table.plan.rows, line = rows.findIndex(row => row.includes(at));
        if (at < 0 || dragged) return;
        if (rows.length < 2) return chosen = cards[(at + by + cards.length) % cards.length];
        const middle = i => table.places[i].x + table.places[i].w / 2;
        chosen = cards[[...rows[(line + by + rows.length) % rows.length]].sort((a, b) => Math.abs(middle(a) - middle(at)) - Math.abs(middle(b) - middle(at)))[0]];
    }
    function drop() {
        const w = dragged, there = lands;
        dragged = null;
        if (there) Windows.send(w, Windows.teams[aim]?.to ?? Windows.fresh);
    }
    function go() {
        if (chosen) Windows.go(chosen);
        leave();
    }

    // Whether the hand moved the mouse here, and not what is under it: 8 pixels for the first time, then every one.
    function moved(area, event) {
        const at = area.mapToItem(null, event.x, event.y);
        if (!rest) { rest = { x: at.x, y: at.y, free: false }; return false }
        if (!rest.free && Math.hypot(at.x - rest.x, at.y - rest.y) < 8) return false;
        const other = !rest.free || at.x !== rest.x || at.y !== rest.y;
        rest = { x: at.x, y: at.y, free: true };
        return other;
    }

    // A cut, without an animation: nothing may stand between the owner and the window.
    function leave() {
        open = false;
        dragged = null;
        show.stop();
        visible = false;
    }
    // A quick tap switches without flashing the screen: it only shows once Super+Tab is held.
    Timer { id: show; interval: 100; onTriggered: { root.rest = null; root.openedAt = Date.now(); root.visible = true } }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "movewindowv2" && root.open) return Hyprland.refreshToplevels();     // it may have another size there
            if (event.name !== "custom" || !event.data.startsWith("aryshell ")) return;
            const [, verb, n] = event.data.split(" ");
            if (verb === "open" || verb === "quiet") return root.start(verb === "quiet");
            if (!root.open) return;
            if (verb === "slot") { if (root.cards[+n] && !root.dragged) root.chosen = root.cards[+n] }
            else if (verb === "letter") root.letter(n);
            else if (verb === "next") root.next();
            else if (verb === "team") root.step(+n);
            else if (verb === "go") root.go();
            else if (verb === "leave") root.leave();
        }
    }
    Connections {
        target: Hyprland.toplevels
        function onObjectRemovedPost(gone) {
            if (!root.open) return;
            if (root.dragged === gone) root.dragged = null;
            const at = root.cards.indexOf(gone);
            root.cards = root.cards.filter(w => w !== gone);
            root.recent = root.recent.filter(w => w !== gone);
            if (root.chosen === gone) root.chosen = root.cards[Math.min(at, root.cards.length - 1)] ?? null;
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

        Table { y: root.ownBar ? -60 : 0; width: parent.width; height: parent.height - y; t: root.t; light: Look.light; picture: Look.picture("jam"); needed: root.visible }
        Rectangle { anchors.fill: parent; color: root.c.veil }
        Item { visible: root.ownBar; width: parent.width; height: 60; clip: true; Choc { y: -64; width: parent.width; c: root.c } }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: event => root.moved(this, event)
            onClicked: { Hyprland.dispatch('hl.dsp.submap("reset")'); root.go() }
            onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
        }

        // ---- the cards
        Item {
            id: table
            readonly property var windows: root.visible ? root.cards : []
            readonly property real roof: 74
            readonly property real room: foot.y - 28 - roof
            // The size of each window: what Hyprland names, until its own picture is there.
            readonly property var shapes: windows.map(w => w.lastIpcObject.size ?? [1600, 900])
            // Every card gets about the same area, however large its window is.
            readonly property var even: shapes.map(([w, h]) => 1000 / Math.sqrt(w * h))
            readonly property var plan: Words.rows(shapes.map(([w, h], i) => [w * even[i], h * even[i]]), sheet.width - 120, room, 30, 76, Math.min(1.3, ...shapes.map((s, i) => 1 / even[i] / root.unit)))
            readonly property var places: {
                const all = [], s = plan.scale, highs = plan.rows.map(row => Math.max(...row.map(i => shapes[i][1] * even[i])) * s + 76);
                let y = roof + (room - highs.reduce((a, b) => a + b, 0) - 30 * (highs.length - 1)) / 2;
                for (const [n, row] of plan.rows.entries()) {
                    let x = (sheet.width - row.reduce((sum, i) => sum + shapes[i][0] * even[i] * s + 20, 0) - 30 * (row.length - 1)) / 2;
                    for (const i of row) {
                        const w = shapes[i][0] * even[i] * s + 20, h = shapes[i][1] * even[i] * s + 76;
                        all[i] = { x, y: y + (highs[n] - h) / 2, w, h };
                        x += w + 30;
                    }
                    y += highs[n] + 30;
                }
                return all;
            }
            z: root.dragged ? 1 : 0
            Repeater {
                model: ScriptModel { values: table.windows }
                Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool on: modelData === root.chosen
                    readonly property bool carried: modelData === root.dragged
                    readonly property var place: table.places[index] ?? { x: 0, y: 0, w: 320, h: 200 }
                    readonly property var app: Apps.of(modelData)
                    // While it is carried it is small and hangs above the pointer, so that the workspace under it can be read.
                    x: carried ? root.hand.x - width / 2 : place.x; y: carried ? root.hand.y - height * scale / 2 - height / 2 - 30 : place.y
                    z: carried ? 100 : on ? 1 : 0
                    width: place.w; height: place.h
                    scale: carried ? Math.min(1, 300 / width) : 1
                    Rectangle { x: 5; y: 12; width: parent.width; height: parent.height; radius: 24; color: root.c.cast }
                    Rectangle { visible: card.on; anchors { fill: parent; margins: -7 } radius: 30; color: root.c.acc; border { width: 4; color: root.c.line } }
                    Rectangle { anchors.fill: parent; radius: 24; color: root.c.frame; border { width: 4; color: root.c.line } }
                    Image {
                        visible: card.on
                        x: 10; y: 6; width: parent.width - 20; height: 56
                        source: root.t.dir + (Look.light ? "art/checks.png" : "art/checks-night.png")
                        fillMode: Image.Tile
                        horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
                    }
                    Rectangle {
                        x: 8; y: 10; height: 48; radius: 18
                        width: name.x + name.width + 16
                        color: card.on ? root.c.card : "transparent"
                        border { width: card.on ? 3 : 0; color: root.c.line }
                        Emblem { x: 10; y: 5; width: 38; height: 38; t: root.t; app: card.app }
                        Big { id: name; t: root.t; x: 58; anchors.verticalCenter: parent.verticalCenter; width: Math.max(20, Math.min(implicitWidth, card.width - 58 - 30 - side.width)); text: card.modelData.title || card.app.name; color: root.c.onFrame; font.pixelSize: 21 }
                    }
                    Rectangle {
                        id: side
                        readonly property string said: Windows.called(Windows.idOf(card.modelData.workspace)) + (card.modelData === root.here ? ", here" : "")
                        anchors { right: parent.right; rightMargin: 10 }
                        y: 12; width: facts.width + 20; height: 44; radius: 16
                        color: card.on ? root.c.card : "transparent"
                        border { width: card.on ? 3 : 0; color: root.c.line }
                        Row {
                            id: facts
                            anchors.centerIn: parent
                            spacing: 10
                            Word { t: root.t; visible: card.width > 420; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 150); text: side.said; color: root.c.onFrameSub; font.pixelSize: 18 }
                            Rectangle {
                                visible: card.index < 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 32; height: 32; radius: 12
                                color: root.c.acc
                                Big { t: root.t; anchors.centerIn: parent; text: root.letters[card.index] ?? ""; color: root.c.onAcc; font.pixelSize: 21 }
                            }
                        }
                    }
                    Rectangle { x: 7; y: 63; width: parent.width - 14; height: parent.height - 70; radius: 14; color: root.c.bg; border { width: 3; color: root.c.line } }
                    Column {
                        visible: !view.hasContent
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 30 }
                        spacing: 10
                        Emblem { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(150, card.height * .36); height: width; t: root.t; app: card.app }
                        Word { t: root.t; visible: card.app.emblem === "bitwarden"; anchors.horizontalCenter: parent.horizontalCenter; text: "no picture taken"; color: root.c.muted }
                    }
                    WindowView {
                        id: view
                        w: card.modelData
                        every: !root.visible ? 0 : card.on ? 33 : 400
                        onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * card.place.h / card.place.w - 1) > .4) Hyprland.refreshToplevels()
                        // Never stretched: a window that changed its size a moment ago stands in the middle, whole.
                        constraintSize: Qt.size(parent.width - 20, parent.height - 76)
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 28 }
                        // Text shrunk by more than half loses strokes otherwise.
                        layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
                    }
                    Art { visible: card.on; t: root.t; night: !Look.light; name: card.on ? "berry" : ""; x: parent.width - width * .62; y: parent.height - height * .78; width: 88; rotation: 12 }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        property point from
                        property bool pulled: false      // this press became a drag, so it is no click
                        onPressed: event => { from = mapToItem(sheet, event.x, event.y); pulled = false }
                        onPositionChanged: event => {
                            if (!pressed) { if (!card.on && root.moved(this, event)) root.chosen = card.modelData; return }
                            if (pressedButtons & Qt.MiddleButton) return;
                            root.hand = mapToItem(sheet, event.x, event.y);
                            root.aim = plates.at(root.hand);
                            if (pulled || Math.hypot(root.hand.x - from.x, root.hand.y - from.y) < 12) return;
                            pulled = true;
                            root.chosen = root.dragged = card.modelData;
                        }
                        onReleased: if (root.dragged) root.drop()
                        onCanceled: root.dragged = null
                        onClicked: event => {
                            if (pulled) return;
                            if (event.button === Qt.MiddleButton) return Windows.close(card.modelData);
                            root.chosen = card.modelData;
                            Hyprland.dispatch('hl.dsp.submap("reset")');
                            root.go();
                        }
                        onWheel: event => root.step(event.angleDelta.y < 0 ? 1 : -1)
                    }
                }
            }
            Paper {
                visible: root.visible && !root.cards.length
                x: (sheet.width - width) / 2; y: 480
                width: 620; height: 200
                c: root.c; seed: 17
                Art { t: root.t; night: !Look.light; name: "bun"; x: 34; y: 40; width: 104 }
                Big { t: root.t; x: 176; y: 54; text: "an empty table"; color: root.c.fg; font.pixelSize: 34 }
                Word { t: root.t; x: 176; y: 106; text: "super + space opens an app"; color: root.c.muted; font.pixelSize: 22 }
            }
        }

        // ---- how it works
        Paper {
            id: foot
            width: Math.min(sheet.width - 60, hints.width + 72); height: 76
            x: (sheet.width - width) / 2; y: sheet.height - 28 - height
            visible: !root.dragged && root.cards.length > 0
            c: root.c; seed: 19
            component Cap: Rectangle { property alias text: letter.text; anchors.verticalCenter: parent?.verticalCenter; width: letter.implicitWidth + 24; height: 38; radius: 14; color: root.c.card; border { width: 3; color: root.c.line } Word { id: letter; t: root.t; anchors.centerIn: parent; color: root.c.fg; font.pixelSize: 19 } }
            component Says: Word { t: root.t; anchors.verticalCenter: parent?.verticalCenter; rightPadding: 18; color: root.c.muted; font.pixelSize: 19 }
            Row {
                id: hints
                x: 36; height: parent.height
                spacing: 10
                Cap { text: "tab" } Says { text: "the one before" }
                Cap { text: "a letter" } Says { text: "that card" }
                Cap { text: "↑" } Cap { text: "↓" } Says { visible: sheet.width > 1900; text: "another row" }
                Cap { text: "let go" } Says { text: "open it" }
                Cap { visible: sheet.width > 1900; text: "esc" } Says { visible: sheet.width > 1900; text: "stay" }
                Cap { visible: sheet.width > 2300; text: "drag" } Says { visible: sheet.width > 2300; text: "to another workspace" }
                Cap { visible: sheet.width > 2300; text: "middle click" } Says { visible: sheet.width > 2300; text: "close"; rightPadding: 0 }
            }
        }

        // ---- while a card is dragged: the workspaces
        Item {
            id: plates
            readonly property var teams: root.dragged ? [...Windows.teams, { id: 0, mark: String(Windows.fresh), name: "new", windows: [] }] : []
            readonly property real each: Math.min(236, (sheet.width - 120) / Math.max(1, teams.length) - 16)
            function at(p) {
                const i = Math.floor((p.x - x + 8) / (each + 16));
                return p.y > y - 30 && i >= 0 && i < teams.length ? i : -1;
            }
            visible: !!root.dragged
            width: teams.length * (each + 16) - 16; height: 122
            x: (sheet.width - width) / 2; y: sheet.height - 30 - height
            Repeater {
                model: plates.teams
                Paper {
                    id: plate
                    required property var modelData
                    required property int index
                    readonly property bool lit: root.lands && index === root.aim
                    x: index * (plates.each + 16)
                    width: plates.each; height: 122
                    c: root.c; seed: 5 + index
                    high: lit ? root.c.acc : root.c.paper; low: lit ? root.c.acc : root.c.paperLow
                    Big { t: root.t; x: 22; y: 18; width: parent.width - 40; text: plate.modelData.id ? Windows.called(plate.modelData) : plate.modelData.mark + " new"; color: plate.lit ? root.c.onAcc : root.c.fg; font.pixelSize: 24 }
                    Word { t: root.t; visible: plate.lit || !plate.modelData.windows.length; x: 22; y: 68; width: parent.width - 36; text: plate.lit ? "let go: move here" : plate.modelData.id ? "empty" : "drop it here"; color: plate.lit ? root.c.onAcc : root.c.muted; font.pixelSize: 19 }
                    Row {
                        visible: !plate.lit
                        x: 20; y: 58
                        spacing: 6
                        Repeater { model: plate.modelData.windows.slice(0, Math.floor((plates.each - 30) / 48)); Emblem { required property var modelData; width: 42; height: 42; t: root.t; w: modelData } }
                    }
                }
            }
        }
    }
}
