import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// "find": a window that burns while it is open. A field, the rows with the chosen one across the whole paper, and the lists as words
// below. services/Command.qml finds and does things, this draws them and reads the keyboard.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool heads: Command.tab === "keys" && !Command.text      // the shortcuts stand in their groups
    readonly property bool small: Command.emoji      // one line each, without a picture
    readonly property bool keyed: Command.tab === "keys" && !small      // what it does, and the keys under it
    readonly property int shown: Command.home ? 3 : small ? 9 : keyed ? 7 : 6
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    readonly property var names: ({ clipboard: "clips", projects: "repos" })
    readonly property var acts: ({ lock: "lock", light: "light", dark: "moon", "wi-fi": "net", bluetooth: "bt", "night light": "moon", "do not disturb": "bell", "stay awake": "cup", "volume mute": "mute", "brightness up": "light",
        "brightness down": "light", timer: "clock", screenshot: "cam", record: "rec", colour: "drop", emoji: "face", "copy text": "find", wallpaper: "pic", theme: "eye", settings: "gear", sleep: "moon", "log out": "out", restart: "again", "shut down": "off" })
    readonly property color caret: c.steps ? c.acc : c.hot
    function kind(entry) { return entry?.id.split(":")[0] ?? "" }
    // The sign for what has no emblem of its own.
    function sign(entry) {
        const is = kind(entry), name = entry?.name.toLowerCase() ?? "";
        if (is === "file") return entry.app.emblem === "dolphin" ? "folder" : /\.(png|jpe?g|webp|gif|svg|avif)$/.test(name) ? "pic" : /\.(mp4|mkv|webm|mov|avi)$/.test(name) ? "film" : /\.(mp3|flac|ogg|wav)$/.test(name) ? "note" : "file";
        if (is === "do") return acts[entry.name] ?? "gear";
        return ({ project: "code", web: "globe", sum: "sum", timer: "clock", task: "plus", key: "key", clip: "clip" })[is] ?? "";
    }
    function word(entry) { return Command.tab !== "all" || Command.home ? "" : ({ app: "program", game: "game", file: entry?.app?.emblem === "dolphin" ? "folder" : "file", project: "repo", do: "action", key: "key", web: "web" })[kind(entry)] ?? "" }
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    // As large as the screen beside the bar: Hyprland may give the keys to a window under the pointer otherwise.
    anchors { left: true; right: true; top: true; bottom: true }
    margins.bottom: 64 * unit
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

    MouseArea { anchors.fill: parent; onClicked: root.visible = false }
    Item {
        width: 2000; height: 1440
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft

        Win {
            id: menu
            t: root.t; c: root.c
            active: true
            lively: Look.motion === "full" && !Busy.on
            title: "find"
            size: 80; head: 84; seed: 21
            x: 71; y: 289
            width: 856; height: 988
            MouseArea { parent: menu; z: -1; anchors.fill: parent; onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1) }
        }
        Item {        // as wide as the paper: the chosen row goes from edge to edge
            id: page
            x: menu.x + 6; y: menu.y + menu.head
            width: 844; height: 896

            // ---- what is asked
            TextInput {
                id: input
                x: 28; width: page.width - 56; height: 96
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.c.fg
                selectionColor: root.c.lit
                selectedTextColor: root.c.litFg
                font { family: root.t.fonts.display; pixelSize: 40 }
                // Does not blink: an open menu that nobody uses draws nothing.
                cursorDelegate: Item { Rectangle { x: 2; y: 5; width: 5; height: 48; color: root.caret } }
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
            Say { visible: !input.text; t: root.t; size: 30; x: 48; height: 96; verticalAlignment: Text.AlignVCenter; text: "a name, = 2+2 or > lock"; color: root.c.muted }

            // ---- the start: what is opened most
            Repeater {
                model: Command.home ? 8 : 0
                Item {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    visible: !!entry
                    x: 211 * (index % 4); y: 100 + 142 * Math.floor(index / 4)
                    width: 211; height: 142
                    Sheet { visible: tile.on; anchors { fill: parent; margins: 2 } fill: root.c.lit; seed: 11 }
                    AppSign { t: root.t; ink: tile.on ? root.c.litFg : root.c.acc; anchors.horizontalCenter: parent.horizontalCenter; y: 16; size: 68; app: tile.entry?.app ?? ({}) }
                    Say { t: root.t; size: 24; x: 10; y: 94; width: 191; horizontalAlignment: Text.AlignHCenter; text: tile.entry?.app.name.toLowerCase() ?? ""; color: tile.on ? root.c.litFg : root.c.fg }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                        onClicked: if (tile.entry) Command.run(tile.entry)
                    }
                }
            }
            Head { visible: Command.home; t: root.t; c: root.c; x: 28; y: 394; width: page.width - 56; text: Command.about === "play" ? "games" : "open windows" }
            Say { t: root.t; visible: !Command.rows.length; size: 30; x: 28; y: Command.home ? 474 : 130; width: page.width - 56; text: Command.home ? "no window is open" : Command.empty; color: root.c.muted }

            // ---- the rows
            Item {
                y: Command.home ? 460 : 100
                width: page.width; height: Command.home ? 312 : 674
                clip: true
                Column {
                    Repeater {
                        model: 9
                        Item {
                            id: line
                            required property int index
                            readonly property int place: index + root.first
                            readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                            readonly property var copied: entry?.clip ?? null
                            readonly property bool on: place === root.row
                            readonly property bool asks: !!entry && Command.armed === entry.id
                            readonly property string group: root.heads && entry && (!index || Command.rows[place - 1]?.group !== entry.group) ? entry.group ?? "" : ""
                            readonly property int above: group ? 44 : 0
                            readonly property int high: root.small ? 74 : root.keyed ? 72 : Command.home ? 104 : 112
                            readonly property color ink: on ? root.c.litFg : root.c.fg
                            readonly property color soft: on ? root.c.litFg : root.c.muted
                            readonly property string name: !entry ? "" : /^(app|do)/.test(entry.id) ? entry.name.toLowerCase() : entry.name
                            readonly property string note: entry?.note ?? ""
                            readonly property string word: root.word(entry)      // what it is; the note is under the name then, in the chosen row
                            visible: !!entry
                            width: page.width; height: high + above
                            Big { t: root.t; visible: line.group; size: 24; x: 28; y: 6; text: line.group; color: root.c.fg }
                            Sheet { visible: line.on || over.containsMouse; y: line.above; width: parent.width; height: line.high; off: 1.4; seed: 5; fill: line.on ? root.c.lit : root.c.ghost }
                            MouseArea {
                                id: over
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                                onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                                onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                            }
                            Say { t: root.t; visible: !root.small && !root.keyed; size: 18; x: 8; y: 6; text: line.index + 1; color: line.soft }
                            Item {
                                visible: !root.small && !root.keyed
                                x: 28; anchors.verticalCenter: parent.verticalCenter
                                width: 48; height: 48
                                Sign { id: own; visible: name && !shot.visible; name: root.sign(line.entry); size: 46; ink: line.on ? root.c.litFg : root.c.acc }
                                AppSign { visible: !own.name; t: root.t; size: 48; ink: own.ink; app: line.entry?.app ?? ({}) }
                                Image { id: shot; visible: status === Image.Ready; anchors { fill: parent; margins: -12 } source: line.copied?.picture ?? ""; sourceSize.height: 144; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                            }
                            Item {
                                id: what
                                x: root.small || root.keyed ? 28 : 100; y: line.above
                                width: end.x - x - 20; height: line.high
                                readonly property bool two: line.on && (line.asks || line.word && line.note) && !root.small && !root.keyed
                                Big { id: loud; t: root.t; visible: line.on && !root.small && !root.keyed && !line.copied && implicitWidth <= parent.width; size: 34; y: parent.two ? 14 : Math.round((parent.height - height) / 2); width: parent.width; text: line.name; color: line.ink }
                                Say { t: root.t; visible: !loud.visible; size: root.keyed ? 28 : 30; y: parent.two ? 18 : Math.round((parent.height - height) / 2); width: parent.width; wrapMode: line.copied ? Text.Wrap : Text.NoWrap; maximumLineCount: 2; text: line.name; color: line.ink }
                                Say { t: root.t; visible: parent.two; size: 24; y: 62; width: parent.width; elide: /^(file|project)$/.test(root.kind(line.entry)) ? Text.ElideMiddle : Text.ElideRight; text: line.asks ? "enter again: yes, esc: no" : line.note; color: line.ink }
                            }
                            Item {
                                id: end
                                x: page.width - width - 28; y: line.above
                                width: keys.visible ? 126 : pin.visible ? 32 : says.text ? says.width : 0; height: line.high
                                Say { id: says; t: root.t; size: 26; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: line.copied ? "" : line.word || line.note; elide: /^(file|project)$/.test(root.kind(line.entry)) ? Text.ElideMiddle : Text.ElideRight; color: line.soft; width: Math.min(implicitWidth, 390) }
                                Sign { id: pin; visible: !!line.copied?.pinned && !line.on; name: "pin"; ink: root.c.acc; size: 32; anchors.verticalCenter: parent.verticalCenter }
                                Row {
                                    id: keys
                                    visible: !!line.copied && line.on
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6
                                    Press { t: root.t; c: root.c; width: 60; sign: "pin"; on: line.copied?.pinned ?? false; onClicked: Clipboard.pin(line.copied) }
                                    Press { t: root.t; c: root.c; width: 60; sign: "x"; onClicked: Clipboard.remove(line.copied) }
                                }
                            }
                        }
                    }
                }
            }

            // ---- the lists, as words
            Sheet { x: 28; y: 782; width: page.width - 56; height: 4; off: 0.8; seed: 2; fill: root.c.line }
            Row {
                x: 14; y: 794
                spacing: Math.max(0, Math.floor((page.width - 28 - whole) / 7))
                readonly property real whole: { let sum = 0; for (const one of children) if (one.modelData) sum += one.width; return sum }
                Repeater {
                    model: Command.tabs
                    Item {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: called.implicitWidth + 30; height: 52
                        Sheet { visible: tab.on || near.containsMouse; anchors.fill: parent; fill: tab.on ? root.c.lit : root.c.ghost; seed: 7 }
                        Say { id: called; t: root.t; size: 25; anchors.centerIn: parent; text: root.names[tab.modelData] ?? tab.modelData; color: tab.on ? root.c.litFg : root.c.fg }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                    }
                }
            }
            Say { id: which; t: root.t; size: 22; x: 28; y: 854; text: Command.sum || Command.order || Command.emoji || Command.task ? Command.about + ": " : ""; color: root.c.fg }
            Say { t: root.t; size: 22; x: 28 + which.width; y: 854; width: page.width - 56 - which.width - (clear.visible ? clear.width + 16 : 0); text: Command.tab === "clipboard" ? Clipboard.rule : Command.text ? `${Command.rows.length || "none"} found, enter opens` : "tab: next list, ctrl k: keys"; color: root.c.muted }
            Press { id: clear; visible: Command.tab === "clipboard" && Clipboard.items.length > 0; t: root.t; c: root.c; size: 22; anchors { right: parent.right; rightMargin: 28 } y: 850; height: 40; text: "clear"; onClicked: Clipboard.forget() }
        }
    }
}
