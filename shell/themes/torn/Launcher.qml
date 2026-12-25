import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "layout.js" as Layout
import "../../services/calc.js" as Calc

// The launcher. What is typed is burnt into the wound above her eyes, and what it finds under it; beside it the apps that
// have a letter. Below her eyes the games and what can be switched. Her band does not move. services/Command.qml finds and
// does things, this draws them and reads the keys. On an upright screen all of it lies in one row of bands.
PanelWindow {
    id: root
    required property var t
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property color gap: light ? c.rim : "#010101"      // between two bands
    readonly property bool upright: (screen?.width ?? 2560) < 1.2 * (screen?.height ?? 1440)
    readonly property real unit: upright ? screen.width / 1560 : Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2560)
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit
    property bool over: false       // opened on purpose over a fullscreen window, where there is no bar
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    // The lists that are read and not picked from, as files and keys, get lower rows and more of them.
    readonly property bool tight: !["all", "apps", "play"].includes(Command.tab)
    readonly property bool tiled: Command.home && Command.tiles.length > 0
    readonly property int shown: tight && Command.tab !== "clipboard" ? 6 : 5
    readonly property int tall: tight ? 44 : tiled ? 44 : 54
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
    HyprlandFocusGrab { active: root.visible; windows: [root]; onCleared: root.visible = false }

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

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }

    component Burnt: Dot { t: root.t; color: root.c.ink; cast: root.light ? 0 : 3; height: 32 }
    component Dim: Burnt { color: root.c.dim }
    component Cap: Key { t: root.t; ink: root.c.ink; back: root.c.void }
    // One of a few, side by side: [[word, on, what to do], …]
    component Either: Row {
        id: choice
        property var from: []
        spacing: -2
        anchors.verticalCenter: parent.verticalCenter
        Repeater { model: choice.from; Cap { required property var modelData; button: true; pad: 14; size: 24; height: 36; text: modelData[0]; on: modelData[1]; onClicked: modelData[2]() } }
    }

    Rectangle {
        width: root.wide
        height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.void
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        // ---- her band, the one of the desktop
        Item {
            id: hers
            y: root.upright ? 980 : 490
            width: parent.width; height: root.high - y - (root.upright ? 860 : 436)
            clip: true
            Rectangle { anchors.fill: parent; color: root.gap }
            Picture { x: root.upright ? Math.min(0, parent.width / 2 - 0.262 * width) : 0; width: Math.max(parent.width, parent.height * 2560 / 514); height: width * 514 / 2560; sourceSize: Qt.size(2560, 1440); sourceClipRect: Qt.rect(0, 490, 2560, 514); from: { const own = Look.picture("torn"), all = [root.t.dir + (root.light ? "art/wall-light.jpg" : "art/wall.jpg")]; return own ? [root.light ? own.replace(/([^/]+)$/, "light/$1") : own, ...all] : all } }
            Rectangle { width: parent.width; height: 8; color: root.gap }
            Rectangle { y: parent.height - 12; width: parent.width; height: 12; color: root.gap }
        }

        // ---- the query
        Item {
            x: root.upright ? 300 : 56
            width: 960; height: 480
            MouseArea { anchors.fill: parent; anchors.margins: -14 }      // between the rows is not beside the list

            // the lists that tab goes through
            Row {
                anchors { right: parent.right; rightMargin: 60 }
                y: 6
                spacing: 18
                Repeater {
                    model: Command.tabs
                    Burnt {
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        height: 28; font.pixelSize: 22
                        text: modelData
                        color: on || over.containsMouse ? root.c.ink : root.c.dim
                        Rectangle { visible: parent.on; y: 28; width: parent.width; height: 4; color: root.c.ink; Rectangle { z: -1; x: 3; y: 3; width: parent.width; height: 4; color: root.c.cut } }
                        MouseArea { id: over; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: Command.tab = parent.modelData }
                    }
                }
            }
            Burnt { x: 9; y: 49; height: 86; text: "▸"; cast: root.light ? 0 : 5; font.pixelSize: 40 }
            TextMetrics { id: natural; text: input.text; font { family: root.t.fonts.display; pixelSize: 160 } }
            Burnt { x: input.x; y: input.y; width: input.width; height: input.height; text: input.text; cast: root.light ? 0 : Math.round(input.size / 17); elide: Text.ElideNone; color: "transparent"; visible: natural.advanceWidth * 32 / 160 < 760; font { pixelSize: input.size } }
            TextInput {
                id: input
                readonly property real size: Math.max(32, Math.min(96, 16 * Math.floor(160 * 780 / Math.max(1, natural.advanceWidth) / 16)))
                x: 64; y: 92 - height / 2
                width: 894
                clip: natural.advanceWidth * 32 / 160 > 760
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.c.ink
                selectionColor: root.c.hot
                selectedTextColor: root.light ? "#ffffff" : "#000000"
                font { family: root.t.fonts.display; pixelSize: size }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item {
                    readonly property bool end: input.cursorPosition === input.length
                    Rectangle {
                        x: parent.end ? 8 : 0
                        y: parent.end ? parent.height / 2 + input.size * 0.22 : parent.height / 2 - input.size * 0.45
                        width: parent.end ? Math.max(20, input.size * 0.48) : 6
                        height: parent.end ? Math.max(6, input.size * 0.125) : input.size * 0.9
                        color: root.c.acid
                        Rectangle { visible: !root.light; z: -1; x: 5; y: 5; width: parent.width; height: parent.height; color: "#000000" }
                    }
                }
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
                    case Qt.Key_Delete: if (clip && cursorPosition === length) Clipboard.remove(clip); else event.accepted = false; break;
                    default: {
                        // The plates of the games have numbers, as long as nothing is typed.
                        const game = Command.tab === "play" && !Command.query ? Command.games[Number(event.text) - 1] : null;
                        if (game && Number(event.text) <= 5) Command.run(game); else event.accepted = false;
                    }
                    }
                }
            }

            Burnt { visible: !Command.query; x: 132; y: 82; height: 32; color: root.c.dim; text: "a name  ·  = a sum  ·  > a command" }

            // the apps used most, only while nothing is typed
            Repeater {
                model: 8
                Item {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    visible: !!entry
                    x: 112 * index; y: 148
                    width: 104; height: 54
                    Rectangle { visible: tile.on; x: 8; y: 8; width: parent.width; height: parent.height; color: root.c.hot }
                    Rectangle { visible: tile.on; anchors.fill: parent; color: root.c.plate }
                    Emblem { anchors.centerIn: parent; width: 48; height: 48; t: root.t; on: tile.on !== root.light; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                        onClicked: Command.run(tile.entry)
                    }
                }
            }

            // ---- the rows
            Burnt { visible: !Command.rows.length; y: Command.tiles.length ? 220 : 160; text: Command.empty || "type to search"; font.pixelSize: 32 }
            Repeater {
                model: root.shown
                Item {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: Command.rows[place] ?? null
                    readonly property bool on: !!entry && place === root.row
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property string key: entry?.id.startsWith("app:") ? Layout.LETTER[entry.app?.emblem] ?? "" : ""
                    readonly property int cast: on || root.light ? 0 : 3
                    readonly property int tall: root.tall
                    readonly property var clip: entry?.clip ?? null
                    // The keys come in groups: the first row of each names it.
                    readonly property bool grouped: Command.tab === "keys" && !Command.text
                    readonly property string group: grouped && (!index || entry?.group !== Command.rows[place - 1]?.group) ? entry?.group ?? "" : ""
                    // In a list of everything each says what it is.
                    readonly property string kind: Command.home || Command.tab !== "all" ? "" : ({ do: "action · ", game: "game · ", file: "file · ", project: "project · ", key: "keys · " })[entry?.id.split(":")[0]] ?? ""
                    // Of an app: where it is open.
                    readonly property string where: {
                        if (!entry?.id.startsWith("app:")) return kind + (entry?.note ?? "");
                        const on = Windows.teams.filter(team => team.windows.some(w => { const app = Apps.of(w); return app.emblem ? app.emblem === entry.app.emblem : app.name === entry.app.name })).map(team => Windows.called(team));
                        return "program" + (on.length ? " · open on " + [on.slice(0, -1).join(", "), on[on.length - 1]].filter(part => part).join(" and ") : "");
                    }
                    visible: !!entry
                    x: on ? -28 : 0
                    y: (root.tiled ? 214 : 156) + index * (tall + 4)
                    width: on ? 928 : 900; height: tall
                    Rectangle { visible: line.on; x: 10; y: 10; width: parent.width; height: parent.height; color: root.c.hot }
                    Rectangle { visible: line.on; anchors.fill: parent; color: root.c.plate }
                    // Alt and this number takes it.
                    Burnt { x: line.on ? 8 : 0; height: line.tall; cast: 0; text: line.index + 1; color: line.on ? root.c.onPlateSub : root.c.dim; font.pixelSize: 16 }
                    Burnt { visible: line.group; x: line.on ? 50 : 22; height: line.tall; width: 200; cast: line.cast; text: line.group.toLowerCase(); color: line.on ? root.c.onPlateSub : root.c.dim; font.pixelSize: 22 }
                    Image { id: small; visible: !!line.clip?.picture; x: line.on ? 50 : 22; y: 3; width: 110; height: parent.height - 6; fillMode: Image.PreserveAspectCrop; source: line.clip?.picture ?? ""; sourceSize.height: 80; asynchronous: true; cache: false }
                    Emblem { id: sign; visible: !!line.entry?.app; x: line.on ? 50 : 22; anchors.verticalCenter: parent.verticalCenter; width: line.tall < 50 ? 36 : 44; height: width; t: root.t; on: line.on !== root.light; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                    Row {
                        id: words
                        x: (line.on ? 28 : 0) + (line.grouped ? 230 : line.entry?.app ? sign.width + 38 : small.visible ? 148 : 22)
                        height: parent.height
                        spacing: 16
                        readonly property real room: parent.width - x - end.width - 36
                        Burnt {
                            id: name
                            height: line.tall
                            cast: line.cast
                            width: Math.min(implicitWidth, words.room - Math.min(note.implicitWidth + 16, 320))
                            text: line.entry ? line.entry.name + (line.asks ? "?" : "") : ""
                            color: line.on ? root.c.onPlate : root.c.ink
                            font.pixelSize: line.grouped ? 24 : line.tall < 50 ? 32 : 40
                        }
                        Burnt {
                            id: note
                            height: line.tall
                            cast: line.cast
                            width: Math.min(implicitWidth, Math.max(0, words.room - 16 - name.width))
                            elide: Text.ElideMiddle
                            text: line.asks ? "enter again: yes · esc: no" : line.where
                            color: line.asks ? line.on ? root.light ? "#ff5b70" : "#8f0a16" : root.c.ink : line.on ? root.c.onPlateSub : root.c.dim
                        }
                    }
                    Item {
                        id: end
                        anchors { right: parent.right; rightMargin: 14 }
                        width: tools.visible ? tools.width : cap.visible ? cap.width : 0; height: parent.height
                        z: 1
                        Row {
                            id: tools
                            visible: line.on && !!line.clip
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 8
                            Key { t: root.t; button: true; ink: root.c.onPlate; text: line.clip?.pinned ? "unpin" : "pin"; onClicked: Clipboard.pin(line.clip) }
                            Key { t: root.t; button: true; ink: root.c.onPlate; text: "×"; onClicked: Clipboard.remove(line.clip) }
                        }
                        Key { id: cap; visible: !tools.visible && (line.on || line.key); anchors { right: parent.right; verticalCenter: parent.verticalCenter } t: root.t; ink: line.on ? root.c.onPlate : root.c.ink; text: line.on ? "enter" : "super+" + line.key.toLowerCase() }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                        onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                        onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                    }
                }
            }
            Row {
                y: 449
                component Small: Burnt { height: 28; font.pixelSize: 22 }
                component Faint: Small { color: root.c.dim }
                Small { text: Command.sum ? "a sum" : Command.rows.length ? `${Math.max(0, root.row) + 1} of ${Command.rows.length}` : Command.query ? "nothing found" : "nothing open" }
                Faint { text: " · " } Small { text: "tab" } Faint { text: " next · " } Small { text: "enter" } Faint { text: (Command.sum || Command.tab === "clipboard" ? " copy" : " go") + " · " }
                Small { text: "esc" } Faint { text: " close" }
                Row { visible: Command.tab !== "clipboard"; Faint { text: " · " } Small { text: "alt 1–" + root.shown } Faint { text: " that row · " } Small { text: "ctrl k" } Faint { text: " keys" } }
                Row { visible: Command.tab === "clipboard"; Faint { text: " · " } Small { text: "ctrl p" } Faint { text: " pin · " } Small { text: "delete" } Faint { text: " out" } }
            }
            Burnt { visible: Command.tab === "clipboard"; y: 406; width: 760; height: 26; color: root.c.dim; font.pixelSize: 20; text: Clipboard.rule.toLowerCase() }
            Cap { visible: Command.tab === "clipboard"; button: true; size: 20; x: 900 - width; y: 404; text: "clear all"; onClicked: Clipboard.forget() }
        }

        // ---- the twelve apps that have a letter
        Slab {
            t: root.t; c: root.c
            x: root.upright ? 0 : 1048; y: root.upright ? 490 : 0
            width: parent.width - x; height: 482
            MouseArea { anchors.fill: parent }
            Dot { t: root.t; x: 40; y: 12; height: 28; font.pixelSize: 22; color: root.c.grey; text: "super + its letter: go to the app, start it if it is closed, again to come back" }
            Grid {
                x: 40; y: 52
                columns: 6
                columnSpacing: 22; rowSpacing: 16
                Repeater {
                    model: ["brave", "kitty", "dolphin", "code", "editor", "steam", "heroic", "blender", "obs", "mpv", "bitwarden", "claude"]
                    Item {
                        id: app
                        required property string modelData
                        readonly property var windows: root.visible ? [].concat(...Windows.teams.map(s => s.windows)).filter(w => Apps.of(w).emblem === modelData).sort((a, b) => Windows.age(a) - Windows.age(b)) : []
                        readonly property var entry: Command.apps.find(e => e.app.emblem === modelData) ?? null
                        readonly property bool on: windows.length > 0
                        readonly property bool there: on || !!entry
                        width: 222; height: 198
                        Rectangle { visible: press.containsMouse && app.there; x: 8; y: 8; width: 226; height: 202; color: root.c.hot }
                        Rectangle { x: -2; y: -2; width: 226; height: 202; color: app.on ? root.c.onTape : root.c.rim }
                        Slab { t: root.t; c: root.c; anchors.fill: parent }
                        Emblem { x: 14; y: 12; width: 96; height: 96; t: root.t; on: root.light; dim: !app.there; app: ({ emblem: app.modelData, name: app.modelData }) }
                        Dot { t: root.t; anchors { right: parent.right; rightMargin: 12 } y: 0; height: 104; text: Layout.LETTER[app.modelData].toLowerCase(); color: app.there ? root.c.onTape : root.c.faint; font.pixelSize: 96 }
                        Dot { t: root.t; x: 14; y: 128; width: 200; height: 36; text: Apps.known.find(k => k[1] === app.modelData)?.[2].toLowerCase() ?? app.modelData; color: app.there ? root.c.onTape : root.c.grey; font.pixelSize: 32 }
                        Row {
                            x: 14; y: 166
                            spacing: 5
                            Repeater { model: Math.min(6, app.windows.length); Rectangle { y: 6; width: 8; height: 12; color: root.c.onTape } }
                            Dot { t: root.t; height: 24; font.pixelSize: 20; color: root.c.grey; text: (app.on ? " " : "") + (app.on ? "open" : app.there ? "closed" : "not installed") }
                        }
                        MouseArea {
                            id: press
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: app.there
                            onClicked: {
                                if (!app.on) return Command.run(app.entry);
                                root.visible = false;
                                Windows.go(app.windows[0]);
                            }
                        }
                    }
                }
            }
        }
        Rip { t: root.t; dark: root.light; y: hers.y - 10; width: parent.width; height: 12; row: 2; from: 300 }

        // ---- the games: one plate for each, the last one played first
        Slab {
            id: games
            t: root.t; c: root.c
            y: hers.y + hers.height + 8
            width: root.upright ? parent.width : 1500; height: 428
            MouseArea { anchors.fill: parent }
            Row {
                x: 56; y: 16
                spacing: 24
                Rectangle { visible: Games.all > 0; width: count.implicitWidth + 16; height: 30; color: root.c.plate; Dot { id: count; t: root.t; x: 8; height: 30; text: "all " + Games.all; color: root.c.onPlate; font.pixelSize: 22 } }
                Dot { t: root.t; height: 30; font.pixelSize: 22; color: root.c.grey; text: Games.all ? [Object.entries(Games.counts).filter(l => l[1]).map(l => l.join(" ")).join("   "), "last played first", Command.tab === "play" ? "1 to 5 starts it" : "a click starts it"].join("   ·   ") : "games" }
            }
            Dot { visible: !Games.all; t: root.t; x: 56; y: 150; height: 72; text: "none installed yet"; color: root.c.onTape; font.pixelSize: 64 }
            Dot { visible: !Games.all; t: root.t; x: 56; y: 230; height: 32; text: "games from steam, heroic, lutris and faugus show here"; color: root.c.grey }
            Repeater {
                model: Command.games.slice(0, 5)
                Item {
                    id: game
                    required property var modelData
                    required property int index
                    readonly property var parts: modelData.note.split(" · ")
                    readonly property bool on: over.containsMouse || (Command.tiles[Command.sel] ?? Command.rows[root.row])?.id === modelData.id
                    x: 56 + 288 * index; y: 62
                    width: 262; height: 330
                    Rectangle { visible: game.on; x: 6; y: 6; width: 270; height: 338; color: root.c.hot }
                    Rectangle { readonly property int edge: game.on ? 4 : 2; anchors { fill: parent; margins: -edge } color: game.on ? root.c.plate : root.c.rim }
                    Slab { t: root.t; c: root.c; anchors.fill: parent }
                    Rectangle { width: parent.width; height: 48; color: game.on ? root.c.plate : root.light ? root.c.rim : "#1a1a1c" }
                    Emblem { x: 10; y: 8; t: root.t; on: game.on !== root.light; app: game.modelData.app }
                    Dot { t: root.t; x: 52; height: 48; width: 200; text: game.parts[0]; color: game.on ? root.c.onPlate : root.c.onTape }
                    Dot { t: root.t; anchors { right: parent.right; rightMargin: 8 } y: 182; height: 150; text: game.index + 1; color: game.on ? root.c.void : root.light ? root.c.rim : "#2c2c2e"; font.pixelSize: 176; elide: Text.ElideNone }
                    Dot { t: root.t; x: 14; y: 60; width: 236; text: game.modelData.name; color: root.c.onTape; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 50; lineHeightMode: Text.FixedHeight; verticalAlignment: Text.AlignTop; font.pixelSize: game.modelData.name.length > 24 ? 32 : 48 }
                    Dot { t: root.t; x: 14; anchors { bottom: parent.bottom; bottomMargin: 12 } width: 236; text: game.parts.slice(1).slice(-2).join("\n"); color: root.c.grey; lineHeight: 28; lineHeightMode: Text.FixedHeight; font.pixelSize: 22 }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(game.modelData) }
                }
            }
        }
        Rip { t: root.t; dark: root.light; y: games.y - 4; width: parent.width; height: 12; row: 5; from: 1100 }

        // ---- what can be switched
        FileView {
            id: up
            readonly property real since: Date.now() - 1000 * parseFloat(text())
            readonly property string words: { const h = Math.floor((clock.date - since) / 3600000); return "up " + (h > 23 ? `${Math.floor(h / 24)} d ${h % 24} h` : h > 0 ? h + " h" : "less than 1 h") }
            path: "/proc/uptime"; blockLoading: true; printErrors: false
        }
        FolderListModel { id: folder; folder: Themes.pictures + "torn"; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"] }
        Item {
            id: control
            readonly property var now: Weather.now
            readonly property var sun: now ? [["sun", now.daily.sunrise[0]], ["dusk", now.daily.sunset[0]], ["sun", now.daily.sunrise[1]]].find(s => new Date(s[1]) > clock.date) : null
            readonly property string hung: Choice.data.wallpaper.torn ?? root.t.picture
            // The theme's own first; near and lock belong to the switcher and to the lock.
            readonly property var walls: folder.status !== FolderListModel.Ready ? [] : Array.from({ length: folder.count }, (_, i) => folder.get(i, "fileName")).filter(file => !/^(preview|lock|near)\./.test(file)).sort((a, b) => (b === root.t.picture) - (a === root.t.picture)).slice(0, 6)
            function order(name) { return Command.commands.find(entry => entry.name === name) }
            x: root.upright ? 56 : 1570; y: games.y + (root.upright ? 448 : 12)
            width: 940; height: 396
            MouseArea { anchors.fill: parent; anchors.margins: -20 }
            component Line: Row {
                property string label
                property real room: 96
                height: 54
                spacing: 14
                Dim { width: parent.room; height: 54; text: parent.label }
            }
            component Word: Burnt { height: 54 }
            component Slider: Item {
                id: slider
                property var node
                property bool off
                property int count: 20
                readonly property real value: node?.audio?.volume ?? 0
                width: 17 * count - 3; height: 54
                visible: !!node
                Cells { y: 18; c: root.c; count: slider.count; value: Math.min(1, slider.value); off: slider.off }
                MouseArea {
                    anchors.fill: parent
                    function set(x) { if (slider.node?.audio) slider.node.audio.volume = Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100 }
                    onPressed: event => set(event.x)
                    onPositionChanged: event => set(event.x)
                    onWheel: event => { if (slider.value <= 1 || event.angleDelta.y < 0) set(width * (slider.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))) }
                }
            }
            // The number behind a slider: a click mutes.
            component Loud: Word {
                id: loud
                property var node
                property bool off
                width: Math.max(48, implicitWidth)
                text: node?.audio ? off ? "off" : Math.round(100 * node.audio.volume) : "none"
                signal hit
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (loud.node?.audio) loud.hit() }
            }
            Column {
                id: rows
                Line {
                    label: "today"
                    Row {
                        Word { text: Settings.date(clock.date, "ddd d MMM").toLowerCase() }
                        Dim { height: 54; text: " · " }
                        Word { text: control.now ? Weather.name(control.now.current.weather_code) + " " + Math.round(control.now.current.temperature_2m) + "°" : "no weather" }
                        Dim { visible: !!control.sun; height: 54; text: " · " + (control.sun?.[0] ?? "") + " " }
                        Word { visible: !!control.sun; text: control.sun ? Settings.time(new Date(control.sun[1])) : "" }
                        Dim { height: 54; text: " · " + (Todo.next ? "next " : "") }
                        Word { width: Math.min(implicitWidth, control.width - parent.x - x); text: Todo.next ? ((Todo.next.time ? Settings.time(Todo.next.when) + " " : "") + Todo.next.what).trim() : Todo.tasks.length ? Todo.tasks.length + " to do" : "nothing to do" }
                    }
                }
                Line {
                    label: "vol"; room: 36
                    Slider { node: Audio.speaker; off: Audio.muted }
                    Loud { node: Audio.speaker; off: Audio.muted; onHit: Audio.mute() }
                    Dim { height: 54; leftPadding: 16; text: "mic" }
                    Slider { count: 12; node: Audio.microphone; off: Audio.deaf }
                    Loud { node: Audio.microphone; off: Audio.deaf; onHit: Audio.microphone.audio.muted = !Audio.deaf }
                    Dim { id: out; visible: !!Audio.speaker; height: 54; leftPadding: 16; text: "out" }
                    Word { visible: out.visible; width: Math.min(implicitWidth, control.width - x); text: Audio.name(Audio.speaker) || "speakers" }
                }
                Line {
                    readonly property bool on: Vpn.state === "connected"
                    readonly property bool asks: Command.armed === "do:vpn off"
                    readonly property var tooth: Switches.here.find(one => one.name === "bluetooth") ?? null
                    id: wires
                    label: "vpn"
                    Either { visible: Vpn.state !== ""; from: [["on", wires.on && !wires.asks, () => { if (Vpn.state === "disconnected") Vpn.connect() }], ["off", Vpn.state === "disconnected" || wires.asks, () => { if (Vpn.state !== "disconnected") Command.run({ id: "do:vpn off", ask: true, run: () => Vpn.disconnect() }) }]] }
                    Word { visible: !!text; text: wires.asks ? "again: your address shows" : Vpn.state === "" ? "not installed" : wires.on ? Vpn.place : Vpn.state === "disconnected" ? "" : Vpn.state === "error" ? "blocked" : Vpn.state }
                    Dim { visible: !!wires.tooth && !wires.asks; height: 54; leftPadding: 22; text: "bluetooth" }
                    Either { visible: !!wires.tooth && !wires.asks; from: [["on", wires.tooth?.on ?? false, () => { if (!wires.tooth.on) wires.tooth.press() }], ["off", !(wires.tooth?.on ?? false), () => { if (wires.tooth.on) wires.tooth.press() }]] }
                    Dim { height: 54; leftPadding: 22; text: "quiet" }
                    Either { from: [["on", Notifs.quiet, () => { if (!Notifs.quiet) Notifs.toggleQuiet() }], ["off", !Notifs.quiet, () => { if (Notifs.quiet) Notifs.toggleQuiet() }]] }
                }
                Line {
                    label: "look"
                    Either { from: [["dark", !Look.light && !Choice.data.sun, () => Choice.set({ look: "dark", sun: false })], ["light", Look.light && !Choice.data.sun, () => Choice.set({ look: "light", sun: false })], ["by the sun", Choice.data.sun, () => Choice.set({ sun: true })]] }
                    Dim { height: 54; leftPadding: 22; text: "motion" }
                    Either { from: [["off", "none"], ["quiet", "less"], ["full", "full"]].map(m => [m[0], Look.motion === m[1], () => Choice.set({ motion: m[1] })]) }
                }
                Line {
                    visible: control.walls.length < 2
                    label: "music"
                    Either { visible: !!Media.player; from: [["back", false, () => Media.previous()], [Media.playing ? "pause" : "play", false, () => Media.toggle()], ["next", false, () => Media.next()]] }
                    Word { width: Math.min(implicitWidth, 540); text: Media.player ? Media.title : "nothing is playing" }
                }
                Row {
                    visible: control.walls.length > 1
                    topPadding: 8; bottomPadding: 6
                    spacing: 10
                    Repeater {
                        model: control.walls
                        Image {
                            id: thumb
                            required property string modelData
                            readonly property bool on: modelData === control.hung
                            width: 148; height: 83
                            source: Themes.pictures + "torn/" + encodeURIComponent(modelData)
                            sourceSize: Qt.size(296, 166)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            Rectangle { visible: thumb.on; z: -1; x: 6; y: 6; width: 152; height: 87; color: root.c.cut }
                            Rectangle { anchors { fill: parent; margins: thumb.on ? -4 : -2 } color: "transparent"; border { width: thumb.on ? 4 : 2; color: thumb.on || see.containsMouse ? root.c.ink : "#000000" } }
                            MouseArea { id: see; anchors.fill: parent; hoverEnabled: true; onClicked: Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { torn: thumb.modelData }) }) }
                        }
                    }
                }
                Line {
                    label: "power"
                    Either { from: [["lock", "lock"], ["sleep", "sleep"], ["log out", "log out"], ["restart", "restart"], ["shut down", "shut down"]].map(p => [p[0], Command.armed === "do:" + p[1], () => Command.run(control.order(p[1]))]) }
                    Dim { height: 54; width: control.width - x; leftPadding: 22; readonly property bool asks: /^do:(sleep|log out|restart|shut down)$/.test(Command.armed); color: asks ? root.c.ink : root.c.dim; text: asks ? "again: yes" : [up.words, Updates.list.length ? Updates.list.length + " updates" : ""].filter(part => part).join(" · ") }
                }
            }
        }
    }
}
