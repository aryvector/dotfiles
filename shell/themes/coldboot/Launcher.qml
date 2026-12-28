import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// The Applications menu, open: a blue strip at its side, a field, thick icons with names, and below them the lists as keys that
// stay pressed in. services/Command.qml finds and does things, this draws them and reads the keyboard.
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
    readonly property int shown: Command.home ? 4 : small ? 9 : keyed ? 6 : 7
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    readonly property var names: ({ clipboard: "clips", projects: "repos" })
    readonly property var signs: ({ apps: "s-apps", play: "s-pad", files: "s-folder", clipboard: "s-clip", keys: "s-key", projects: "s-code", actions: "s-gear" })
    readonly property var acts: ({ lock: "lock", light: "sun", dark: "night", "wi-fi": "bars", bluetooth: "tooth", "night light": "night", "do not disturb": "bell", "stay awake": "cup", "volume mute": "sound", "brightness up": "sun",
        "brightness down": "night", timer: "timer", screenshot: "camera", record: "film", colour: "drop", emoji: "face", "copy text": "words", wallpaper: "picture", theme: "theme", settings: "gear", sleep: "sleep", "log out": "out", restart: "again", "shut down": "power" })
    function kind(entry) { return entry?.id.split(":")[0] ?? "" }
    // The drawing for what has no emblem of its own.
    function art(entry) {
        const is = kind(entry), name = entry?.name.toLowerCase() ?? "";
        if (is === "file") return entry.app.emblem === "dolphin" ? /pict|photo|bild/.test(name) ? "folder-pic" : /music|song/.test(name) ? "folder-note" : /video|film/.test(name) ? "folder-film" : /download/.test(name) ? "folder-down" : "folder-doc"
            : /\.(png|jpe?g|webp|gif|svg|avif)$/.test(name) ? "picture" : /\.(mp4|mkv|webm|mov|avi|mp3|flac|ogg|wav)$/.test(name) ? "film" : "page";
        if (is === "do") return acts[entry.name] ?? "gear";
        return ({ project: "folder-code", web: "globe", sum: "sum", timer: "timer", task: "plus", key: "key", clip: "clip", emoji: "face" })[is] ?? "";
    }
    function word(entry) { return Command.tab !== "all" || Command.home ? "" : ({ app: "program", window: "open", game: "game", file: entry?.app?.emblem === "dolphin" ? "folder" : "file", project: "repo", do: "action", key: "key", web: "web" })[kind(entry)] ?? "" }
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    // As large as the screen beside the bar: Hyprland may give the keys to a window under the pointer otherwise.
    anchors { left: true; right: true; top: true; bottom: true }
    margins.top: 46 * unit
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
        y: -46 * root.unit             // counted from the top of the screen, as on the desktop
        width: 2000; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft

        Item {
            id: menu
            x: 8; y: 46
            width: 744; height: 890
            Shade {}
            Rectangle { anchors.fill: parent; color: root.c.bg }
            Rectangle { anchors { fill: parent; margins: 4 } color: "transparent"; border { width: 4; color: root.c.rim } }
            Rectangle { anchors { fill: parent; margins: 2 } color: "transparent"; border { width: 2; color: root.c.rimHi } }
            Rectangle { anchors.fill: parent; color: "transparent"; border { width: 2; color: root.c.edge } }
            MouseArea { anchors.fill: parent; onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1) }

            // ---- the strip
            Rectangle {
                x: 8; y: 8; width: 60; height: parent.height - 16
                gradient: Gradient { GradientStop { position: 0; color: "#17245a" } GradientStop { position: 0.6; color: "#3a78d8" } GradientStop { position: 1; color: "#86c3f5" } }
                // Turned as a picture, or the letters would lose their pixels.
                Item {
                    x: 8; y: parent.height - 24
                    width: 300; height: 44
                    transformOrigin: Item.TopLeft
                    rotation: -90
                    layer { enabled: true; smooth: false }
                    Mono { t: root.t; bold: true; y: 2; width: 300; text: "aryshell 雪"; color: "#ffffff"; font.letterSpacing: 6 }
                }
            }

            // ---- what is asked
            Field {
                c: root.c
                x: 84; y: 20; width: 640; height: 60
                Art { x: 14; y: 10; name: "s-find"; night: !!root.c.night }
                TextInput {
                    id: input
                    x: 58; y: 0
                    width: 560; height: 52
                    topPadding: -8
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    maximumLength: 200
                    text: Command.query
                    onTextEdited: Command.query = text
                    color: root.c.fg
                    selectionColor: root.c.lit
                    selectedTextColor: root.c.litFg
                    renderType: Text.NativeRendering
                    font { family: root.t.fonts.mono; pixelSize: 32; hintingPreference: Font.PreferNoHinting }
                    // Does not blink: an open menu that nobody uses draws nothing.
                    cursorDelegate: Item { Rectangle { x: 2; y: 9; width: 4; height: 32; color: root.c.hot } }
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
                Mono { visible: !input.text; t: root.t; x: 72; y: 7; text: "a name, = 2+2 or > lock"; color: root.c.muted }
            }

            // ---- the start: what is opened most, as on a desktop
            Repeater {
                model: Command.home ? 8 : 0
                Item {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    visible: !!entry
                    x: 80 + 162 * (index % 4); y: 92 + 130 * Math.floor(index / 4)
                    width: 162; height: 126
                    Thing { t: root.t; x: 45; y: 8; app: tile.entry?.app ?? null }
                    Rectangle { visible: tile.on; anchors { fill: called; leftMargin: (162 - called.contentWidth) / 2 - 8; rightMargin: anchors.leftMargin } color: root.c.lit }
                    Mono { id: called; t: root.t; y: 86; width: 162; height: 36; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: tile.entry?.app.name.toLowerCase() ?? ""; color: tile.on ? root.c.litFg : root.c.fg }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                        onClicked: if (tile.entry) Command.run(tile.entry)
                    }
                }
            }
            Item {
                visible: Command.home
                x: 96; y: 356; width: 616; height: 40
                Mono { t: root.t; bold: true; text: Command.about === "play" ? "Games" : "Open windows"; color: root.c.fg }
                Rectangle { y: 36; width: parent.width; height: 2; color: root.c.line }
            }
            Mono { t: root.t; visible: !Command.rows.length; x: 98; y: Command.home ? 410 : 110; width: 610; text: Command.home ? "no window is open" : Command.empty; color: root.c.muted }

            // ---- the rows
            Item {
                x: 80; y: Command.home ? 402 : 96
                width: 648; height: Command.home ? 344 : 650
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
                            readonly property int above: group ? 42 : 0
                            readonly property int high: root.small ? 58 : root.keyed ? 84 : Command.home ? 86 : 92
                            readonly property color ink: on ? root.c.litFg : root.c.fg
                            readonly property color soft: on ? root.c.litFg : root.c.muted
                            visible: !!entry
                            width: 648; height: high + above
                            Mono { t: root.t; visible: line.group; bold: true; x: 16; y: 4; text: line.group; color: root.c.fg }
                            Rectangle { visible: line.on || over.containsMouse; y: line.above; width: 648; height: line.high; color: line.on ? root.c.lit : root.c.ghost }
                            MouseArea {
                                id: over
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                                onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                                onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                            }
                            Mono { t: root.t; visible: !root.small && !root.keyed; size: 16; x: 2; y: 8; text: line.index + 1; color: line.soft }
                            Item {
                                visible: !root.small && !root.keyed
                                x: 14; y: Math.round((line.high - 72) / 2)
                                width: 72; height: 72
                                Thing { id: mark; readonly property string own: root.art(line.entry); visible: !shot.visible; t: root.t; art: own; app: own ? null : line.entry?.app ?? null }
                                Rectangle { visible: shot.visible; anchors.fill: parent; color: root.c.card; border { width: 2; color: root.c.edge } }
                                Image { id: shot; visible: status === Image.Ready; anchors { fill: parent; margins: 4 } source: line.copied?.picture ?? ""; sourceSize.height: 128; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                            }
                            Item {
                                x: root.small || root.keyed ? 16 : 100; y: line.above
                                width: end.x - x - 16; height: line.high
                                readonly property bool two: !root.small && under.text
                                Mono { t: root.t; y: parent.two ? root.keyed ? 5 : 10 : Math.round((line.high - height) / 2) + 2; width: parent.width; wrapMode: line.copied && !parent.two ? Text.Wrap : Text.NoWrap; maximumLineCount: 2; lineHeight: 36; lineHeightMode: Text.FixedHeight
                                    text: !line.entry ? "" : /^(app|do)/.test(line.entry.id) ? line.entry.name.toLowerCase() : line.entry.name; color: line.ink }
                                Mono { id: under; t: root.t; visible: parent.two; y: root.keyed ? 41 : 46; width: parent.width; elide: /^(file|project)$/.test(root.kind(line.entry)) ? Text.ElideMiddle : Text.ElideRight; text: line.asks ? "enter again: yes, esc: no" : root.small ? "" : line.entry?.note ?? ""; color: line.asks && !line.on ? root.c.hot : line.soft }
                            }
                            Item {
                                id: end
                                x: 648 - width - 16; y: line.above
                                width: keys.visible ? 126 : pin.visible ? 32 : says.text ? says.implicitWidth : 0; height: line.high
                                Mono { id: says; t: root.t; y: root.small ? Math.round((line.high - height) / 2) + 2 : 10; anchors.right: parent.right; text: root.small ? line.entry?.note ?? "" : root.keyed ? "" : root.word(line.entry); color: line.soft; width: Math.min(implicitWidth, 420) }
                                Art { id: pin; visible: !!line.copied?.pinned && !line.on; name: "s-pin"; night: !!root.c.night; y: 28 }
                                Row {
                                    id: keys
                                    visible: !!line.copied && line.on
                                    y: 20
                                    spacing: 6
                                    Press { t: root.t; c: root.c; width: 60; art: "s-pin"; on: line.copied?.pinned ?? false; onClicked: Clipboard.pin(line.copied) }
                                    Press { t: root.t; c: root.c; width: 60; onClicked: Clipboard.remove(line.copied); Sign { anchors.centerIn: parent; name: "close"; ink: root.c.fg } }
                                }
                            }
                        }
                    }
                }
            }

            // ---- the lists, as keys
            Rectangle { x: 80; y: 756; width: 648; height: 2; color: root.c.line }
            Repeater {
                model: Command.tabs
                Plate {
                    id: tab
                    required property string modelData
                    required property int index
                    c: root.c
                    on: modelData === Command.tab
                    hot: near.containsMouse
                    x: 80 + Math.round(81.4 * index); y: 768
                    width: 78; height: 56
                    Sign { visible: !tab.index; anchors.centerIn: parent; name: "flake"; ink: root.c.acc }
                    Art { anchors.centerIn: parent; name: root.signs[tab.modelData] ?? ""; night: !!root.c.night }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData; onEntered: menu.near = tab.modelData; onExited: menu.near = "" }
                }
            }
            property string near: ""
            Row {
                x: 84; y: 836
                spacing: 16
                Mono { id: which; t: root.t; bold: true; text: menu.near ? root.names[menu.near] ?? menu.near : Command.sum || Command.order || Command.emoji || Command.task ? Command.about : root.names[Command.tab] ?? Command.tab; color: root.c.fg }
                Mono { t: root.t; readonly property bool rule: Command.tab === "clipboard" && !menu.near; size: rule ? 16 : 32; y: rule ? 14 : 0; width: 636 - which.width - 16 - (clear.visible ? 110 : 0); text: menu.near ? "" : Command.tab === "clipboard" ? Clipboard.rule : Command.text ? `${Command.rows.length || "none"} found, enter opens` : "tab: next list, ctrl k: keys"; color: root.c.muted }
            }
            Press { id: clear; visible: Command.tab === "clipboard" && Clipboard.items.length > 0; t: root.t; c: root.c; x: 624; y: 832; width: 104; height: 42; text: "clear"; onClicked: Clipboard.forget() }
        }
    }
}
