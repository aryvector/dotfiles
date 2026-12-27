import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// Command: the launcher. The settings stand beside it, the picture behind both goes dim. services/Command.qml finds and does things, this draws them and
// reads the keys.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool heads: Command.tab === "keys" && !Command.text      // the shortcuts stand in their groups
    readonly property bool clips: Command.tab === "clipboard" && !Command.sum && !Command.order
    readonly property int shown: Command.home ? 9 : heads ? 14 : clips ? 10 : 13
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    // As large as the screen beside the bar: Hyprland may give the keys to a window under the pointer otherwise.
    anchors { left: true; right: true; top: true; bottom: true }
    margins.top: 48 * unit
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

    component Said: Mono { t: root.t; color: root.c.muted; font.pixelSize: 14 }

    Rectangle { anchors.fill: parent; color: root.c.bg; opacity: 0.6 }
    MouseArea { anchors.fill: parent; onClicked: root.visible = false }
    Item {
        x: Math.min(472 * root.unit, root.width - 1616 * root.unit)        // the settings stand at its right
        width: 1020; height: 1000
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle {
            id: plate
            readonly property int listY: Command.home ? 390 : 197
            y: 104
            // As high as it opens, so that it does not jump while a name is typed.
            width: 1008; height: Math.max(736, listY + rows.height + 58)
            color: root.c.bg
            border { width: 1; color: root.c.tone }
            MouseArea { anchors.fill: parent; onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1) }

            // ---- what is asked
            Item {
                width: parent.width; height: 96
                Dot { id: arrow; t: root.t; x: 24; anchors.verticalCenter: parent.verticalCenter; text: ">"; color: root.c.acc; font.pixelSize: 48 }
                TextInput {
                    id: input
                    anchors { left: arrow.right; leftMargin: 16; right: found.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    clip: true
                    focus: true
                    maximumLength: 200
                    text: Command.query
                    onTextEdited: Command.query = text
                    color: root.c.fg
                    selectionColor: root.c.acc
                    selectedTextColor: root.c.onAcc
                    renderType: TextInput.NativeRendering
                    font { family: root.t.fonts.display; pixelSize: 48; hintingPreference: Font.PreferNoHinting }
                    // Does not blink: an open launcher that nobody uses draws nothing.
                    cursorDelegate: Item { Rectangle { y: (input.height - 48) / 2 + 2; width: input.cursorPosition === input.length ? 24 : 3; height: 48; color: root.c.acc } }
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
                Said { visible: !input.text; anchors { left: arrow.right; leftMargin: 56; verticalCenter: parent.verticalCenter } text: "an app, a window on the wire, a file, = 2+2 or > lock"; font.pixelSize: 16 }
                Said { id: found; anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } text: input.text ? (Command.rows.length || "none") + " found" : "" }
                Rectangle { x: 2; y: 95; width: parent.width - 4; height: 1; color: root.c.line }
            }

            // ---- the lists
            Row {
                x: 24; y: 112
                spacing: 8
                Repeater {
                    model: Command.tabs
                    Rectangle {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: word.implicitWidth + 28; height: 32
                        color: root.c.bg
                        border { width: 1; color: on ? root.c.acc : over.containsMouse ? root.c.muted : root.c.line }
                        Said { id: word; anchors.centerIn: parent; text: tab.modelData === "play" ? "games" : tab.modelData; color: tab.on ? root.c.acc : root.c.muted }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                    }
                }
            }
            Key { t: root.t; c: root.c; anchors { right: parent.right; rightMargin: 24 } y: 116; keys: ["tab"]; label: "next list" }

            // ---- the apps used most
            Head { visible: Command.home; t: root.t; c: root.c; x: 20; y: 152; width: 968; text: "apps"; more: "most used" }
            Row {
                visible: Command.home
                x: 20; y: 208
                Repeater {
                    model: 8
                    Item {
                        id: tile
                        required property int index
                        readonly property var entry: Command.tiles[index] ?? null
                        readonly property bool on: index === Command.sel
                        opacity: entry ? 1 : 0
                        width: 121; height: 124
                        Rectangle {
                            x: 16
                            width: 88; height: 88
                            color: root.c.bg
                            border { width: 1; color: tile.on ? root.c.tone : root.c.line }
                            Emblem { anchors.centerIn: parent; width: 64; height: 64; t: root.t; c: root.c; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                        }
                        Said { y: 96; width: 120; horizontalAlignment: Text.AlignHCenter; text: tile.entry?.app.name.toLowerCase() ?? ""; color: root.c.fg }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                            onClicked: if (tile.entry) Command.run(tile.entry)
                        }
                    }
                }
            }

            // ---- the rows
            Head {
                readonly property int launchers: Object.keys(Games.counts).length
                t: root.t; c: root.c
                x: 20; y: plate.listY - 45
                width: wipe.visible ? 968 - wipe.width - 16 : 968
                calm: root.clips
                text: Command.about === "play" ? "games" : Command.about
                more: Command.home && Command.about === "play" ? `${launchers} launcher${launchers === 1 ? "" : "s"} · ${Games.all} installed`
                    : root.clips ? Clipboard.rule : !Command.home && Command.rows.length > root.shown ? `${root.row + 1} of ${Command.rows.length}` : ""
            }
            Press { id: wipe; visible: root.clips && Clipboard.items.length > 0; t: root.t; c: root.c; x: 988 - width; y: plate.listY - 38; height: 32; text: "clear"; onClicked: Clipboard.forget() }
            Said { visible: !Command.rows.length; x: 20; y: plate.listY + 13; text: Command.home ? "no window is open" : Command.empty; font.pixelSize: 16 }
            Column {
                id: rows
                x: 2; y: plate.listY
                Repeater {
                    model: 14
                    Rectangle {
                        id: line
                        required property int index
                        readonly property int place: index + root.first
                        readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                        readonly property bool on: place === root.row
                        readonly property var game: entry && entry.id.startsWith("game:") ? Games.list[Command.games.indexOf(entry)] ?? null : null
                        readonly property bool asks: !!entry && Command.armed === entry.id
                        readonly property var clip: entry?.clip ?? null
                        readonly property string group: root.heads && entry && (!index || Command.rows[place - 1]?.group !== entry.group) ? entry.group ?? "" : ""
                        readonly property string kind: Command.tab !== "all" || Command.home || !entry || game ? "" : ({ app: "program", window: "window", file: "file", project: "project", do: "action", key: "shortcut", web: "web" })[entry.id.split(":")[0]] ?? ""
                        readonly property int above: group ? 42 : 0
                        visible: !!entry
                        width: 1004; height: (clip?.picture ? 84 : 48) + above
                        color: "transparent"
                        Rectangle { visible: line.on; y: line.above; width: parent.width; height: parent.height - y; color: root.c.ghost }
                        Rectangle { visible: line.on; y: line.above; width: 4; height: parent.height - y; color: root.c.tone }
                        Said { visible: line.group; x: 18; y: 16; text: "// " + line.group; color: root.c.acc; font.letterSpacing: 1.1 }
                        Said { visible: line.index < 9; x: 8; y: line.above + 3; text: line.index + 1; font.pixelSize: 12 }
                        Dashes { y: parent.height - 1; width: parent.width; height: 1; color: root.c.line }
                        Image { id: shot; visible: status === Image.Ready; x: 24; y: 6; width: 150; height: 72; source: line.clip?.picture ?? ""; sourceSize.height: 144; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        Emblem { visible: !!line.entry?.app; x: 24; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: line.above / 2 } t: root.t; c: root.c; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                        Mono {
                            id: name
                            t: root.t
                            x: line.entry?.app ? 68 : shot.visible ? 194 : 24
                            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: line.above / 2 }
                            width: Math.min(implicitWidth, line.width - x - 20 - Math.min(note.implicitWidth, 340) - 24 - (line.clip ? 150 : 90), line.game ? 490 : 1000)
                            text: line.entry ? (line.game ? line.entry.name.toLowerCase() : line.entry.name) + (line.asks ? "?" : "") : ""
                            color: root.c.fg
                        }
                        Said { visible: !!line.game; x: 574; width: 200; anchors.verticalCenter: parent.verticalCenter; text: line.game ? line.game.launcher + (line.game.store ? " · " + line.game.store : "") : "" }
                        Said { visible: !!line.game; x: 754; width: 80; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: line.game?.hours ? line.game.hours + " h" : "" }
                        Said { visible: !!line.game; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: line.game ? Command.since(line.game.last) : "" }
                        Said {
                            id: note
                            visible: !line.game
                            anchors { left: name.right; leftMargin: 24; right: enter.left; rightMargin: enter.width ? 14 : 0; verticalCenter: name.verticalCenter }
                            elide: Text.ElideMiddle
                            horizontalAlignment: Text.AlignRight
                            text: line.asks ? "enter again: yes · esc: no" : line.entry?.note ?? ""
                            color: line.asks ? root.c.acc : root.c.muted
                        }
                        Item {
                            id: enter
                            anchors { right: parent.right; rightMargin: 20; verticalCenter: name.verticalCenter }
                            width: line.game ? 0 : line.on ? line.clip ? 130 : cap.width : line.kind ? what.implicitWidth : 0; height: 24
                            Said { id: what; visible: !line.on; anchors.verticalCenter: parent.verticalCenter; text: line.kind; color: root.c.acc }
                            Key { id: cap; visible: line.on && !line.game && !line.clip; t: root.t; c: root.c; keys: ["enter"]; lit: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                            onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                            onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                        }
                        Row {       // of the clipboard
                            visible: line.on && !!line.clip
                            anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                            spacing: 8
                            Press { t: root.t; c: root.c; height: 32; text: line.clip?.pinned ? "let go" : "pin"; onClicked: Clipboard.pin(line.clip) }
                            Press { t: root.t; c: root.c; height: 32; width: 32; text: "×"; onClicked: Clipboard.remove(line.clip) }
                        }
                    }
                }
            }

            Row {
                x: 24
                anchors { bottom: parent.bottom; bottomMargin: 17 }
                spacing: 28
                Key { t: root.t; c: root.c; visible: Command.tab !== "keys" || Command.sum || Command.order; keys: ["enter"]; label: Command.sum || Command.tab === "clipboard" ? "copy" : "open"; lit: true }
                Key { t: root.t; c: root.c; keys: ["↑", "↓"]; label: "move" }
                Key { t: root.t; c: root.c; keys: ["alt", "1"]; label: "to 9" }
                Key { t: root.t; c: root.c; visible: !root.clips; keys: ["ctrl", "k"]; label: "all keys" }
                Key { t: root.t; c: root.c; visible: !root.clips; keys: [">"]; label: "commands" }
                Key { t: root.t; c: root.c; visible: root.clips; keys: ["ctrl", "p"]; label: "pin" }
                Key { t: root.t; c: root.c; visible: root.clips; keys: ["ctrl", "d"]; label: "delete" }
                Key { t: root.t; c: root.c; keys: ["esc"]; label: "close" }
            }
        }
    }
}
