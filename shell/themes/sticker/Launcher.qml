import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "words.js" as Words

// The launcher: a label as large as a sheet of stickers. What is typed is printed on its strip, and gets a bar code of its own. services/Command.qml finds and does things; this draws them and reads the keys.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: Command.home ? 3 : 7       // the stickers of the first page take the room of four rows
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

    MouseArea { anchors.fill: parent; onClicked: root.visible = false }

    Item {
        x: 40 * root.unit; y: 84 * root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        Label {
            id: card
            readonly property int rows: Math.min(root.shown, Command.rows.length)
            width: 900; height: Command.home ? 1010 : 282 + 94 * Math.max(3, rows)
            t: root.t; c: root.c
            strip: 112
            stops: true

            // ---- what is looked for
            Item {
                x: 10; y: 10; width: 880; height: 112
                TextInput {
                    id: input
                    x: 24; width: ends.x - x - 16; height: 112
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    maximumLength: 200
                    text: Command.query
                    onTextEdited: Command.query = text
                    color: root.c.onStrip
                    selectionColor: root.c.onStrip; selectedTextColor: root.c.strip
                    font { family: root.t.fonts.display; weight: Font.Black; pixelSize: input.text.length > 22 ? 40 : 60; letterSpacing: input.text.length > 22 ? -1.8 : -2.7 }
                    // Does not blink: an open launcher that nobody uses draws nothing.
                    cursorDelegate: Item { Rectangle { x: input.text ? 6 : 0; anchors.verticalCenter: parent.verticalCenter; width: 7; height: 62; color: root.c.onStrip } }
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
                Big { t: root.t; visible: !input.text; x: 46; width: ends.x - x - 16; height: 112; verticalAlignment: Text.AlignVCenter; text: Command.tab === "all" ? "what is it?" : Command.tab === "clipboard" ? "what you copied" : "in " + Command.tab; color: root.c.onStrip; opacity: 0.85; font.pixelSize: 38 }
                Item {
                    id: ends
                    width: Command.query ? 210 : 130; height: 112
                    x: 856 - width
                    Code { y: 24; width: parent.width; height: 48; seed: [...Command.query].reduce((sum, letter) => 31 * sum + letter.charCodeAt(0) & 0xffffff, 31); ink: root.c.onStrip }
                    Txt {
                        t: root.t
                        anchors.right: parent.right
                        y: 77
                        text: Command.home ? "super + space" : !Command.rows.length ? "" : Command.rows.length > root.shown ? `${Math.max(1, root.row + 1)} of ${Command.rows.length}` : Command.rows.length + (Command.tab === "clipboard" ? " copied" : " found")
                        color: root.c.onStrip; font { pixelSize: 17; weight: Font.Bold }
                    }
                }
            }

            // ---- the pages
            Item {
                x: 30; y: 134; width: 840; height: 52
                Row {
                    id: tabs
                    readonly property real words: { let sum = 0; for (const one of children) sum += one.word ?? 0; return sum }
                    spacing: Math.max(4, (840 - words) / Math.max(1, Command.tabs.length - 1))
                    Repeater {
                        model: Command.tabs
                        Item {
                            id: tab
                            required property string modelData
                            readonly property bool on: modelData === Command.tab
                            readonly property real word: name.implicitWidth + 12
                            width: word; height: 50
                            Txt { id: name; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: 42; verticalAlignment: Text.AlignVCenter; text: tab.modelData; color: tab.on || at.containsMouse ? root.c.fg : root.c.muted; font { pixelSize: 21; weight: Font.ExtraBold } }
                            Rectangle { visible: tab.on; x: 6; y: 42; width: parent.width - 12; height: 5; color: root.c.acc }
                            MouseArea { id: at; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                        }
                    }
                }
            }

            // ---- the programs used most, on the first page
            Grid {
                visible: Command.home
                x: 24; y: 200
                columns: 4
                Repeater {
                    model: Command.tiles
                    Rectangle {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool on: index === Command.sel
                        width: 213; height: 200
                        color: on ? root.c.pick : "transparent"
                        Lift { visible: tile.on; anchors { right: parent.right; bottom: parent.bottom } ground: root.c.card }
                        Emblem { x: 37; y: 12; width: 138; rotation: [-5, 4, -3, 3, 4, -5, 3, -4][tile.index % 8]; t: root.t; app: tile.modelData.app }
                        Txt { t: root.t; x: 8; y: 156; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter; text: tile.modelData.app.name.toLowerCase(); color: tile.on ? root.c.onPick : root.c.fg; font.weight: Font.Bold }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index } onClicked: Command.run(tile.modelData) }
                    }
                }
            }
            Big { t: root.t; visible: Command.home && Command.rows.length > 0; x: 48; y: 624; text: "open now"; color: root.c.accText; font.pixelSize: 21 }

            // ---- what was found
            Slap { visible: !Command.rows.length; t: root.t; light: Look.light; name: "box"; off: false; x: 48; y: Command.home ? 670 : 260; width: 150 }
            Txt { t: root.t; visible: !Command.rows.length; x: 226; y: Command.home ? 670 : 260; width: 600; height: 150; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; maximumLineCount: 4; text: Command.home ? "no window is open yet" : Command.empty; color: root.c.fg; font.pixelSize: 26 }
            Repeater {
                model: 7
                MouseArea {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                    readonly property bool on: place === root.row
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property color ink: asks ? root.c.ink : on ? root.c.onPick : root.c.fg
                    readonly property color faint: asks || on ? ink : root.c.muted
                    readonly property var kind: Words.kind(entry?.id ?? "")
                    readonly property string emoji: entry?.id.startsWith("emoji:") ? entry.id.slice(6) : ""
                    readonly property string note: asks ? "enter again: yes, esc: no" : entry?.note ?? ""
                    visible: entry
                    x: 24; y: (Command.home ? 658 : 204) + 94 * index
                    width: 852; height: 94
                    hoverEnabled: true
                    onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + place }
                    onClicked: { Command.sel = Command.tiles.length + place; Command.run(entry) }
                    onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)

                    Rectangle { visible: line.on || line.asks; anchors.fill: parent; color: line.asks ? root.c.orange : root.c.pick; Lift { visible: !line.entry?.clip; anchors { right: parent.right; bottom: parent.bottom } ground: root.c.card } }
                    Emblem { visible: !!line.entry?.app; x: 20; y: 11; width: 72; rotation: line.on ? -6 : 0; t: root.t; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                    // A shortcut, a sum, a copied line: what has no program.
                    Rectangle { visible: line.emoji; x: 22; y: 13; width: 68; height: 68; radius: 34; color: root.c.card; Text { anchors.centerIn: parent; text: line.emoji; font.pixelSize: 40 } }
                    Sign { visible: !line.entry?.app && !shot.visible && !line.emoji; x: 36; y: 27; size: 40; weight: 2.4; name: line.kind?.[1] ?? "on"; color: line.ink }
                    // A copied picture, as high as the line.
                    Image { id: shot; visible: status === Image.Ready; x: 24; y: 11; height: 72; width: Math.min(260, height * implicitWidth / Math.max(1, implicitHeight)); fillMode: Image.PreserveAspectCrop; source: line.entry?.clip?.picture ?? ""; sourceSize.height: 144; asynchronous: true; cache: false }
                    Column {
                        x: shot.visible ? shot.x + shot.width + 20 : 112; anchors.verticalCenter: parent.verticalCenter
                        width: ends2.x - x - 14
                        // A new group of shortcuts begins, or goes on from above the first line.
                        Txt { t: root.t; visible: Command.tab === "keys" && !!line.entry?.group && (!line.index || Command.rows[line.place - 1]?.group !== line.entry.group); width: parent.width; text: line.entry?.group ?? ""; color: line.on ? line.ink : root.c.accText; font { pixelSize: 17; weight: Font.ExtraBold } }
                        Txt { t: root.t; width: parent.width; text: ((line.emoji ? line.entry.find : line.entry?.name) ?? "") + (line.asks ? "?" : ""); color: line.ink; font { pixelSize: line.entry?.plain ? 24 : 27; weight: Font.ExtraBold } }
                        Txt { t: root.t; visible: line.note && Command.tab !== "keys"; width: parent.width; elide: Text.ElideMiddle; text: line.note; color: line.faint; font.pixelSize: 20 }
                    }
                    Row {
                        id: ends2
                        anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                        spacing: 14
                        Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: Command.tab === "keys"; text: line.entry?.note ?? ""; color: line.ink; font.pixelSize: 20 }
                        Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: !line.entry?.clip && Command.tab !== "keys"; text: line.kind?.[0] ?? ""; color: line.faint; font.pixelSize: 20 }
                        Key { visible: !!line.entry?.clip; t: root.t; c: root.c; sign: "pin"; on: line.entry?.clip?.pinned ?? false; onClicked: Clipboard.pin(line.entry.clip) }
                        Key { visible: !!line.entry?.clip; t: root.t; c: root.c; sign: "x"; onClicked: Clipboard.remove(line.entry.clip) }
                        Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: !!line.entry?.run; width: 22; horizontalAlignment: Text.AlignRight; text: line.index + 1; color: line.ink; font.pixelSize: 20 }
                    }
                }
            }

            Txt {
                t: root.t
                x: 48; y: parent.height - 52; width: Command.tab === "clipboard" ? 706 : 804
                text: Command.tab === "clipboard" ? "ctrl p pins, del takes away.  " + Clipboard.rule : "tab: next page     > commands     = a sum     esc"
                color: root.c.muted
                font.pixelSize: Command.tab === "clipboard" ? 17 : 19
            }
            Key { visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 20 } t: root.t; c: root.c; text: "clear"; on: true; onClicked: Clipboard.forget() }
        }
    }
}
