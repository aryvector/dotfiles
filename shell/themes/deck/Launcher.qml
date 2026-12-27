import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// Command: the launcher, one bracketed readout in the middle of the screen. services/Command.qml finds and does things,
// this draws them and reads the keys. On a sheet 1440 units high, scaled to the screen.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real tall: (screen?.height ?? 1440) / unit
    property bool over: false       // opened on purpose over a fullscreen window, where there is no bar
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: Command.home ? 6 : 7
    readonly property int row: Command.sel - Command.tiles.length
    readonly property var entry: Command.tiles[Command.sel] ?? Command.rows[row] ?? null
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    margins { top: over ? 0 : 48 * unit; bottom: over ? 0 : 33 * unit }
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
        if (!Binds.list.length) keys.start();
    }
    // For the line about an app's own key. Once, and not before the first frame is out.
    Timer { id: keys; interval: 150; onTriggered: Binds.refresh() }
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
            // For tools/check-launch.py, the same as in menu. No text of the clipboard: its entries are only numbered.
            IpcHandler {
                target: "command"
                function state(): string {
                    return JSON.stringify({ open: root.visible, tab: Command.tab, query: Command.query, tiles: Command.tiles.length, rows: Command.rows.length, sel: Command.sel, first: root.first,
                        id: root.entry?.id ?? "", armed: Command.armed, said: Command.word ? Command.word.name + ": " + Command.word.says : "", empty: Command.empty,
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

    component Dim: Mono { k: root.k; color: root.c.muted }
    component Caption: Dim { font { pixelSize: 14; letterSpacing: 1.12 } }

    Item {
        width: root.wide
        height: root.tall
        y: -root.margins.top
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { anchors.fill: parent; color: Qt.alpha(root.c.bg, 0.5) }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Rectangle {
            id: sheet
            // Left of the settings, whatever the screen is wide.
            x: Math.max(24, Math.min(Math.round((root.wide - width) / 2) - 40, root.wide - 1920)); y: 236 + (root.tall - 1440) / 2
            width: 1200; height: 900
            color: root.c.bg
            border { width: 1; color: root.c.edge }
            Bracket { anchors { fill: parent; margins: -14 } ink: root.c.acc; arm: 44; thick: 4 }
            MouseArea { anchors.fill: parent }

            // ---- what is typed
            Mono { id: arrow; k: root.k; x: 28; anchors.verticalCenter: input.verticalCenter; text: ">"; color: root.c.accText; font { pixelSize: 34; bold: true } }
            TextInput {
                id: input
                x: 68; y: 1
                width: hits.x - x - 24; height: 91
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.c.fg
                selectionColor: root.c.acc
                selectedTextColor: root.c.onAcc
                font { family: root.k.fonts.mono; pixelSize: 34; bold: true }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item {
                    Rectangle { x: input.length && input.cursorPosition === input.length ? 14 : 0; y: (parent.height - height) / 2; width: input.cursorPosition === input.length ? 18 : 3; height: 38; color: root.c.acc }
                }
                Keys.onPressed: event => {
                    if (Command.pick(event, root.first, root.shown)) return;
                    const ctrl = event.modifiers & Qt.ControlModifier, clip = root.entry?.clip;
                    event.accepted = true;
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
            Dim { visible: !input.text; x: 98; anchors.verticalCenter: input.verticalCenter; text: "a name, a window, a file, = 2+2 or > lock"; font.pixelSize: 18 }
            Dim {
                id: hits
                anchors { right: parent.right; rightMargin: 28; verticalCenter: input.verticalCenter }
                readonly property int many: Command.rows.length
                text: Command.home ? "" : (many === 1 ? "1 hit" : many + " hits") + " in " + (Command.sum ? "sums" : Command.order ? "commands" : Command.tab === "all" ? "windows, apps, games, projects, files" : Command.tab) + (Command.tab === "clipboard" && many ? " · ctrl p pins, del removes" : "")
            }
            Rectangle { y: 92; width: parent.width; height: 1; color: root.c.line }

            // ---- the lists
            Row {
                x: 1; y: 93
                Repeater {
                    model: Command.tabs
                    Item {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: name.implicitWidth + 41; height: 47
                        Mono { id: name; k: root.k; anchors.centerIn: parent; text: tab.modelData === "play" ? "games" : tab.modelData; color: tab.on || point.containsMouse ? root.c.fg : root.c.muted; font.bold: tab.on }
                        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: root.c.line }
                        Rectangle { visible: tab.on; y: 44; width: parent.width; height: 3; color: root.c.acc }
                        MouseArea { id: point; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                    }
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: 20 }
                y: 102
                spacing: 12
                Btn { visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); k: root.k; height: 28; text: "clear"; onClicked: Clipboard.forget() }
                Key { k: root.k; text: "tab" }
                Dim { anchors.verticalCenter: parent.verticalCenter; text: "next list" }
            }
            Rectangle { y: 140; width: parent.width; height: 1; color: root.c.line }
            Rectangle { x: 740; y: 141; width: 1; height: 697; color: root.c.line }

            // ---- the apps used most
            Caption { visible: Command.home; x: 20; y: 154; text: "// apps · most used" }
            Row {
                x: 20; y: 184
                Repeater {
                    model: 8
                    Item {
                        id: tile
                        required property int index
                        readonly property var entry: Command.tiles[index] ?? null
                        readonly property bool on: index === Command.sel
                        visible: entry
                        width: 88; height: 100
                        Rectangle { visible: tile.on; anchors.fill: parent; color: root.c.lit; Bracket { anchors { fill: parent; margins: -4 } ink: root.c.acc; arm: 18; thick: 3 } }
                        Emblem { x: 14; y: 8; width: 60; height: 60; k: root.k; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                        Mono { k: root.k; y: 74; x: 2; width: 84; horizontalAlignment: Text.AlignHCenter; text: tile.entry?.app.name.toLowerCase() ?? ""; color: tile.on ? root.c.fg : root.c.muted; font.pixelSize: 14 }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                            onClicked: Command.run(tile.entry)
                        }
                    }
                }
            }
            Caption {
                readonly property int launchers: Object.keys(Games.counts).length
                visible: Command.home
                x: 20; y: 306
                text: "// " + Command.about + (Command.about === "play" ? ` · ${launchers} launcher${launchers === 1 ? "" : "s"}, ${Games.all} game${Games.all === 1 ? "" : "s"}` : "")
            }

            // ---- what was found
            Column {
                visible: !Command.rows.length
                x: 20; y: Command.home ? 350 : 380
                width: 720
                spacing: 12
                Dim { anchors.horizontalCenter: parent.horizontalCenter; text: Command.empty || (Command.home ? "no window is open" : ""); font.pixelSize: 18 }
            }
            Item {
                x: 20; y: Command.home ? 334 : 155
                Repeater {
                    model: 7
                    Item {
                        id: line
                        required property int index
                        readonly property int place: index + root.first
                        readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                        readonly property bool on: place === root.row
                        readonly property bool asks: !!entry && Command.armed === entry.id
                        readonly property string kind: entry?.id.split(":")[0] ?? ""
                        // A key stands in the list as itself, and what it does under it.
                        readonly property string title: !entry ? "" : kind === "key" ? entry.note : /^(app|game|do)$/.test(kind) ? entry.name.toLowerCase() : entry.name
                        readonly property string under: !entry ? "" : asks ? "enter again: yes · esc: no" : (kind === "key" ? entry.name : entry.note) || ({ clip: "copied", app: "program" })[kind] || ""
                        visible: entry
                        y: height * index
                        width: 700; height: Command.home ? 82 : 90
                        Rectangle {
                            visible: line.on
                            anchors { fill: parent; topMargin: 4; bottomMargin: 5 }
                            color: root.c.lit
                            Bracket { anchors { fill: parent; margins: -4 } ink: line.asks ? root.c.warn : root.c.acc; arm: 18; thick: 3 }
                        }
                        Dash { visible: !line.on && line.index < root.shown - 1; k: root.k; y: parent.height - 1; width: parent.width }
                        // A new group of shortcuts begins, or goes on from above the first line.
                        Caption { id: group; visible: Command.tab === "keys" && !!line.entry?.group && (!line.index || Command.rows[line.place - 1]?.group !== line.entry.group); x: 86; y: 7; text: "// " + (line.entry?.group ?? ""); color: root.c.accText }
                        Image { id: shot; visible: status === Image.Ready; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 150; height: 68; fillMode: Image.PreserveAspectCrop; source: line.entry?.clip?.picture ?? ""; sourceSize.width: 300; asynchronous: true; cache: false; Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: line.on ? root.c.acc : root.c.edge } } }
                        Emblem {
                            visible: !!line.entry?.app
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: 56; height: 56
                            k: root.k
                            on: line.on
                            app: line.entry?.app ?? ({ emblem: "", name: " " })
                        }
                        Rectangle {
                            visible: !line.entry?.app && !shot.visible
                            x: 18
                            anchors.verticalCenter: parent.verticalCenter
                            width: 48; height: 48
                            color: root.c.card
                            border { width: 1; color: root.c.line }
                            Mono { k: root.k; anchors.centerIn: parent; text: line.kind === "key" ? (line.entry?.note.split(" + ").pop() ?? "").slice(0, 4) : line.kind === "sum" ? "=" : line.place + 1; color: root.c.accText; font.bold: true }
                        }
                        Column {
                            x: shot.visible ? 180 : 86
                            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: group.visible ? 11 : 0 }
                            width: marks.x - x - 20
                            spacing: 2
                            Mono { k: root.k; width: parent.width; text: line.title + (line.asks ? "?" : ""); font { pixelSize: 20; bold: true } }
                            Mono { k: root.k; width: parent.width; text: line.under; elide: line.kind === "file" || line.kind === "project" ? Text.ElideMiddle : Text.ElideRight; color: line.asks ? root.c.warn : root.c.muted }
                        }
                        Row {
                            id: marks
                            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            z: 1
                            spacing: line.entry?.clip ? 8 : 24
                            Btn { k: root.k; visible: !!line.entry?.clip; height: 30; on: line.entry?.clip?.pinned ?? false; text: line.entry?.clip?.pinned ? "pinned" : "pin"; onClicked: Clipboard.pin(line.entry.clip) }
                            Btn { k: root.k; visible: !!line.entry?.clip; width: 34; height: 30; text: "×"; size: 18; onClicked: Clipboard.remove(line.entry.clip) }
                            Tag { visible: !line.entry?.clip; k: root.k; anchors.verticalCenter: parent.verticalCenter; hollow: !line.on; warn: line.asks; text: ({ app: "program", key: "shortcut", do: "action" })[line.kind] ?? line.kind }
                            Key { k: root.k; visible: line.kind !== "key"; on: line.on; text: line.on ? "enter" : line.index + 1 }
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
            }

            Reading { x: 769; y: 167; width: 403; height: 652; k: root.k; unit: root.unit; entry: root.entry; showing: root.visible }

            // ---- the keys
            Rectangle { y: 838; width: parent.width; height: 1; color: root.c.line }
            Row {
                x: 28; y: 855
                spacing: 10
                Key { k: root.k; text: "↑" }
                Key { k: root.k; text: "↓" }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "move" }
                Item { width: 6; height: 1 }
                Key { k: root.k; text: "alt 1" }
                Dim { anchors.verticalCenter: parent.verticalCenter; text: "to" }
                Key { k: root.k; text: root.shown }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "pick" }
                Item { width: 6; height: 1 }
                Key { k: root.k; text: "esc" }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "close" }
            }
            Dim {
                anchors { right: parent.right; rightMargin: 28 }
                y: 859
                textFormat: Text.StyledText
                readonly property string strong: `<font color="${root.c.fg}"><b>`
                text: Command.tab === "clipboard" ? Clipboard.rule : `type ${strong}=</b></font> to calculate · ${strong}&gt;</b></font> for commands · ${strong}ctrl k</b></font> every key`
            }
        }
    }
}
