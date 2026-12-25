import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "Words.js" as Words

// The launcher. services/Command.qml finds and does things; this draws them and reads the keys. A card with one line to
// type in, what was found as stickers with their names, and below a shelf with the games or the windows that are open.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: Command.home && !shelf.same ? 5 : 6    // the stickers of the first page take the room of one row, unless there are no games
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: over ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-command"

    function start(tab) {
        openedAt = Date.now();
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        over = Busy.on;
        begun.stop();
        still = null;
        Command.show(tab);
        first = 0;
        visible = true;
        input.forceActiveFocus();
    }
    onVisibleChanged: {
        Command.open = visible;
        if (visible) {
            if (Busy.popout) Busy.popout.visible = false;
            Busy.popout = root;
        } else if (Busy.popout === root) Busy.popout = null;
    }
    function hover(area, event) {
        const at = area.mapToItem(null, event.x, event.y);
        if (still && (at.x !== still.x || at.y !== still.y)) return true;
        still = still ?? at;
        return false;
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !/^aryshell command\b/.test(event.data)) return;
            const tab = event.data.split(" ")[2] ?? "all";
            if (root.visible && (tab === "all" || tab === Command.tab)) root.visible = false;
            else if (root.visible) Command.show(tab);
            else root.start(tab);
        }
    }
    Connections { target: Command; function onDone() { root.visible = false } }
    // A game or a shared screen that begins while this is open. A screenshot counts as a share for some 40 ms.
    Connections { target: Busy; function onOnChanged() { if (Busy.on) begun.restart(); else begun.stop() } }
    Timer { id: begun; interval: 300; onTriggered: root.visible = false }
    HyprlandFocusGrab { active: root.visible; windows: [root, Busy.guest].filter(w => w); onCleared: root.visible = false }

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog {
            openedAt: root.openedAt
            running: root.visible
            // For tools/check-launch.py. No text of the clipboard: its entries are only numbered.
            IpcHandler {
                target: "command"
                function state(): string {
                    const entry = Command.tiles[Command.sel] ?? Command.rows[root.row];
                    return JSON.stringify({ open: root.visible, tab: Command.tab, query: Command.query, tiles: Command.tiles.length, rows: Command.rows.length, sel: Command.sel, first: root.first,
                        id: entry?.id ?? "", armed: Command.armed, said: Command.word ? Command.word.name + ": " + Command.word.says : "", empty: Command.empty,
                        listed: Command.rows.slice(0, 200).map(row => row.id), about: Command.about, notes: Command.tab === "keys" ? Command.rows.map(row => row.note + " = " + row.name) : [] });
                }
                // An entry that asks first, and does nothing.
                function ask(): string {
                    Command.run({ id: "test", ask: true, run: () => Command.say("test", "ran") });
                    return Command.armed + " " + (Command.word?.name ?? "");
                }
                function sum(text: string): string { return Calc.calculate(text) }
                // How long one search takes with that many apps, in ms.
                function search(text: string, many: int): string {
                    const entries = Array.from({ length: many }, (_, i) => Object.assign({}, Command.apps[i % Command.apps.length], { id: "app:" + i }));
                    const from = Date.now();
                    for (let i = 0; i < 20; i++) Command.filter(entries, text.split(" "));
                    return ((Date.now() - from) / 20).toFixed(2);
                }
            }
        }
    }

    component Head: Mono { t: root.t; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
    readonly property var letters: Words.letters(Binds.list)

    Item {
        id: sheet
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        // Its own mat, as on a clean table: from the bar down to the dock, where the desktop goes on with it.
        Item {
            visible: !root.over && Themes.sourceOf("Bar", Themes.now) === "sticker"
            y: 80; width: parent.width; height: parent.height - 192
            clip: true
            Mat { y: -80; width: parent.width; height: sheet.height; c: root.c; from: [book.x + 580, 700, 760] }
        }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Card {
            id: book
            width: 1160; height: 1030
            // The switches stand at the right. Over a fullscreen window it is alone.
            x: root.over ? (sheet.width - width) / 2 : Math.max(40, sheet.width - 2000); y: 190
            t: root.t; c: root.c
            shadow: root.t.dark.acc
            stops: true
            Tape { parent: book; x: book.width - 260; y: -18; width: 170; rotation: 3; color: root.t.dark.pink }
            Blink { parent: book; t: root.t; light: Look.light; x: 60; y: -100; width: 116; mood: Command.rows.length || Command.tiles.length || !Command.text ? "look" : "sad" }

            Rectangle {
                id: field
                x: 12; y: 14
                width: 1088; height: 88
                radius: 44
                color: root.c.bg
                border { width: 4; color: root.c.edge }
                Mono { t: root.t; x: 36; anchors.verticalCenter: parent.verticalCenter; text: ">"; color: root.c.accText; font { pixelSize: 36; bold: true } }
                TextInput {
                    id: input
                    x: 74
                    width: 560; height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    maximumLength: 200
                    text: Command.query
                    onTextEdited: Command.query = text
                    color: root.c.fg
                    selectionColor: root.t.dark.acc; selectedTextColor: root.c.ink
                    font { family: root.t.fonts.mono; pixelSize: 36; bold: true }
                    // Does not blink: an open launcher that nobody uses draws nothing.
                    cursorDelegate: Item { Rectangle { x: 3; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 44; radius: 3; color: root.c.accText } }
                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        if (Command.pick(event, root.first, root.shown)) return;
                        event.accepted = true;
                        const clip = Command.rows[root.row]?.clip;
                        if (clip && event.key === Qt.Key_Delete && input.cursorPosition === input.length) return Clipboard.remove(clip);
                        if (clip && event.key === Qt.Key_P && ctrl) return Clipboard.pin(clip);
                        switch (event.key) {
                        case Qt.Key_Escape: if (Command.armed) Command.armed = ""; else root.visible = false; break;
                        case Qt.Key_Return: case Qt.Key_Enter: if (!event.isAutoRepeat) Command.go(); break;
                        case Qt.Key_Down: Command.move(1); break;
                        case Qt.Key_Up: Command.move(-1); break;
                        case Qt.Key_PageDown: Command.move(root.shown); break;
                        case Qt.Key_PageUp: Command.move(-root.shown); break;
                        case Qt.Key_Tab: Command.nextTab(1); break;
                        case Qt.Key_Backtab: Command.nextTab(-1); break;
                        case Qt.Key_Left: event.accepted = Command.moveTile(-1); break;
                        case Qt.Key_Right: event.accepted = Command.moveTile(1); break;
                        case Qt.Key_K: if (ctrl) Command.show("keys"); else event.accepted = false; break;
                        default: event.accepted = false;
                        }
                    }
                }
                Mono {
                    t: root.t
                    anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter }
                    text: !Command.text ? "an app, a window, a file, a sum" : Command.rows.length > root.shown ? `${Math.max(1, root.row + 1)} of ${Command.rows.length} · ${Command.about}` : Command.rows.length ? `${Command.rows.length} · ${Command.about}` : ""
                    color: root.c.muted
                    font.pixelSize: 15
                }
            }
            Row {
                x: 15; y: 126
                spacing: 13
                transformOrigin: Item.Left
                scale: Math.min(1, 930 / implicitWidth)
                Repeater {
                    model: Command.tabs
                    Pill { required property string modelData; t: root.t; c: root.c; text: modelData; button: true; on: modelData === Command.tab; onClicked: Command.tab = modelData }
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: 12 }
                y: 128
                spacing: 10
                component Cap: Key { t: root.t }
                component Says: Mono { t: root.t; height: 30; verticalAlignment: Text.AlignVCenter; color: root.c.muted; font.pixelSize: 15 }
                Pill { visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); y: -2; t: root.t; c: root.c; text: "clear"; button: true; onClicked: Clipboard.forget() }
                Cap { text: "tab" } Says { text: "next" }
            }

            // ---- the apps used most, on the first page
            Row {
                id: most
                visible: Command.home
                x: 12; y: 180
                Repeater {
                    model: Command.tiles
                    Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool on: index === Command.sel
                        width: 136; height: 116
                        Rectangle { visible: tile.on; x: 21; y: -1; width: 94; height: 88; radius: 21; color: root.c.edge }
                        Rectangle { visible: tile.on; x: 24; y: 2; width: 88; height: 82; radius: 18; color: root.t.dark.acc; border { width: 3; color: root.c.ink } }
                        Sticker { x: 34; y: 9; width: 68; height: 68; t: root.t; app: tile.modelData.app }
                        Mono { t: root.t; y: 92; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; text: tile.modelData.app.name.toLowerCase(); color: tile.on ? root.c.fg : root.c.muted; font { pixelSize: 14; bold: tile.on } }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index } onClicked: Command.run(tile.modelData) }
                    }
                }
            }

            // ---- what was found
            Mono { t: root.t; visible: !Command.rows.length; x: 30; y: Command.home ? 330 : 210; width: 1040; text: Command.home ? "no window is open yet. enter starts what is chosen above." : Command.empty; color: root.c.muted; font.pixelSize: 18 }
            Repeater {
                model: 6
                MouseArea {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                    readonly property bool on: place === root.row
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property bool pictured: !!entry?.app
                    readonly property color ink: on ? root.c.ink : root.c.fg
                    readonly property string looked: input.text.trim().toLowerCase()
                    readonly property int found: looked && !asks ? (entry?.name ?? "").toLowerCase().indexOf(looked) : -1
                    visible: entry
                    x: 12; y: (Command.home ? 312 : 180) + 92 * index
                    width: 1088; height: 92
                    hoverEnabled: true
                    onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + place }
                    onClicked: { Command.sel = Command.tiles.length + place; Command.run(entry) }
                    onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)

                    Rectangle { visible: line.on; x: 7; y: 8; width: parent.width; height: 88; radius: 18; color: root.t.dark.ink }
                    Rectangle { visible: line.on; x: -1; y: 0; width: parent.width + 2; height: 90; radius: 20; color: root.c.edge }
                    Rectangle { visible: line.on; x: 2; y: 3; width: parent.width - 4; height: 84; radius: 17; color: line.asks ? root.t.dark.pink : root.t.dark.acc; border { width: 3; color: root.c.ink } }
                    Sticker { visible: line.pictured; x: 20; y: 11; width: 68; height: 68; t: root.t; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                    // What was typed, underlined where it stands in the name.
                    TextMetrics { id: before; font: name.font; text: name.text.slice(0, line.found) }
                    TextMetrics { id: match; font: name.font; text: name.text.slice(Math.max(0, line.found), Math.max(0, line.found) + line.looked.length) }
                    Rectangle { visible: line.found >= 0; x: name.x + before.advanceWidth; y: name.y + 29; width: Math.min(match.advanceWidth, name.width - before.advanceWidth); height: 3; radius: 1.5; color: line.on ? root.c.ink : root.t.dark.pink }
                    Mono {
                        id: name
                        t: root.t
                        visible: !shot.visible
                        x: line.pictured ? 106 : 30; y: group.visible ? 28 : 17
                        width: line.width - x - caps.width - 40
                        text: (line.entry?.name ?? "") + (line.asks ? "?" : "")
                        color: line.ink
                        font { pixelSize: 22; bold: !line.entry?.plain || line.on }
                    }
                    Mono {
                        t: root.t
                        visible: !shot.visible
                        x: name.x; y: name.y + 32; width: name.width
                        elide: Text.ElideMiddle
                        text: line.asks ? "enter again: yes · esc: no" : [Command.tab === "all" ? Words.kind(line.entry?.id ?? "") : "", line.entry?.note ?? ""].filter(part => part).join(" · ")
                        color: line.on ? "#1f2800" : root.c.muted
                        font.pixelSize: 15
                    }
                    // A copied picture, as high as the line.
                    Image { id: shot; visible: status === Image.Ready; x: 30; y: 9; height: 72; width: Math.min(300, height * implicitWidth / Math.max(1, implicitHeight)); fillMode: Image.PreserveAspectCrop; source: line.entry?.clip?.picture ?? ""; sourceSize.height: 144; asynchronous: true; cache: false; Rectangle { anchors { fill: parent; margins: -3 } radius: 5; color: "transparent"; border { width: 3; color: line.on ? root.c.ink : root.c.edge } } }
                    // A new group of shortcuts begins, or goes on from above the first line.
                    Mono { id: group; t: root.t; visible: Command.tab === "keys" && !!line.entry?.group && (!line.index || Command.rows[line.place - 1]?.group !== line.entry.group); x: 30; y: 10; text: "// " + (line.entry?.group ?? ""); color: line.on ? root.c.ink : root.c.pinkText; font { pixelSize: 14; bold: true; letterSpacing: 1.1 } }
                    Row {
                        id: caps
                        anchors { right: parent.right; rightMargin: 22 }
                        y: 28
                        spacing: 8
                        // Of a window only when its app has no other: the key goes to the one used last.
                        readonly property bool alone: /^app:/.test(line.entry?.id ?? "") || /^window:/.test(line.entry?.id ?? "") && Hyprland.toplevels.values.filter(w => Apps.of(w).emblem === line.entry.app.emblem).length === 1
                        readonly property string letter: alone ? root.letters[line.entry.app.emblem] ?? "" : ""
                        Key { visible: caps.letter; t: root.t; text: "super" }
                        Key { visible: caps.letter; t: root.t; text: caps.letter }
                        Pill { visible: !!line.entry?.clip; y: -2; t: root.t; c: root.c; button: true; text: line.entry?.clip?.pinned ? "pinned" : "pin"; on: line.entry?.clip?.pinned ?? false; tone: root.t.dark.pink; onClicked: Clipboard.pin(line.entry.clip) }
                        Pill { visible: !!line.entry?.clip; y: -2; width: 40; t: root.t; c: root.c; button: true; text: "×"; size: 17; onClicked: Clipboard.remove(line.entry.clip) }
                        Key { visible: line.on && !!line.entry?.run; t: root.t; on: true; text: "enter" }
                        Mono { t: root.t; visible: !line.on && !!line.entry?.run; width: 50; height: 30; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: "alt " + (line.index + 1); color: root.c.muted; font.pixelSize: 14 }
                    }
                }
            }

            // ---- the shelf: the games, or the windows when the games stand above already
            Item {
                id: shelf
                x: 12; y: same ? 884 : 806
                width: 1088; height: 170
                readonly property bool swapped: Command.about === "play" || !Command.games.length
                readonly property bool same: Command.home && !Command.games.length      // the windows stand above
                readonly property var found: Command.open && !same ? swapped ? Command.windows() : Command.games : []
                readonly property int count: found.length
                readonly property var list: found.slice(0, 4)
                Dashes { width: parent.width; weight: 3; color: root.c.faint; opacity: 0.6 }
                // What does not fit is a key or a turn of the wheel away. Of the windows the first page gets six from the service: the others have to be typed.
                Pill {
                    readonly property int below: Command.rows.length - root.first - root.shown
                    readonly property int untold: Command.open && shelf.same ? Command.windows().length - Command.rows.length : 0
                    visible: Command.rows.length > root.shown || untold > 0
                    x: 350
                    y: -16
                    t: root.t; c: root.c
                    size: 15; button: !untold
                    text: untold ? `${untold} more open: type a name` : below > 0 ? `↓ ${below} more` : `↑ ${root.first} more`
                    onClicked: Command.sel = Command.tiles.length + (below > 0 ? Math.min(Command.rows.length - 1, root.first + 2 * root.shown - 1) : 0)
                }
                Head { y: 20; text: shelf.same ? "// play" : shelf.swapped ? "// open" + (shelf.count > 4 ? ` · 4 of ${shelf.count}, type a name for the others` : "") : "// play" }
                Mono { t: root.t; visible: Command.tab === "clipboard"; anchors.right: parent.right; y: 20; width: Math.min(implicitWidth, 640); text: Clipboard.rule; color: root.c.muted; font.pixelSize: 14 }
                Row {
                    visible: Command.tab !== "clipboard"
                    anchors.right: parent.right
                    y: 13
                    spacing: 9
                    component Small: Key { t: root.t; size: 13 }
                    component Told: Mono { t: root.t; height: 27; rightPadding: 9; verticalAlignment: Text.AlignVCenter; color: root.c.muted; font.pixelSize: 14 }
                    Small { text: ">" } Told { text: "commands" } Small { text: "=" } Told { text: "a sum" } Small { text: "ctrl k" } Told { text: "every key" } Small { text: "esc" } Told { rightPadding: 0; text: "close" }
                }
                Mono { t: root.t; visible: !shelf.list.length; y: 74; text: shelf.same ? "no games yet. what you install with steam, heroic, lutris or faugus shows up here." : "nothing is open."; color: root.c.muted; font.pixelSize: 15 }
                Row {
                    y: 58
                    spacing: 17
                    Repeater {
                        model: shelf.list
                        // A cartridge: round above, square below.
                        Rectangle {
                            id: cart
                            required property var modelData
                            readonly property var facts: modelData.note.split(" · ")
                            width: 259; height: 76
                            topLeftRadius: 14; topRightRadius: 14; bottomLeftRadius: 5; bottomRightRadius: 5
                            color: over.containsMouse ? root.t.dark.acc : root.c.raised
                            border { width: 3; color: over.containsMouse ? root.c.ink : root.c.edge }
                            Sticker { x: 12; y: 14; width: 48; height: 48; t: root.t; app: cart.modelData.app }
                            Mono { t: root.t; x: 70; y: 15; width: 178; text: cart.modelData.name.toLowerCase(); color: over.containsMouse ? root.c.ink : root.c.fg; font { pixelSize: 15; bold: true } }
                            Mono { t: root.t; x: 70; y: 39; width: 178; text: [cart.facts[0], cart.facts.find(fact => / h$/.test(fact)) ?? cart.facts[1]].filter(fact => fact).join(" · "); color: over.containsMouse ? root.c.ink : root.c.muted; font.pixelSize: 14 }
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(cart.modelData) }
                        }
                    }
                }
            }
        }
    }
}
