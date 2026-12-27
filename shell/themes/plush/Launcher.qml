import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "words.js" as Words

// The launcher: the shark opens its mouth. services/Command.qml finds and does things; this draws them and reads the keys.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: Command.home ? 3 : 5       // the toys of the first page take the room of two rows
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
        id: shark
        // Beside the switches at the left edge, or in the middle when it is alone.
        x: Math.max(Busy.beside ? 846 : 0, Math.min(860, (root.width / root.unit - 880) / 2)) * root.unit
        y: 110 * root.unit + Math.max(0, (root.height / root.unit - 1440) / 3) * root.unit
        width: 900; height: 1290
        scale: root.unit
        transformOrigin: Item.TopLeft
        Sewn { t: root.t; light: Look.light; name: "mouth"; anchors.fill: parent }
        MouseArea { x: 20; y: 60; width: 840; height: 1190 }        // a click on the shark is not a click elsewhere

        // ---- what is looked for
        Rectangle {
            x: 156; y: 456; width: 568; height: 76; radius: 38
            color: root.c.field
            border { width: 6; color: root.c.line }
            Sign { x: 26; y: 21; size: 34; weight: 3; name: "find"; color: root.c.fg }
            TextInput {
                id: input
                x: 78; width: count.x - x - 12; height: 76
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.c.fg
                selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
                font { family: root.t.fonts.display; pixelSize: 36 }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item { Rectangle { x: 1; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 40; radius: 2; color: root.c.accText } }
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
            Txt { t: root.t; visible: !input.text; x: 86; anchors.verticalCenter: parent.verticalCenter; text: Command.tab === "all" ? "feed me a word" : "in " + Command.tab; color: root.c.muted; font.pixelSize: 25 }
            Txt {
                id: count
                t: root.t
                anchors { right: parent.right; rightMargin: clear.visible ? 122 : 28; verticalCenter: parent.verticalCenter }
                text: Command.home || !Command.rows.length ? "" : Command.rows.length > root.shown ? `${Math.max(1, root.row + 1)} of ${Command.rows.length}` : Command.rows.length + " found"
                color: root.c.fg; font.pixelSize: 20
            }
            Pill { id: clear; visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } t: root.t; c: root.c; text: "clear"; on: true; onClicked: Clipboard.forget() }
        }

        // ---- the toys used most, on the first page
        Grid {
            visible: Command.home
            x: 146; y: 546
            columns: 4
            Repeater {
                model: Command.tiles
                Item {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool on: index === Command.sel
                    width: 147; height: 100
                    Rectangle { visible: tile.on; anchors { fill: parent; leftMargin: 6; rightMargin: 6; topMargin: 1; bottomMargin: 1 } radius: 30; color: root.c.gumText; border { width: 5; color: root.c.line } }
                    Toy { x: 45; y: 8; width: 58; t: root.t; c: root.c; app: tile.modelData.app }
                    Txt { t: root.t; x: 12; y: 69; width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; text: tile.modelData.app.name.toLowerCase(); color: tile.on ? root.c.onAcc : root.c.onGum; font { pixelSize: 18; weight: Font.DemiBold } }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index } onClicked: Command.run(tile.modelData) }
                }
            }
        }

        // ---- what was found
        Txt { t: root.t; visible: !Command.rows.length; x: 170; y: Command.home ? 790 : 590; width: 540; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 4; text: Command.home ? "no window is open yet" : Command.empty; color: root.c.onGum; font { pixelSize: 27; weight: Font.DemiBold } }
        Repeater {
            model: 5
            MouseArea {
                id: line
                required property int index
                readonly property int place: index + root.first
                readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                readonly property bool on: place === root.row
                readonly property bool asks: !!entry && Command.armed === entry.id
                readonly property color ink: on ? root.c.onAcc : root.c.onGum
                readonly property color faint: on ? root.c.onAcc : root.c.gumText
                readonly property var kind: Words.kind(entry?.id ?? "")
                readonly property int slot: index + (Command.home ? 2 : 0)
                readonly property int thin: Math.max(0, slot - 2) * 6        // the mouth is narrower further down
                readonly property string note: asks ? "enter again: yes · esc: no" : entry?.note ?? ""
                visible: entry
                x: 146 + thin; y: 554 + 100 * slot
                width: 588 - 2 * thin; height: 88
                hoverEnabled: true
                onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + place }
                onClicked: { Command.sel = Command.tiles.length + place; Command.run(entry) }
                onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)

                Rectangle { anchors.fill: parent; radius: 44; color: line.asks ? root.c.foam : line.on ? root.c.gumText : root.c.gum; border { width: line.on ? 6 : 0; color: root.c.line } }
                Toy { visible: !!line.entry?.app; x: 24; y: 16; width: 56; t: root.t; c: root.c; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                Sign { visible: !line.entry?.app && !shot.visible; x: 34; y: 25; size: 38; name: line.kind?.[1] ?? "right"; color: line.asks ? root.c.fg : line.ink }
                // A copied picture, as high as the line.
                Image { id: shot; visible: status === Image.Ready; x: 34; y: 10; height: 68; width: Math.min(260, height * implicitWidth / Math.max(1, implicitHeight)); fillMode: Image.PreserveAspectCrop; source: line.entry?.clip?.picture ?? ""; sourceSize.height: 136; asynchronous: true; cache: false }
                Column {
                    visible: !shot.visible
                    x: 96; anchors.verticalCenter: parent.verticalCenter
                    width: ends.x - x - 14
                    // A new group of shortcuts begins, or goes on from above the first line.
                    Txt { t: root.t; visible: Command.tab === "keys" && !!line.entry?.group && (!line.index || Command.rows[line.place - 1]?.group !== line.entry.group); width: parent.width; text: line.entry?.group ?? ""; color: line.faint; font { pixelSize: 17; weight: Font.DemiBold } }
                    Txt { t: root.t; width: parent.width; text: (line.entry?.name ?? "") + (line.asks ? "?" : ""); color: line.asks ? root.c.fg : line.ink; font { pixelSize: line.entry?.plain ? 23 : 26; weight: Font.DemiBold } }
                    Txt { t: root.t; visible: line.note && Command.tab !== "keys"; width: parent.width; elide: Text.ElideMiddle; text: line.note; color: line.asks ? root.c.accText : line.faint; font.pixelSize: 18 }
                }
                Row {
                    id: ends
                    anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: Command.tab === "keys"; text: line.entry?.note ?? ""; color: line.ink; font { pixelSize: 20; weight: Font.DemiBold } }
                    Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: !line.entry?.clip && Command.tab !== "keys"; text: line.kind?.[0] ?? ""; color: line.asks ? root.c.fg : line.ink; font.pixelSize: 21 }
                    Pill { visible: !!line.entry?.clip; t: root.t; c: root.c; sign: "pin"; on: line.entry?.clip?.pinned ?? false; onClicked: Clipboard.pin(line.entry.clip) }
                    Pill { visible: !!line.entry?.clip; t: root.t; c: root.c; sign: "x"; onClicked: Clipboard.remove(line.entry.clip) }
                    Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: !!line.entry?.run; width: 12; horizontalAlignment: Text.AlignRight; text: line.index + 1; color: line.asks ? root.c.fg : line.faint; font.pixelSize: 18 }
                }
            }
        }

        // ---- the tongue has the drawers, the lip says how
        Row {
            anchors.horizontalCenter: parent.left
            anchors.horizontalCenterOffset: 440
            y: 1062
            Repeater {
                model: Command.tabs
                Item {
                    id: tab
                    required property string modelData
                    readonly property bool on: modelData === Command.tab
                    width: name.implicitWidth + 14; height: 38
                    Rectangle { visible: tab.on || at.containsMouse; anchors.fill: parent; radius: 19; color: tab.on ? root.c.gumText : root.c.gum; border { width: tab.on ? 4 : 0; color: root.c.line } }
                    Txt { id: name; t: root.t; anchors.centerIn: parent; text: tab.modelData; color: tab.on ? root.c.onAcc : root.c.onGum; font { pixelSize: 18; weight: Font.DemiBold } }
                    MouseArea { id: at; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                }
            }
        }
        Txt {
            t: root.t
            x: 190; y: 1152; width: 500
            horizontalAlignment: Text.AlignHCenter
            text: Command.tab === "clipboard" ? Clipboard.rule : "tab next · > commands · = a sum · esc"
            color: Look.light ? root.c.fg : root.c.onFur
            font { pixelSize: Command.tab === "clipboard" ? 17 : 19; weight: Font.DemiBold }
        }
    }
}
