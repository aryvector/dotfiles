import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// Command: the launcher, a gift stall. What is chosen stands under the lamp, and she says what she thinks of it. How often an
// app was given is services/Command.qml's own count. That finds and does things, this draws them and reads the keys.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool heads: Command.tab === "keys" && !Command.text      // the shortcuts stand in their groups
    readonly property int shown: Command.home ? 5 : heads ? 7 : 9
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    readonly property var chosen: Command.tiles[Command.sel] ?? Command.rows[row] ?? null
    readonly property int most: Math.max(1, ...Object.values(Command.used))
    function given(entry) { return Command.used[entry?.id] ?? 0 }
    function loved(entry) { return Math.log(1 + given(entry)) / Math.log(1 + most) }
    // What she says about it. Nothing in it is invented: what it is, and how often it was given.
    function word(entry) {
        const name = entry.name.trim(), many = given(entry);
        if (Command.armed === entry.id) return `${name}? are you sure?`;
        switch (entry.id.split(":")[0]) {
        case "app": return many > 19 ? `${name}? you know me too well!` : many > 2 ? `${name} again? i like it.` : many ? `${name}! you remembered.` : `${name}? that one is new.`;
        case "game": return many ? `${name} again? my turn first!` : `${name}? show me how.`;
        case "window": return `${name} is still open. go back to it?`;
        case "project": return `${name}? then let us build something.`;
        case "file": return `${name}? i kept it for you.`;
        case "clip": return "you copied this. want it again?";
        case "key": return `${entry.note} does that.`;
        case "sum": return `that makes ${name}.`;
        case "do": return `${name}? as you wish.`;
        case "web": return "shall i look it up?";
        }
        return "this one?";
    }
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    // As large as the screen beside the bar: Hyprland may give the keys to a window under the pointer otherwise.
    anchors { left: true; right: true; top: true; bottom: true }
    margins.top: 34 * unit
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: over ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: again.running ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive      // asked for again, the keys come back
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
        // Closed a moment later: Win+X first hides this and then makes a panel of the column beside it, which must not go in between.
        if (visible) Command.open = true; else Qt.callLater(() => Command.open = root.visible);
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
    // In the place of the settings: the end of their grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: root.visible; windows: [root, Busy.guest].filter(w => w); onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.visible = false }
    Timer { id: again; interval: 50; onTriggered: grab.active = Qt.binding(() => root.visible) }
    // The notifications leave when the settings come beside this, and Hyprland gives the keys to what is under the pointer then: the bar.
    Connections { target: input; function onActiveFocusChanged() { if (!input.activeFocus && root.visible && Date.now() - root.openedAt < 500) again.start() } }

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

    // The name in her hand, as large as it fits.
    component Name: Hand { size: text.length < 7 ? 46 : text.length < 10 ? 32 : text.length < 22 ? 24 : 18; wrapMode: Text.Wrap; maximumLineCount: size > 24 ? 1 : size > 18 ? 2 : 3 }

    // What is chosen: a gift under the lamp, or a line of the clipboard.
    component Big: Item {
        id: big
        property var entry: null
        readonly property var copied: entry?.clip ?? null
        readonly property bool asks: !!entry && Command.armed === entry.id
        width: 840; height: 210
        clip: true
        Rectangle { anchors.fill: parent; color: root.c.ink }
        Art { x: 10; y: -4; name: "lamp" }
        Art { visible: !shot.visible; x: 46; y: 48; name: "gift-big" }
        Emblem { visible: !shot.visible && !!big.entry?.app; x: 107; y: 156; width: 36; height: 36; t: root.t; app: big.entry?.app ?? ({ emblem: "", name: " " }) }
        Image { id: shot; visible: status === Image.Ready; x: 20; y: 24; width: 230; height: 162; source: big.copied?.picture ?? ""; sourceSize.height: 324; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false }
        Column {
            x: 274; anchors.verticalCenter: parent.verticalCenter
            width: 390
            spacing: 0
            Name { visible: !big.copied; width: parent.width; text: big.entry?.name ?? ""; color: root.c.fg }
            Mono { t: root.t; visible: !!big.copied; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 5; text: big.entry?.name ?? ""; color: root.c.fg }
            Mono { t: root.t; visible: text; width: parent.width; elide: Text.ElideMiddle; text: big.asks ? "enter again: yes · esc: no" : big.entry?.note ?? ""; color: big.asks ? root.c.fg : root.c.muted }
            Row {
                visible: /^(app|game):/.test(big.entry?.id ?? "")
                spacing: 14
                Hearts { size: 15; value: root.loved(big.entry) }
                Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.given(big.entry) ? "" : "never given"; color: root.c.fg }
            }
        }
        Rectangle {
            visible: !!big.entry?.run
            anchors { right: parent.right; rightMargin: 34; verticalCenter: parent.verticalCenter }
            width: give.implicitWidth + 40; height: 56
            color: over.pressed ? root.c.acc : root.c.lit
            Glow { z: -1; lit: true }
            Hand { id: give; size: 14; anchors.centerIn: parent; text: big.asks ? "yes" : big.copied || Command.sum ? "copy" : "give"; color: root.c.ink }
            MouseArea { id: over; anchors.fill: parent; onClicked: if (big.entry) Command.run(big.entry) }
        }
        Row {
            visible: !!big.copied
            anchors { right: parent.right; rightMargin: 14 }
            y: 164
            spacing: 6
            Press { t: root.t; c: root.c; height: 36; text: big.copied?.pinned ? "let go" : "pin"; onClicked: Clipboard.pin(big.copied) }
            Press { t: root.t; c: root.c; height: 36; width: 36; text: "×"; onClicked: Clipboard.remove(big.copied) }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: root.visible = false }
    Item {
        y: -34 * root.unit             // counted from the top of the screen, as on the desktop
        width: 2000; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        // ---- the stall
        Rectangle { x: 76; y: 176; width: 888; height: 1100; color: root.c.ink }
        Rectangle { x: 80; y: 180; width: 880; height: 1092; color: root.c.deep; border { width: 2; color: root.c.mid } }
        Rectangle { x: 100; y: 180; width: 840; height: 1090; color: root.c.bg }
        MouseArea { x: 80; y: 120; width: 880; height: 1150; onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1) }

        // ---- the lists hang at its side
        Repeater {
            model: Command.tabs
            Item {
                id: tab
                required property string modelData
                required property int index
                readonly property bool on: modelData === Command.tab
                x: 944; y: 250 + 84 * index
                width: 156; height: 96
                Art { name: tab.on ? "tab1" : "tab0" }
                Mono { t: root.t; x: 26; y: 22; width: 106; height: 56; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: ({ clipboard: "clips", projects: "repos" })[tab.modelData] ?? tab.modelData; color: tab.on ? root.c.litFg : root.c.fg }
                MouseArea { x: 20; y: 18; width: 116; height: 64; onClicked: Command.tab = tab.modelData }
            }
        }

        // ---- what is asked
        Item {
            x: 100; y: 236
            width: 840; height: 98
            TextInput {
                id: input
                x: 34; y: 4
                width: found.x - x - 16; height: 92
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.c.fg
                selectionColor: root.c.shade
                selectedTextColor: root.c.fg
                renderType: Text.NativeRendering
                readonly property int size: text.length < 12 ? 46 : text.length < 18 ? 32 : 18
                font { family: "Koma Hand " + size; pixelSize: 2 * size; capitalization: Font.AllUppercase; hintingPreference: Font.PreferNoHinting }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item { Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: input.cursorPosition === input.length ? input.size * 0.6 : 4; height: input.size * 1.4; color: root.c.fg } }
                Keys.onPressed: event => {
                    if (Command.pick(event, root.first, root.shown)) return;
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    event.accepted = true;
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
                    case Qt.Key_P: case Qt.Key_D: {
                        const clip = ctrl && Command.rows[root.row]?.clip;
                        if (clip) event.key === Qt.Key_P ? Clipboard.pin(clip) : Clipboard.remove(clip); else event.accepted = false;
                        break;
                    }
                    case Qt.Key_K: if (ctrl) Command.show("keys"); else event.accepted = false; break;
                    default: event.accepted = false;
                    }
                }
            }
            Mono { t: root.t; visible: !input.text; x: 84; anchors.verticalCenter: parent.verticalCenter; text: "a name, a window, a file, = 2+2 or > lock"; color: root.c.muted }
            Mono { id: found; t: root.t; anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter } text: input.text ? `${Command.rows.length || "no"} gift${Command.rows.length === 1 ? "" : "s"} on the stall` : !Command.home ? Command.about : ""; color: root.c.muted }
            Rectangle { y: 96; width: parent.width; height: 2; color: root.c.acc }
        }
        // The roof hangs over what is written.
        Art { x: 28; y: 122; name: "awning"; Snow {} }
        Art { x: 116; y: 104; name: "sign" }
        Hand { x: 128; y: 114; width: 336; height: 72; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: "choose gift"; color: root.c.litFg }

        // ---- the start: what is given most, and what was open last
        Column {
            visible: Command.home
            x: 100; y: 336
            Big { entry: Command.home ? root.chosen : null }
            Item { width: 1; height: 14 }
            Grid {
                x: 18
                columns: 4
                spacing: 8
                Repeater {
                    model: 8
                    Rectangle {
                        id: tile
                        required property int index
                        readonly property var entry: Command.tiles[index] ?? null
                        readonly property bool on: index === Command.sel
                        opacity: entry ? 1 : 0
                        width: 195; height: 126
                        color: on ? root.c.acc : root.c.bg
                        border { width: 2; color: on ? root.c.lit : root.c.ghost }
                        Emblem { x: 16; y: 14; width: 52; height: 52; t: root.t; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                        Art { x: 128; y: 12; name: "gift" }
                        Mono { t: root.t; x: 16; y: 82; width: 170; text: tile.entry?.app.name.toLowerCase() ?? ""; color: tile.on ? root.c.onAcc : root.c.fg }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                            onClicked: if (tile.entry) Command.run(tile.entry)
                        }
                    }
                }
            }
            Item {
                width: 840; height: 56
                Mono { t: root.t; x: 26; y: 20; text: Command.about === "play" ? "games" : Command.about; color: root.c.muted }
                Mono { t: root.t; anchors { right: parent.right; rightMargin: 26 } y: 20; text: Command.about === "play" ? Games.all + " on the shelf" : "last used"; color: root.c.muted }
            }
        }
        Mono { t: root.t; visible: !Command.rows.length; x: 126; y: Command.home ? 886 : 380; text: Command.home ? "no window is open" : Command.empty; color: root.c.muted }

        // ---- the rows
        Item {
            x: 100; y: Command.home ? 872 : 336
            width: 840; height: Command.home ? 340 : 876
            clip: true
            Column {
                Repeater {
                    model: 9
                    Item {
                        id: line
                        required property int index
                        readonly property int place: index + root.first
                        readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                        readonly property bool on: place === root.row
                        readonly property bool opened: on && !Command.home
                        readonly property string group: root.heads && entry && (!index || Command.rows[place - 1]?.group !== entry.group) ? entry.group ?? "" : ""
                        readonly property int above: group ? 40 : 0
                        readonly property string kind: Command.tab !== "all" || Command.home || !entry ? "" : ({ app: "app", window: "window", game: "game", file: "file", project: "repo", do: "action", key: "key", web: "web" })[entry.id.split(":")[0]] ?? ""
                        visible: !!entry
                        width: 840; height: (opened ? 210 : 68) + above
                        Mono { t: root.t; visible: line.group; x: 26; y: 12; text: line.group; color: root.c.muted }
                        Loader { active: line.opened; y: line.above; sourceComponent: Big { entry: line.entry } }
                        Item {
                            visible: !line.opened
                            y: line.above
                            width: parent.width; height: 68
                            Rectangle { visible: line.on; anchors { fill: parent; bottomMargin: 6 } color: root.c.acc }
                            Rectangle { y: 62; width: parent.width; height: 2; color: root.c.shade }
                            Rectangle { y: 64; width: parent.width; height: 4; color: root.c.ghost }
                            Art { x: 26; y: 4; name: "gift" }
                            Emblem { id: mark; visible: !!line.entry?.app; x: 104; y: 14; width: 34; height: 34; t: root.t; on: line.on; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                            Mono {
                                id: name
                                t: root.t
                                x: mark.visible ? 154 : 104; y: 18
                                width: Math.min(implicitWidth, parent.width - x - 30 - Math.min(note.implicitWidth, 230) - end.width - 24)
                                text: !line.entry ? "" : /^(app|do)/.test(line.entry.id) ? line.entry.name.toLowerCase() : line.entry.name
                                color: line.on ? root.c.onAcc : root.c.fg
                            }
                            Mono {
                                id: note
                                t: root.t
                                y: 18
                                anchors { left: name.right; leftMargin: 20; right: end.left; rightMargin: end.width ? 18 : 0 }
                                elide: Text.ElideMiddle
                                horizontalAlignment: Text.AlignRight
                                text: Command.armed && Command.armed === line.entry?.id ? "enter again: yes" : line.entry?.note ?? ""
                                color: line.on ? root.c.onAcc : root.c.muted
                            }
                            Item {
                                id: end
                                readonly property bool counted: /^(app|game):/.test(line.entry?.id ?? "")
                                anchors { right: parent.right; rightMargin: 26 }
                                width: counted ? hearts.width : line.kind ? what.implicitWidth : 0; height: 62
                                Hearts { id: hearts; visible: end.counted; anchors.verticalCenter: parent.verticalCenter; size: 11; gap: 4; value: root.loved(line.entry); on: line.on ? "on" : "" }
                                Mono { id: what; t: root.t; visible: !end.counted; y: 18; text: line.kind; color: line.on ? root.c.onAcc : root.c.muted }
                            }
                        }
                        MouseArea {
                            z: line.opened ? -1 : 0
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                            onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                            onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                        }
                    }
                }
            }
        }

        // ---- the counter
        Item {
            x: 100; y: 1212
            width: 840; height: 56
            Rectangle { width: parent.width; height: 2; color: root.c.shade }
            Row {
                anchors.centerIn: parent
                spacing: 16
                Key { t: root.t; c: root.c; visible: Command.tab !== "keys" || Command.sum || Command.order; keys: ["enter"]; label: Command.sum || Command.tab === "clipboard" ? "copy" : "give" }
                Key { t: root.t; c: root.c; visible: Command.tab !== "clipboard" || !Clipboard.items.length; keys: ["tab"]; label: "next" }
                Key { t: root.t; c: root.c; visible: Command.tab !== "clipboard"; keys: ["ctrl k"]; label: "keys" }
                Key { t: root.t; c: root.c; visible: Command.tab !== "clipboard"; keys: ["alt 1"]; label: "to 9" }
                Key { t: root.t; c: root.c; visible: Command.tab === "clipboard"; keys: ["ctrl p"]; label: "pin" }
                Key { t: root.t; c: root.c; visible: Command.tab === "clipboard"; keys: ["ctrl d"]; label: "delete" }
                Key { t: root.t; c: root.c; keys: ["esc"]; label: "keep it" }
                Press { visible: Command.tab === "clipboard" && Clipboard.items.length > 0; t: root.t; c: root.c; height: 32; text: "clear"; onClicked: Clipboard.forget() }
            }
        }

        Says {
            t: root.t; c: root.c
            // Left of the phone; on an upright screen under it.
            readonly property bool under: root.height / root.unit > 1640
            visible: !!root.chosen && width >= 600
            x: 1040; y: under ? 1430 : 1200
            width: under ? 940 : Math.max(0, Math.min(940, root.width / root.unit - 1620))
            rows: 1
            who: "her"; hearts: /^(app|game):/.test(root.chosen?.id ?? "") ? root.loved(root.chosen) : -1
            line: root.chosen ? root.word(root.chosen) : ""
            small: !root.chosen ? "" : Command.tab === "clipboard" ? Clipboard.rule : /^(app|game):/.test(root.chosen.id) ? root.given(root.chosen) ? `given ${root.given(root.chosen)} time${root.given(root.chosen) === 1 ? "" : "s"}` : "never given yet" : root.chosen.note
            rounds: [["menu", () => Command.show("keys")], ["next", () => Command.move(1)], ["skip", () => Command.nextTab(1)]]
        }
    }
}
