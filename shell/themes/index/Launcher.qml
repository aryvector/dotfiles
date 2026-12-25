import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "skin.js" as Skin
import "words.js" as Words

// The launcher: the index of the machine. services/Command.qml finds and does things, this draws them and reads the keys.
// 1440 units are the screen's height.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 1280)
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real tall: (screen?.height ?? 1440) / unit
    readonly property real bars: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000) / unit
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool games: Games.all > 0
    readonly property bool keys: Command.tab === "keys" && !Command.order
    readonly property int shown: !Command.home ? keys ? 14 : 16 : games ? 3 : 4
    readonly property real top: !Command.home ? 168 : games ? 562 : 434       // of the rows, and how high one is
    readonly property real pitch: !Command.home ? 58 : games ? 42 : 44
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))
    onShownChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))
    // Super+letter, from hypr/summon.lua.
    readonly property var letters: ({ brave: "b", kitty: "t", dolphin: "e", code: "c", editor: "n", steam: "g", heroic: "h", blender: "r", obs: "o", mpv: "m", bitwarden: "k", claude: "i" })
    // "2 open · 1 home": what is open of an app, and where the last one is.
    function open(app) {
        const found = [].concat(...Windows.teams.map(team => team.windows.map(w => ({ team, w })))).filter(({ w }) => { const a = Apps.of(w); return app.emblem ? a.emblem === app.emblem : a.name === app.name })
            .sort((a, b) => Windows.age(a.w) - Windows.age(b.w));
        return found.length ? `${found.length > 1 ? found.length + " open" : "open"} · ${Windows.called(found[0].team)}` : "";
    }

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
            // For tools/check-launch.py, the same as menu's.
            IpcHandler {
                target: "command"
                function state(): string {
                    const entry = Command.tiles[Command.sel] ?? Command.rows[root.row];
                    return JSON.stringify({ open: root.visible, tab: Command.tab, query: Command.query, tiles: Command.tiles.length, rows: Command.rows.length, sel: Command.sel, first: root.first,
                        id: entry?.id ?? "", armed: Command.armed, said: Command.word ? Command.word.name + ": " + Command.word.says : "", empty: Command.empty,
                        listed: Command.rows.slice(0, 200).map(row => row.id), about: Command.about, notes: Command.tab === "keys" ? Command.rows.map(row => row.note + " = " + row.name) : [] });
                }
                function ask(): string {
                    Command.run({ id: "test", ask: true, run: () => Command.say("test", "ran") });
                    return Command.armed + " " + (Command.word?.name ?? "");
                }
                function sum(text: string): string { return Calc.calculate(text) }
                function search(text: string, many: int): string {
                    const entries = Array.from({ length: many }, (_, i) => Object.assign({}, Command.apps[i % Command.apps.length], { id: "app:" + i }));
                    const from = Date.now();
                    for (let i = 0; i < 20; i++) Command.filter(entries, text.split(" "));
                    return ((Date.now() - from) / 20).toFixed(2);
                }
            }
        }
    }

    Item {
        width: root.wide
        height: root.tall
        scale: root.unit
        transformOrigin: Item.TopLeft

        // The bars stay as they are.
        Rectangle { y: root.over ? 0 : 52 * root.bars; width: parent.width; height: root.tall - (root.over ? 0 : 108 * root.bars); color: root.s.bg; opacity: root.s.light ? 0.8 : 0.65 }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Frame {
            id: page
            // Beside it stands control, see "guest" in Panel.qml.
            x: Math.max(20, Math.min(330, root.wide - 660 - width)); y: 120
            width: 1240; height: 1200
            s: root.s
            crumbs: [Quickshell.env("USER"), "launcher", ...(Command.tab === "all" ? [] : [Command.tab])]
            note: "super + space"
            closes: true
            onClosed: root.visible = false
            MouseArea { z: -1; anchors.fill: parent }

            // ---- what is asked
            Mono { x: 28; height: 66; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; font.pixelSize: 22; text: ">" }
            TextInput {
                id: input
                x: 55
                width: parent.width - 83; height: 66
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.s.fg
                selectionColor: root.s.acc
                selectedTextColor: root.s.onSlab
                font { family: root.s.mono; pixelSize: 22 }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item { width: 14; Rectangle { x: 1; anchors { bottom: parent.bottom; bottomMargin: 2 } width: 13; height: 3; color: root.s.accText } }
                Keys.onPressed: event => {
                    if (Command.pick(event, root.first, root.shown)) return;
                    const ctrl = event.modifiers & Qt.ControlModifier, clip = Command.rows[root.row]?.clip;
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
                    case Qt.Key_K: if (ctrl) Command.show("keys"); else event.accepted = false; break;
                    case Qt.Key_P: if (ctrl && clip) Clipboard.pin(clip); else event.accepted = false; break;
                    case Qt.Key_Delete: if (clip && !input.selectedText && input.cursorPosition === input.length) Clipboard.remove(clip); else event.accepted = false; break;
                    default: event.accepted = false;
                    }
                }
            }
            Mono { visible: !input.text; x: 82; height: 66; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 22; text: "an app, a window, a file, a project, a sum" }
            Rectangle { y: 66; width: parent.width; height: 2; color: root.s.fg }

            Row {
                x: 28; y: 86
                spacing: 8
                Repeater {
                    model: Command.tabs
                    Pill { required property string modelData; s: root.s; text: modelData; on: modelData === Command.tab; onClicked: Command.tab = modelData }
                }
            }

            // ---- the apps used most
            Section { visible: Command.home; x: 28; y: 138; width: parent.width - 56; s: root.s; title: "apps"; count: "super + the letter, from anywhere"; link: true; onOpened: Command.show("apps") }
            Repeater {
                model: 8
                Item {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    readonly property string where: entry ? root.open(entry.app) : ""
                    visible: !!entry
                    x: 28 + index % 2 * 610; y: 168 + Math.floor(index / 2) * 56
                    width: 570; height: 56
                    Rectangle { anchors.fill: parent; visible: tile.on; color: Qt.alpha(root.s.acc, 0.1) }
                    Key { visible: text; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 34; s: root.s; text: root.letters[tile.entry?.app.emblem] ?? "" }
                    Tile { x: 60; anchors.verticalCenter: parent.verticalCenter; s: root.s; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                    Serif { x: 118; width: parent.width - 126 - say.implicitWidth - 20; height: 55; verticalAlignment: Text.AlignVCenter; s: root.s; text: tile.entry?.app.name.toLowerCase() ?? "" }
                    Mono { id: say; anchors { right: parent.right; rightMargin: 8 } height: 55; verticalAlignment: Text.AlignVCenter; s: root.s; color: tile.on ? root.s.accText : root.s.muted; font.pixelSize: 16; text: tile.where || (tile.on ? "enter → start" : "—") }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                        onClicked: Command.run(tile.entry)
                    }
                }
            }

            // ---- the rule of the clipboard, beside the tabs
            Pill { visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); anchors { right: parent.right; rightMargin: 30 } y: 86; s: root.s; text: "clear"; onClicked: Clipboard.forget() }

            // ---- what was found; at home the games played last or the open windows
            Section {
                visible: Command.home ? Command.rows.length > 0 : true
                x: 28; y: Command.home ? 404 : 138
                width: parent.width - 56
                s: root.s
                title: Command.home && Command.about === "play" ? "games" : Command.tab === "clipboard" && !Command.order ? Clipboard.rule : Command.about
                link: Command.home && Command.about === "play"
                count: Command.home ? link ? `${cards.names.length} ${cards.names.length === 1 ? "launcher" : "launchers"} · ${Games.all} ${Games.all === 1 ? "game" : "games"}` : "" : !Command.rows.length ? "nothing" : Command.rows.length > root.shown ? `${root.row + 1} of ${Command.rows.length}` : String(Command.rows.length)
                lit: Command.rows.length > 0
                onOpened: Command.show("play")
            }
            Repeater {
                model: 16
                Item {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                    readonly property bool on: place === root.row
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property var clip: entry?.clip ?? null
                    readonly property string sort: ({ app: "program", window: "window", do: "action", key: "key", game: "game", file: "file", project: "project", web: "web" })[entry?.id.split(":")[0] ?? ""] ?? ""
                    // In "keys" a heading where the group changes; every one above pushes the row down.
                    readonly property bool head: root.keys && !!entry && (index === 0 || entry.group !== Command.rows[place - 1]?.group)
                    readonly property int heads: { if (!root.keys) return 0; let n = 0; for (let i = root.first; i <= place; i++) if (i === root.first || Command.rows[i]?.group !== Command.rows[i - 1]?.group) n++; return n }
                    visible: !!entry
                    x: 28; y: root.top + root.pitch * index + 36 * heads
                    width: page.width - 60; height: root.pitch
                    Mono { visible: line.head; y: -28; s: root.s; color: root.s.accText; font.letterSpacing: 1.2; text: line.entry?.group ?? "" }
                    Rectangle { anchors.fill: parent; visible: line.on; color: Qt.alpha(root.s.acc, 0.1) }
                    Key { visible: !!line.entry?.run && line.index < 9; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 34; s: root.s; ink: line.on ? root.s.accText : root.s.muted; edge: line.on ? root.s.acc : root.s.line; text: line.index + 1 }
                    Tile { visible: !!line.entry?.app; x: 60; anchors.verticalCenter: parent.verticalCenter; s: root.s; on: line.on; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                    Mono { visible: !!line.entry && !line.entry.app && !line.clip?.picture; x: 60; width: 40; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; font.pixelSize: 22; text: ({ clip: ":", key: "·", sum: "=" })[line.entry?.id.split(":")[0] ?? ""] ?? "!" }
                    Serif {
                        visible: !line.entry?.plain
                        x: 118
                        width: note.x - x - 24; height: parent.height - 1
                        verticalAlignment: Text.AlignVCenter
                        s: root.s
                        font.pixelSize: line.entry?.id === "sum" ? 34 : 22
                        text: line.entry && !line.entry.plain ? line.entry.name + (line.asks ? "?" : "") : ""
                    }
                    // A text to read, not a name.
                    Mono { visible: !!line.entry?.plain; x: line.clip?.picture ? 190 : 118; width: note.x - x - 24; height: parent.height - 1; verticalAlignment: Text.AlignVCenter; s: root.s; text: line.entry?.plain ? line.entry.name : "" }
                    Mono {
                        id: note
                        anchors { right: parent.right; rightMargin: line.clip ? 190 : Command.tab === "all" && !Command.home && line.sort ? 104 : 8 }
                        width: Math.min(implicitWidth, 540); height: parent.height - 1
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideMiddle
                        s: root.s
                        color: line.on ? root.s.accText : root.s.muted
                        font.pixelSize: 16
                        text: line.asks ? "enter again → yes · esc → no" : line.entry?.note ?? ""
                    }
                    // What it is, where the sorts are mixed.
                    Mono { visible: Command.tab === "all" && !Command.home; anchors { right: parent.right; rightMargin: 8 } width: 80; height: parent.height - 1; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; s: root.s; color: line.on ? root.s.accText : root.s.muted; text: line.sort }
                    Rectangle {
                        visible: !!line.clip?.picture
                        x: 60; anchors.verticalCenter: parent.verticalCenter
                        width: 112; height: 48
                        color: root.s.tile
                        border { width: 1; color: root.s.muted }
                        Image { anchors { fill: parent; margins: 1 } source: line.clip?.picture ?? ""; sourceSize.height: 160; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                        onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                        onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                    }
                    Row {
                        visible: !!line.clip
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Pill { s: root.s; on: line.clip?.pinned ?? false; text: line.clip?.pinned ? "pinned" : "pin"; onClicked: Clipboard.pin(line.clip) }
                        Pill { s: root.s; text: "delete"; onClicked: Clipboard.remove(line.clip) }
                    }
                }
            }
            Serif { visible: !Command.rows.length && !Command.home; x: 28; y: 190; width: parent.width - 56; s: root.s; color: root.s.muted; font.pixelSize: 27; text: Command.empty + "." }

            // ---- the launchers
            Row {
                id: cards
                visible: Command.home && root.games
                x: 28; y: 448
                spacing: 12
                readonly property var names: Object.keys(Games.counts)
                Repeater {
                    model: parent.names
                    Rectangle {
                        id: card
                        required property string modelData
                        readonly property var last: Games.list.find(game => game.launcher === modelData && game.last) ?? null
                        width: (page.width - 60 - 12 * (parent.names.length - 1)) / parent.names.length; height: 106
                        color: root.s.bg
                        border { width: 1; color: over.containsMouse ? root.s.acc : root.s.line }
                        Mono { x: 16; y: 14; s: root.s; font.bold: true; text: card.modelData }
                        Serif {
                            x: 16; y: 40
                            width: parent.width - 32
                            s: root.s
                            color: root.s.muted
                            font.pixelSize: 17
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            text: `${Games.counts[card.modelData]} ${Games.counts[card.modelData] === 1 ? "game" : "games"}. ` + (card.last ? `last played: ${card.last.name}${card.last.hours ? `, ${card.last.hours} h` : ""}.` : "nothing played yet.")
                        }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { Command.show("play"); Command.query = card.modelData } }
                    }
                }
            }

            // ---- the last projects, the last texts that were copied, and the keys to know. For the mouse: the keys have the sections above.
            Column {
                id: below
                visible: Command.home
                x: 28; y: Command.rows.length ? root.top + root.pitch * Math.min(root.shown, Command.rows.length) + 12 : 404
                width: parent.width - 56
                spacing: 12
                component Bit: Item {
                    id: bit
                    property var entry: null
                    property string lead
                    property string kind
                    visible: !!entry
                    width: below.width; height: root.games ? 38 : 42
                    Rectangle { anchors.fill: parent; visible: bitOver.containsMouse; color: Qt.alpha(root.s.acc, 0.1) }
                    Mono { x: 8; height: parent.height - 1; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: bit.lead }
                    Serif { visible: !bit.entry?.plain; x: 118; width: about.x - x - 24; height: parent.height - 1; verticalAlignment: Text.AlignVCenter; s: root.s; text: bit.entry?.name ?? "" }
                    Mono { visible: !!bit.entry?.plain; x: 118; width: about.x - x - 24; height: parent.height - 1; verticalAlignment: Text.AlignVCenter; s: root.s; text: bit.entry?.name ?? "" }
                    Mono { id: about; anchors { right: parent.right; rightMargin: 8 } width: Math.min(implicitWidth, 540); height: parent.height - 1; verticalAlignment: Text.AlignVCenter; elide: Text.ElideMiddle; s: root.s; color: bitOver.containsMouse ? root.s.accText : root.s.muted; font.pixelSize: 16; text: bit.kind }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                    MouseArea { id: bitOver; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(bit.entry) }
                }
                Column {
                    visible: Command.projects.length > 0
                    Section { width: below.width; s: root.s; title: "projects"; count: `the last ${Math.min(3, Command.projects.length)} of ${Command.projects.length}`; link: true; onOpened: Command.show("projects") }
                    Repeater { model: 3; Bit { required property int index; entry: Command.home ? Command.projects[index] ?? null : null; lead: "~/"; kind: (entry?.note ?? "").replace(/^~\//, "") } }
                }
                Column {
                    visible: Command.clips.length > 0
                    Section { width: below.width; s: root.s; title: "clipboard"; count: `the last ${Math.min(3, Command.clips.length)} of ${Command.clips.length}`; link: true; onOpened: Command.show("clipboard") }
                    Repeater { model: 3; Bit { required property int index; entry: Command.home ? Command.clips[index] ?? null : null; lead: index ? "" : "last"; kind: entry ? Words.kind(entry.name) : "" } }
                }
                Column {
                    spacing: 12
                    Section { width: below.width; s: root.s; title: "keys"; count: "the whole list: ctrl + k"; link: true; onOpened: Command.show("keys") }
                    Grid {
                        columns: 2
                        rowSpacing: 10
                        Repeater {
                            model: [[["super", "tab"], "letters on every window"], [["super", "v"], "the clipboard"], [["super", "b"], "an app by its letter"], [["super", "a"], "notes"], [["super", "shift", "a"], "stay awake: no lock, no sleep"], [["super", "l"], "lock"]].slice(0, root.games ? 4 : 6)
                            Item {
                                id: hint
                                required property var modelData
                                width: 610; height: 24
                                Row { spacing: 8; Repeater { model: hint.modelData[0]; Key { required property string modelData; s: root.s; text: modelData } } }
                                Mono { x: 210; height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: hint.modelData[1] }
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: 40
                color: root.s.strip
                Rectangle { width: parent.width; height: 1; color: root.s.line }
                Row {
                    anchors { right: parent.right; rightMargin: 12 }
                    y: 8
                    spacing: 8
                    Key { s: root.s; text: "ctrl k" }
                    Mono { height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; font.pixelSize: 16; text: "all keys" }
                }
                Row {
                    x: 12; y: 8
                    spacing: 8
                    Repeater {
                        model: Command.tab === "clipboard" ? [["enter", "copy"], ["ctrl p", "pin"], ["del", "delete"], ["alt 1–9", "that row"], ["esc", "close"]] : [["↑↓", "move"], ["enter", "open"], ["tab", "next section"], ["alt 1–9", "that row"], ["esc", "close"]]
                        Row {
                            id: foot
                            required property var modelData
                            spacing: 8
                            rightPadding: 16
                            Key { s: root.s; text: foot.modelData[0] }
                            Mono { height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: foot.modelData[1] }
                        }
                    }
                }
            }
        }
    }
}
