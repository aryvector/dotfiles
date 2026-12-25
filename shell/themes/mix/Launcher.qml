import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// Command: the launcher, a column that stands in her hair, left of the face; the settings stand on the other side. services/Command.qml finds and does things,
// this draws them and reads the keys.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    // What is typed shows its four best, with everything else at hand below. Going further down makes room for the whole list.
    readonly property int shown: Command.home ? 5 : Command.tab === "all" && !Command.sum && !Command.order && row < 4 ? 4 : Command.tab === "clipboard" ? 13 : 14
    readonly property bool heads: Command.tab === "keys" && !Command.text      // the shortcuts stand in their groups
    readonly property int list: Command.home ? 480 : 102      // where the rows begin
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    // As large as the screen beside the bar: Hyprland may give the keys to a window under the pointer otherwise.
    anchors { left: true; right: true; top: true; bottom: true }
    margins.bottom: 64 * unit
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

    component Said: Mono { t: root.t; color: root.c.muted; font.pixelSize: 15 }
    // "// play", and more about it at the other end, over a dashed rule.
    component Head: Item {
        property string text
        property string more
        width: 640; height: 40
        Said { text: "// " + parent.text; font.letterSpacing: 1.2 }
        Said { anchors.right: parent.right; text: parent.more; font.letterSpacing: 1.2; textFormat: Text.StyledText }
        Dashes { y: 28; width: parent.width; height: 1; color: root.c.line }
    }

    MouseArea { anchors.fill: parent; onClicked: root.visible = false }
    Item {
        x: 60 * root.unit; y: x
        width: 700; height: 1296
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { width: 700; height: 1296; color: root.c.bg; border { width: 2; color: root.c.fg } }
        MouseArea { anchors.fill: parent; onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1) }

        // ---- what is asked
        Item {
            width: 700; height: 102
            Mono { id: arrow; t: root.t; x: 30; anchors.verticalCenter: parent.verticalCenter; text: ">"; color: root.c.muted; font.pixelSize: 40 }
            TextInput {
                id: input
                anchors { left: arrow.right; leftMargin: 18; right: found.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.c.fg
                selectionColor: root.c.acc
                selectedTextColor: root.t.dark.onAcc
                font { family: root.t.fonts.mono; pixelSize: 40; bold: true }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item { Rectangle { x: 2; y: input.height - 14; width: input.cursorPosition === input.length ? 24 : 3; height: input.cursorPosition === input.length ? 6 : 0; color: root.c.cursor } Rectangle { visible: input.cursorPosition < input.length; width: 3; height: input.height; color: root.c.cursor } }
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
            Serif { t: root.t; visible: !input.text; anchors { left: arrow.right; leftMargin: 52; verticalCenter: parent.verticalCenter } text: "a name, a window, a file, = 2+2 or > lock"; color: root.c.muted; font { pixelSize: 21; italic: true } }
            Said { id: found; anchors { right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter } textFormat: Text.StyledText; text: input.text ? `<font color="${root.c.fg}">${Command.rows.length || "none"}</font> found` : !Command.home ? Command.about : "" }
            Rectangle { y: 100; width: parent.width; height: 2; color: root.c.fg }
        }

        // ---- the lists
        Row {
            x: 30; y: 1196
            spacing: 24
            Repeater {
                model: Command.tabs
                Mono {
                    id: tab
                    required property string modelData
                    readonly property bool on: modelData === Command.tab
                    t: root.t
                    text: modelData
                    color: on ? root.c.fg : root.c.muted
                    font.bold: on
                    Rectangle { visible: tab.on; y: 26; width: parent.width; height: 4; color: root.c.acc }
                    MouseArea { anchors { fill: parent; margins: -10 } onClicked: Command.tab = tab.modelData }
                }
            }
        }

        // ---- the apps used most
        Head { visible: Command.home; x: 30; y: 122; text: "apps"; more: "most used" }
        Grid {
            visible: Command.home
            x: 30; y: 162
            columns: 4
            spacing: 12
            Repeater {
                model: 8
                Rectangle {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    opacity: entry ? 1 : 0
                    width: 151; height: 122
                    color: on ? root.c.fg : "transparent"
                    border { width: on ? 0 : 1; color: root.c.line }
                    Rectangle { visible: tile.on; width: 8; height: parent.height; color: root.c.acc }
                    Emblem { x: 18; y: 16; width: 56; height: 56; t: root.t; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                    Mono { t: root.t; x: 18; y: 86; width: 125; text: tile.entry?.app.name.toLowerCase() ?? ""; color: tile.on ? root.c.bg : root.c.fg; font.bold: true }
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
            visible: Command.home
            x: 30; y: 440
            text: Command.about === "play" ? "games" : Command.about
            more: Command.about === "play" ? `<font color="${root.c.fg}">${Games.all}</font> on ${Object.keys(Games.counts).length} launcher${Object.keys(Games.counts).length === 1 ? "" : "s"}` : "last used"
        }
        Serif { t: root.t; visible: !Command.rows.length; x: 30; y: Command.home ? 484 : 124; text: Command.home ? "no window is open" : Command.empty; color: root.c.muted; font { pixelSize: 22; italic: true } }
        Column {
            x: 2; y: root.list
            Repeater {
                model: 14
                Rectangle {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                    readonly property bool on: place === root.row
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property var clip: entry?.clip ?? null
                    readonly property string group: root.heads && entry && (!index || Command.rows[place - 1]?.group !== entry.group) ? entry.group : ""
                    readonly property string kind: Command.tab !== "all" || Command.home || !entry ? "" : ({ app: "program", window: "window", game: "game", file: "file", project: "project", do: "action", key: "shortcut", web: "web" })[entry.id.split(":")[0]] ?? ""
                    visible: !!entry
                    width: 696; height: (root.heads ? 60 : 74) + above
                    readonly property int above: group ? 40 : 0
                    color: "transparent"
                    Mono { t: root.t; visible: line.group; x: 28; y: 14; text: "// " + line.group; color: root.c.acc; font { pixelSize: 15; letterSpacing: 1.2 } }
                    Rectangle { visible: line.on; y: line.above; width: parent.width; height: parent.height - y; color: root.c.fg }
                    Rectangle { visible: line.on; y: line.above; width: 8; height: parent.height - y; color: root.c.acc }
                    Mono { t: root.t; visible: line.index < 9; x: 11; y: line.above + 5; text: line.index + 1; color: line.on ? root.c.back : root.c.muted; font.pixelSize: 13 }
                    Image { id: shot; visible: status === Image.Ready; x: 30; y: 6; width: 150; height: 62; source: line.clip?.picture ?? ""; sourceSize.height: 124; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    Dashes { visible: !line.on; y: line.height - 1; width: parent.width; height: 1; color: root.c.line }
                    Emblem { visible: !!line.entry?.app; x: 30; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: line.above / 2 } width: 48; height: 48; t: root.t; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                    Mono {
                        id: name
                        t: root.t
                        x: line.entry?.app ? 94 : shot.visible ? 198 : 30
                        anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: line.above / 2 }
                        width: Math.min(implicitWidth, line.width - x - 28 - Math.min(note.implicitWidth, line.kind ? 150 : 230) - 18 - (line.clip ? 150 : 76) - (line.kind && !line.on ? 20 : 0))
                        text: !line.entry ? "" : (/^(app|do)/.test(line.entry.id) ? line.entry.name.toLowerCase() : line.entry.name) + (line.asks ? "?" : "")
                        color: line.on ? root.c.bg : root.c.fg
                        font { pixelSize: line.entry?.plain ? 19 : 22; bold: !line.entry?.plain }
                    }
                    Serif {
                        id: note
                        t: root.t
                        anchors { left: name.right; leftMargin: 18; right: enter.left; rightMargin: 14; verticalCenter: name.verticalCenter }
                        elide: Text.ElideMiddle
                        horizontalAlignment: line.entry?.app ? Text.AlignLeft : Text.AlignRight
                        text: line.asks ? "enter again: yes · esc: no" : line.entry?.note ?? ""
                        color: line.asks ? root.c.acc : line.on ? root.c.back : root.c.muted
                    }
                    Item {
                        id: enter
                        anchors { right: parent.right; rightMargin: 28; verticalCenter: name.verticalCenter }
                        width: line.clip ? (line.on ? 132 : 0) : line.on ? 58 : line.kind ? what.implicitWidth : 0; height: 26
                        Mono { id: what; t: root.t; visible: !line.on; anchors.verticalCenter: parent.verticalCenter; text: line.kind; color: root.c.muted; font.pixelSize: 14 }
                        Rectangle { visible: line.on && !line.clip; anchors.fill: parent; color: "transparent"; border { width: 1; color: root.c.bg } Mono { t: root.t; anchors.centerIn: parent; text: "enter"; color: root.c.bg; font { pixelSize: 14; bold: true } } }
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
                        anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Press { t: root.t; c: root.c; height: 34; text: line.clip?.pinned ? "let go" : "pin"; onClicked: Clipboard.pin(line.clip) }
                        Press { t: root.t; c: root.c; height: 34; width: 34; text: "×"; onClicked: Clipboard.remove(line.clip) }
                    }
                }
            }
        }

        Item {
            visible: Command.tab === "clipboard" && !Command.sum && !Command.order
            x: 30; y: 1106
            width: 640; height: 60
            Said { anchors.verticalCenter: parent.verticalCenter; text: Clipboard.rule }
            Press { visible: Clipboard.items.length > 0; t: root.t; c: root.c; anchors { right: parent.right; verticalCenter: parent.verticalCenter } height: 34; text: "clear"; onClicked: Clipboard.forget() }
        }
        // ---- what else is at hand. Each stands where it always stands, and leaves when the list above needs its place.
        component Shelf: Column {
            property bool some: true
            visible: Command.tab === "all" && !Command.sum && !Command.order && some && y >= root.list + 74 * Math.min(root.shown, Command.rows.length) + 16
            x: 30
            width: 640
        }
        component Thing: Item {
            id: thing
            required property var modelData
            property bool code: false
            width: 640; height: 40
            Rectangle { visible: over.containsMouse; anchors { fill: parent; leftMargin: -10; rightMargin: -10 } color: root.c.ghost }
            Said { id: about; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 380); elide: Text.ElideMiddle; text: thing.modelData.note ?? "" }
            Serif { visible: !thing.code; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: parent.width - about.width - 20; text: thing.modelData.name; color: root.c.fg; font.pixelSize: 19 }
            Mono { visible: thing.code; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: parent.width - about.width - 20; text: thing.modelData.name; color: root.c.fg }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(thing.modelData) }
        }
        Shelf {
            y: 420
            some: Games.all > 0 && !Command.home
            Head { text: "games"; more: "last played" }
            Row {
                topPadding: 2; bottomPadding: 10
                spacing: 12
                Repeater {
                    model: Games.all ? ["steam", "heroic", "lutris", "faugus"].filter(name => Games.counts[name]) : []
                    Rectangle {
                        required property string modelData
                        width: 151; height: 148
                        color: "transparent"
                        border { width: 1; color: root.c.line }
                        Emblem { x: 12; y: 12; width: 72; height: 72; t: root.t; app: parent.modelData === "faugus" ? { emblem: "", name: "faugus", icon: "io.github.Faugus.faugus-launcher" } : { emblem: parent.modelData, name: parent.modelData } }
                        Mono { t: root.t; x: 12; y: 93; text: parent.modelData; color: root.c.fg; font { pixelSize: 17; bold: true } }
                        Said { x: 12; y: 119; text: Games.counts[parent.modelData] + (Games.counts[parent.modelData] === 1 ? " game" : " games") }
                    }
                }
            }
            Repeater { model: Command.open ? Command.games.slice(0, 2) : []; Thing {} }
        }
        Shelf {
            y: 731
            some: Command.projects.length > 0
            Head { text: "jump to"; more: "a project, in the editor" }
            Repeater { model: Command.open ? Command.projects.slice(0, 3) : []; Thing {} }
        }
        Shelf {
            y: 911
            some: Command.clips.length > 0
            Head { text: "clipboard"; more: `<font color="${root.c.fg}">${Math.min(3, Command.clips.length)}</font> of ${Command.clips.length}` }
            Repeater { model: Command.open ? Command.clips.slice(0, 3) : []; Thing { code: true } }
        }
        Shelf {
            readonly property var next: Todo.next ?? Todo.tasks[0] ?? null
            y: 1091
            some: !!next
            Head { text: "to do"; more: `<font color="${root.c.fg}">${Todo.tasks.length}</font> left` }
            Serif { t: root.t; width: 640; height: 40; verticalAlignment: Text.AlignVCenter; text: parent.next?.what ?? ""; color: root.c.muted; font { pixelSize: 19; italic: true } }
        }

        Row {
            x: 30; y: 1248
            spacing: Command.tab === "clipboard" ? 14 : 20
            Key { t: root.t; c: root.c; visible: Command.tab !== "keys" || Command.sum || Command.order; keys: ["enter"]; label: Command.sum || Command.tab === "clipboard" ? "copy" : "run" }
            Key { t: root.t; c: root.c; keys: ["tab"]; label: "next list" }
            Key { t: root.t; c: root.c; visible: Command.tab !== "clipboard"; keys: ["ctrl k"]; label: "keys" }
            Key { t: root.t; c: root.c; visible: Command.tab === "clipboard"; keys: ["ctrl p"]; label: "pin" }
            Key { t: root.t; c: root.c; visible: Command.tab === "clipboard"; keys: ["ctrl d"]; label: "delete" }
            Key { t: root.t; c: root.c; visible: Command.tab !== "clipboard"; keys: ["alt 1"]; label: "to 9" }
            Key { t: root.t; c: root.c; keys: ["esc"]; label: "close" }
        }
    }
}
