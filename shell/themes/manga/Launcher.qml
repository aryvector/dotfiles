import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "skin.js" as Skin

// The launcher: somebody on the page asks for it in a balloon, and the page beside her answers.
// services/Command.qml finds and does things, this draws them and reads the keys. 1440 units are the screen's height.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 946)
    readonly property real wide: (screen?.width ?? 2560) / unit
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool volumes: Command.home && Command.about === "play"        // the rows are games: they stand on the shelf
    readonly property bool shelf: Command.tab === "all" && Games.all > 0 && !Command.sum && !Command.order
    readonly property int shown: Command.home ? 6 : shelf ? 5 : keys && !Command.home ? 9 : 8
    readonly property bool keys: Command.tab === "keys" && !Command.order
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))
    onShownChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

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
    // Along the shelf from the volume or the sticker that is chosen.
    function beside(by) {
        if (Command.moveTile(by)) return true;
        if (!volumes || input.text) return false;
        Command.sel = Math.max(Command.tiles.length, Math.min(Command.tiles.length + Command.rows.length - 1, Command.sel + by));
        return true;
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
        height: (root.screen?.height ?? 1440) / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { anchors.fill: parent; color: root.s.black; opacity: 0.5 }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Rectangle { x: page.x + 16; y: page.y + 16; width: page.width; height: page.height; color: root.s.acc }
        Rectangle {
            id: page
            // On a narrow screen it moves left, so that all of it shows, and config beside it.
            x: Math.max(40, Math.min(1090, root.wide - width - (Busy.guest ? 620 : 56))); y: 106
            width: 850; height: 1246
            color: root.s.bg
            border { width: 5; color: root.s.fg }
            MouseArea { anchors.fill: parent }

            Row {
                x: 41; y: 201
                spacing: 6
                Repeater {
                    model: Command.tabs
                    Item {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: name.implicitWidth + 28; height: 42
                        Poly {
                            points: [[6.5, 1.5], [tab.width + 3.5, 1.5], [tab.width - 6.5, 40.5], [-3.5, 40.5]]
                            fill: tab.on ? root.s.fg : "transparent"
                            stroke: root.s.fg
                            thick: 3
                        }
                        Mono { id: name; anchors.centerIn: parent; s: root.s; color: tab.on ? root.s.bg : root.s.fg; font { pixelSize: 17; bold: true } text: tab.modelData === "play" ? "games" : tab.modelData; transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.2493, 0, 0.1246 * name.height, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) } }
                        MouseArea { anchors.fill: parent; onClicked: Command.tab = tab.modelData }
                    }
                }
            }

            // ---- the apps used most, a sheet of stickers
            Item {
                visible: Command.home
                x: 34; y: 266
                width: 782
                Tag { s: root.s; text: "apps · most used" }
                Mono { anchors.right: parent.right; height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: "ctrl k · every key" }
                Grid {
                    y: 44
                    columns: 4
                    columnSpacing: 10
                    rowSpacing: 10
                    Repeater {
                        model: 8
                        Rectangle {
                            id: tile
                            required property int index
                            readonly property var entry: Command.tiles[index] ?? null
                            readonly property bool on: index === Command.sel
                            opacity: entry ? 1 : 0
                            width: 188; height: root.volumes ? 230 : 186
                            color: on ? root.s.acc : "transparent"
                            border { width: 3; color: on ? (Look.light ? root.s.fg : root.s.acc) : root.s.muted }
                            Sticker { anchors.horizontalCenter: parent.horizontalCenter; y: 20; width: parent.height - 78; height: width; s: root.s; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                            Mono {
                                x: 8; y: parent.height - 42
                                width: parent.width - 16
                                horizontalAlignment: Text.AlignHCenter
                                s: root.s
                                color: tile.on ? root.s.black : root.s.fg
                                font { pixelSize: 17; bold: true }
                                text: tile.entry?.app.name.toLowerCase() ?? ""
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !!tile.entry
                                hoverEnabled: true
                                onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                                onClicked: Command.run(tile.entry)
                            }
                        }
                    }
                }
            }

            // ---- what was found
            Item {
                id: rows
                // Without games the open windows stand under the stickers, closer together, so that six leave room for the keys at the bottom.
                readonly property real step: Command.home ? 73 : root.keys ? 82 : 104
                visible: !root.volumes
                x: 39; y: Command.home ? 750 : 261
                width: 772
                Tag { visible: Command.home && Command.rows.length; y: -44; s: root.s; text: Command.about }
                Repeater {
                    model: 9
                    Rectangle {
                        id: line
                        required property int index
                        readonly property int place: index + root.first
                        readonly property var entry: index < root.shown && !root.volumes ? Command.rows[place] ?? null : null
                        readonly property bool on: place === root.row
                        readonly property bool asks: !!entry && Command.armed === entry.id
                        readonly property color ink: on ? root.s.black : root.s.fg
                        readonly property real half: rows.step / 2
                        readonly property var clip: entry?.clip ?? null
                        readonly property string sort: Command.tab === "all" && !Command.home ? ({ app: "program", window: "window", do: "action", key: "key", game: "game", file: "file", project: "project", web: "web" })[entry?.id.split(":")[0] ?? ""] ?? "" : ""
                        // In "keys" a heading where the group changes; every one above pushes the row down.
                        readonly property bool head: root.keys && !!entry && (index === 0 || entry.group !== Command.rows[place - 1]?.group)
                        readonly property int heads: { if (!root.keys) return 0; let n = 0; for (let i = root.first; i <= place; i++) if (i === root.first || Command.rows[i]?.group !== Command.rows[i - 1]?.group) n++; return n }
                        visible: entry
                        y: rows.step * index + 34 * heads
                        width: 772; height: rows.step
                        color: on ? root.s.acc : "transparent"
                        Mono { visible: line.head; y: -27; s: root.s; color: root.s.accText; font { pixelSize: 16; bold: true } text: "// " + (line.entry?.group ?? "") }
                        Poly { visible: !line.on; y: line.height - 1; points: [[0, 0], [line.width, 0]]; stroke: root.s.muted; thick: 2; dashed: true }
                        Sticker { visible: !!line.entry?.app; x: 14; y: 14; width: height; height: parent.height - 28; s: root.s; on: line.on; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                        Rectangle {
                            visible: !!line.clip?.picture
                            x: 14; y: 10
                            width: 150; height: parent.height - 20
                            color: root.s.card
                            border { width: 3; color: line.ink }
                            Image { anchors { fill: parent; margins: 3 } source: line.clip?.picture ?? ""; sourceSize.height: 200; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        }
                        Rectangle {
                            visible: !!line.entry && !line.entry.app && !line.clip?.picture
                            x: 14; y: 14
                            width: height; height: parent.height - 28
                            color: "transparent"
                            border { width: 3; color: line.ink }
                            Dela { anchors.centerIn: parent; s: root.s; color: line.ink; font.pixelSize: 34; text: ({ clip: ":", key: "?", sum: "=" })[line.entry?.id.split(":")[0] ?? ""] ?? "!" }
                        }
                        Dela {
                            visible: !line.entry?.plain
                            x: rows.step + 8; y: line.half - (Command.home ? 31 : 34)
                            width: key.x - x - 20
                            elide: Text.ElideRight
                            s: root.s
                            color: line.ink
                            font.pixelSize: 32
                            // The names of things are set small, a file keeps its own letters.
                            text: line.entry && !line.entry.plain ? (/^(app|game|do):/.test(line.entry.id) ? line.entry.name.toLowerCase() : line.entry.name) + (line.asks ? "?" : "") : ""
                        }
                        // A text to read, not a name.
                        Mono {
                            visible: !!line.entry?.plain
                            x: line.clip?.picture ? 182 : rows.step + 8; y: line.half - (note.text ? 32 : 14)
                            width: key.x - x - 20
                            s: root.s
                            color: line.ink
                            font { pixelSize: 21; bold: true }
                            text: line.entry?.plain ? line.entry.name : ""
                        }
                        Mono {
                            id: note
                            x: line.clip?.picture ? 182 : rows.step + 8; y: line.half + 8
                            width: key.x - x - 20
                            elide: Text.ElideMiddle
                            s: root.s
                            color: line.on ? root.s.black : root.s.muted
                            font { pixelSize: 17; bold: line.asks }
                            text: line.asks ? "enter again: yes · esc: no" : [line.sort, line.entry?.note ?? ""].filter(part => part).join(" · ")
                        }
                        Rectangle {
                            id: key
                            visible: !!line.entry?.run
                            anchors { right: parent.right; rightMargin: line.clip ? hold.width + 24 : 14; verticalCenter: parent.verticalCenter }
                            width: label.implicitWidth + 24; height: 34
                            color: "transparent"
                            border { width: 2; color: line.on ? root.s.black : root.s.muted }
                            Mono { id: label; anchors.centerIn: parent; s: root.s; color: line.on ? root.s.black : root.s.muted; font { pixelSize: 16; bold: true } text: line.on ? "enter" : "alt " + (line.index + 1) }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                            onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                            onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                        }
                        Row {
                            id: hold
                            visible: !!line.clip
                            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            spacing: 8
                            Key { s: root.s; ink: line.ink; button: true; size: 14; height: 34; on: line.clip?.pinned ?? false; text: line.clip?.pinned ? "pinned" : "pin"; onClicked: Clipboard.pin(line.clip) }
                            Key { s: root.s; ink: line.ink; button: true; size: 14; height: 34; text: "delete"; onClicked: Clipboard.remove(line.clip) }
                        }
                    }
                }
            }
            Item {
                visible: !Command.rows.length && Command.empty
                x: 34; y: 290
                width: 782
                Dela { width: parent.width; horizontalAlignment: Text.AlignHCenter; y: 60; s: root.s; color: root.s.muted; font.pixelSize: 120; text: "…" }
                Serif { width: parent.width; horizontalAlignment: Text.AlignHCenter; y: 200; s: root.s; font.pixelSize: 32; text: Command.empty }
            }

            // ---- the shelf
            Item {
                visible: root.shelf
                x: 39; y: 806
                width: 772
                Tag { s: root.s; text: "shelf · last played" }
                Mono { visible: Games.all > 7; anchors.right: parent.right; height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: `7 of ${Games.all}` }
                Shelf {
                    y: 93
                    width: 772
                    volume: 96
                    s: root.s
                    games: root.shelf ? Games.list.slice(0, 7) : []
                    on: root.volumes ? root.row : 0
                    pressable: true
                    onPicked: index => Command.run(Command.games[index])
                    onMoved: (index, area, event) => { if (root.volumes && root.hover(area, event)) Command.sel = Command.tiles.length + index }
                }
            }
            Mono {
                visible: !root.shelf
                x: 34; y: 1202
                width: 782 - count.width - 20
                s: root.s
                color: root.s.muted
                font.pixelSize: 16
                text: Command.tab === "clipboard" ? "enter copies · ctrl p pins · del deletes · tab next list" : "↑ ↓ move · tab next list · ctrl k every key · > commands"
            }
            Mono { id: count; anchors { right: parent.right; rightMargin: 34 } y: 1202; s: root.s; color: root.s.muted; font.pixelSize: 16; text: !Command.home && Command.rows.length > root.shown ? `${root.row + 1} of ${Command.rows.length}` : "" }
            Rectangle {
                visible: Command.tab === "clipboard" && !Command.order
                x: 34; y: 1140
                width: 782; height: 50
                color: root.s.bg
                Mono { height: parent.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 16; text: Clipboard.rule }
                Key { visible: Clipboard.items.some(item => !item.pinned); anchors { right: parent.right; verticalCenter: parent.verticalCenter } s: root.s; button: true; text: "clear"; onClicked: Clipboard.forget() }
            }
        }

        // ---- what she asks for
        Balloon {
            x: page.x - 80; y: 132
            width: 860; height: 150
            s: root.s
            tip: Qt.point(-10, 288)
            from: Qt.point(60, 106)
            Mono { anchors.horizontalCenter: parent.horizontalCenter; y: 30; s: root.s; color: root.s.black; font { pixelSize: 16; bold: true; letterSpacing: 0.96 } text: "// open what?" }
            TextInput {
                id: input
                x: 90; y: 54
                width: 680; height: 74
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.s.black
                selectionColor: root.s.acc
                selectedTextColor: root.s.black
                font { family: root.s.display; pixelSize: text.length > 13 ? 34 : 62 }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item {
                    Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: input.text.length > 13 ? 5 : 8; height: input.text.length > 13 ? 32 : 54; color: root.s.black }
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
                    case Qt.Key_Left: event.accepted = root.beside(-1); break;
                    case Qt.Key_Right: event.accepted = root.beside(1); break;
                    case Qt.Key_K: if (ctrl) Command.show("keys"); else event.accepted = false; break;
                    case Qt.Key_P: if (ctrl && clip) Clipboard.pin(clip); else event.accepted = false; break;
                    case Qt.Key_Delete: if (clip && !input.selectedText && input.cursorPosition === input.length) Clipboard.remove(clip); else event.accepted = false; break;
                    default: event.accepted = false;
                    }
                }
            }
            Mono { visible: !input.text; anchors.horizontalCenter: parent.horizontalCenter; y: 115; s: root.s; color: root.s.black; font.pixelSize: 16; text: "a name, a window, a file, = 2+2 or > lock" }
        }
    }
}
