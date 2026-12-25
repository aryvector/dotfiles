import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "Words.js" as Words

// The index at the back of the book. services/Command.qml finds and does things; this draws them and reads the keys.
// On the left page what was found, on the right one the apps as seals and the games, with the hours played where a book has
// its page numbers. It stands on the free part of the screen, clear of the bar, and the colophon right of it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: 6
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: over ? ExclusionMode.Ignore : ExclusionMode.Normal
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
    // The key that summons an app, as Hyprland has it. Asked for once, and not in the first frame.
    readonly property var letters: {
        // By the list of apps, not by the binds: with a loop over the binds Qt gave one of the apps the letter of another.
        const found = {}, summons = Binds.list.filter(bind => /^super \+ \S$/.test(bind.keys));
        for (const app of Apps.known) {
            const bind = summons.find(bind => bind.app === app[1]);
            if (bind) found[app[1]] = bind.keys.slice(-1);
        }
        return found;
    }
    Connections { target: Busy; function onBesideChanged() { if (Busy.beside && !Binds.list.length) Binds.refresh() } }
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

    component Head: Mono { t: root.t; color: root.c.muted; font { pixelSize: 16; letterSpacing: 1.3 } }

    Item {
        id: sheet
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { anchors.fill: parent; color: root.c.veil }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Rectangle {
            id: book
            x: Math.max(24, Math.min(150, sheet.width - 760 - width)); y: 180
            width: Math.min(1560, sheet.width - (sheet.height < 2300 ? 784 : 80)); height: 1020      // the colophon stands beside it, on an upright screen under it
            color: root.c.card
            border { width: 1; color: root.c.rule }
            readonly property real page: width / 2
            MouseArea { anchors.fill: parent }
            Rectangle { x: book.page; y: 1; width: 1; height: parent.height - 2; color: root.c.line }

            // ---- the left page
            Item {
                id: left
                x: 60
                width: book.page - 120; height: parent.height
                Head { y: 54; text: "// index" }
                Head {
                    y: 54; anchors.right: parent.right
                    readonly property string about: Command.about === "play" ? "games" : Command.about
                    text: Command.rows.length > root.shown ? `${Math.max(1, root.row + 1)} of ${Command.rows.length} ${about}` : Command.rows.length ? Command.rows.length + " " + about : about
                }
                TextInput {
                    id: input
                    y: 90
                    width: parent.width; height: 148
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    maximumLength: 200
                    text: Command.query
                    onTextEdited: Command.query = text
                    color: root.c.fg
                    selectionColor: root.c.fg; selectedTextColor: root.c.card
                    font { family: root.t.fonts.display; pixelSize: 96; italic: true }
                    // Does not blink: an open launcher that nobody uses draws nothing.
                    cursorDelegate: Item { Rectangle { x: 6; y: (input.height - 92) / 2 - 12; width: 3; height: 92; color: root.c.acc } }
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
                Serif { t: root.t; visible: !input.text; x: 22; y: 142; height: 50; text: "a name, a window, a file, a sum"; color: root.c.muted; font { pixelSize: 38; italic: true } }
                Rectangle { y: 238; width: parent.width; height: 2; color: root.c.rule }
                Serif { t: root.t; visible: !Command.rows.length; y: 272; width: parent.width; height: 34; text: Command.empty; color: root.c.muted; font { pixelSize: 28; italic: true } }
                Repeater {
                    model: root.shown
                    MouseArea {
                        id: line
                        required property int index
                        readonly property int place: index + root.first
                        readonly property var entry: Command.rows[place] ?? null
                        readonly property bool on: place === root.row
                        readonly property bool asks: !!entry && Command.armed === entry.id
                        readonly property bool pictured: !!entry?.app
                        readonly property string looked: input.text.trim().toLowerCase()
                        readonly property int found: looked && !asks ? (entry?.name ?? "").toLowerCase().indexOf(looked) : -1
                        visible: entry
                        x: -60; y: 240 + 100 * index
                        width: book.page - 60; height: 100
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + place }
                        onClicked: { Command.sel = Command.tiles.length + place; Command.run(entry) }
                        onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)

                        Ribbon { visible: line.on; x: 1; y: 28; width: 44; color: root.t.dark.obi }
                        Seal { visible: line.pictured; x: 60; y: 28; width: 44; height: 44; t: root.t; ink: root.c.fg; ground: root.c.card; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                        // What was typed, underlined where it stands in the name.
                        TextMetrics { id: before; font: name.font; text: name.text.slice(0, line.found) }
                        TextMetrics { id: match; font: name.font; text: name.text.slice(Math.max(0, line.found), Math.max(0, line.found) + line.looked.length) }
                        Rectangle { visible: line.found >= 0; x: name.x + before.advanceWidth; y: name.y + 42; width: Math.min(match.advanceWidth, name.width - before.advanceWidth); height: 2; color: root.c.acc }
                        Serif {
                            id: name
                            t: root.t
                            x: line.pictured ? 126 : 60; y: group.visible ? 24 : 16; height: 44
                            visible: !shot.visible
                            width: line.width - x - (tools.visible ? tools.width + 20 : 0) - key.width - 30
                            text: (line.entry?.name ?? "") + (line.asks ? "?" : "")
                            color: root.c.fg
                            font.pixelSize: line.entry?.plain ? 28 : 36
                        }
                        Mono {
                            t: root.t
                            visible: !shot.visible
                            x: name.x; y: name.y + 48; width: name.width
                            elide: Text.ElideMiddle
                            text: line.asks ? "enter again: yes · esc: no" : [Command.tab === "all" ? Words.kind(line.entry?.id ?? "") : "", line.entry?.note ?? ""].filter(part => part).join(" · ")
                            color: line.asks ? root.c.acc : root.c.muted
                            font.pixelSize: 17
                        }
                        // A copied picture, as high as the line.
                        Image { id: shot; visible: status === Image.Ready; x: 60; y: 8; height: 84; width: Math.min(300, height * implicitWidth / Math.max(1, implicitHeight)); fillMode: Image.PreserveAspectCrop; source: line.entry?.clip?.picture ?? ""; sourceSize.height: 168; asynchronous: true; cache: false }
                        Row {
                            id: tools
                            visible: !!line.entry?.clip
                            anchors { right: key.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            component Tool: Key { t: root.t; ink: root.c.fg; faint: root.c.muted; back: root.c.card; button: true }
                            Tool { key: line.entry?.clip?.pinned ? "pinned" : "pin"; strong: line.entry?.clip?.pinned ?? false; onClicked: Clipboard.pin(line.entry.clip) }
                            Tool { key: "×"; onClicked: Clipboard.remove(line.entry.clip) }
                        }
                        // A new group of shortcuts begins, or goes on from above the first line.
                        Mono { t: root.t; id: group; visible: Command.tab === "keys" && !!line.entry?.group && (!line.index || Command.rows[line.place - 1]?.group !== line.entry.group); x: 60; y: 5; text: "// " + (line.entry?.group ?? ""); color: root.c.acc; font { pixelSize: 15; letterSpacing: 1.3 } }
                        Key { id: key; t: root.t; visible: !!line.entry?.run; anchors { right: parent.right; verticalCenter: parent.verticalCenter } ink: line.on ? root.c.fg : root.c.muted; faint: root.c.line; back: root.c.card; strong: line.on; key: line.on ? "enter" : "alt " + (line.index + 1) }
                        Dashes { x: 60; y: 99; width: parent.width - 60; color: root.c.line }
                    }
                }
                Dashes { y: parent.height - 116; width: parent.width; color: root.c.muted }
                Column {
                    y: parent.height - 100
                    spacing: 6
                    component Hint: Key { t: root.t; ink: root.c.fg; faint: root.c.muted }
                    Row {
                        spacing: 5
                        transformOrigin: Item.TopLeft
                        scale: Math.min(1, left.width / implicitWidth)       // eight of them on a narrow page
                        Repeater {
                            model: Command.tabs
                            Key { required property string modelData; t: root.t; ink: root.c.fg; faint: root.c.muted; back: root.c.card; key: modelData === "play" ? "games" : modelData; button: true; strong: modelData === Command.tab; onClicked: Command.tab = modelData }
                        }
                    }
                    Row {
                        visible: Command.tab === "clipboard"
                        spacing: 14
                        Key { t: root.t; ink: root.c.fg; faint: root.c.muted; back: root.c.card; visible: Clipboard.items.some(item => !item.pinned); key: "clear"; button: true; onClicked: Clipboard.forget() }
                        Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, left.width - 90); text: Clipboard.rule; color: root.c.muted; font.pixelSize: 16 }
                    }
                    Row { visible: Command.tab !== "clipboard"; spacing: 20; Hint { key: "tab"; label: "next list" } Hint { key: ">"; label: "commands" } Hint { key: "="; label: "a sum" } Hint { key: "ctrl k"; label: "every key" } }
                }
            }

            // ---- the right page
            Item {
                x: book.page + 60
                width: book.page - 120; height: parent.height
                // The games, unless they stand on the left page already: then the windows that are open.
                readonly property bool swapped: Command.about === "play"
                readonly property var games: Command.open ? (swapped ? Command.windows() : Command.games).slice(0, 7) : []
                id: recto
                property string named: ""        // the seal under the mouse
                // The eight apps used most, then the ones that a letter summons.
                readonly property var seals: {
                    if (!Command.open) return [];
                    const rest = Command.appsByUse.slice(8), summoned = entry => entry.app.emblem in root.letters;
                    return [...Command.appsByUse.slice(0, 8), ...rest.filter(summoned), ...rest.filter(entry => !summoned(entry))].slice(0, 16);
                }
                Head { y: 54; text: "// summon · super + the letter" }
                Head { y: 54; anchors.right: parent.right; text: recto.named || (Command.home && Command.tiles[Command.sel]?.app.name.toLowerCase()) || "again to go back" }
                Grid {
                    y: 96
                    columns: 8
                    rowSpacing: 22
                    Repeater {
                        model: 16
                        MouseArea {
                            id: tile
                            required property int index
                            // On the first page the arrows go through the first eight; while something is looked for the mouse still can.
                            readonly property var entry: recto.seals[index] ?? null
                            readonly property bool on: Command.home && index === Command.sel || containsMouse
                            opacity: entry ? 1 : 0
                            enabled: entry
                            width: recto.width / 8; height: 83
                            hoverEnabled: true
                            onPositionChanged: event => { if (Command.home && index < 8 && root.hover(this, event)) Command.sel = index }
                            onContainsMouseChanged: recto.named = containsMouse && entry ? entry.app.name.toLowerCase() : ""
                            onClicked: Command.run(entry)
                            Rectangle { visible: tile.on; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: -6 } width: 68; height: 68; color: "transparent"; border { width: 2; color: root.c.acc } }
                            Seal { anchors.horizontalCenter: parent.horizontalCenter; width: 56; height: 56; t: root.t; ink: root.c.fg; ground: root.c.card; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                            Mono { t: root.t; y: 64; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.letters[tile.entry?.app.emblem] ?? ""; color: tile.on ? root.c.fg : root.c.muted; font.pixelSize: 17 }
                        }
                    }
                }
                Head { y: 308; text: recto.swapped ? "// open windows" : "// games · by last played" }
                Head { y: 308; anchors.right: parent.right; visible: recto.games.length > 0 && !recto.swapped; text: recto.games.length + " of " + Command.games.length; color: root.c.acc }
                Dashes { y: 340; width: parent.width; color: root.c.muted }
                Repeater {
                    model: recto.games
                    MouseArea {
                        id: game
                        required property var modelData
                        required property int index
                        y: 341 + 58 * index
                        width: recto.width; height: 58
                        hoverEnabled: true
                        onClicked: Command.run(modelData)
                        readonly property var facts: modelData.note.split(" · ")
                        readonly property string hours: facts.find(fact => / h$/.test(fact)) ?? ""
                        Serif { id: title; t: root.t; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 5 } width: Math.min(implicitWidth, parent.width - 260); height: 36; text: game.modelData.name; color: root.c.fg; font { pixelSize: 28; underline: game.containsMouse } }
                        Mono { id: from; t: root.t; anchors { left: title.right; leftMargin: 14; verticalCenter: parent.verticalCenter; verticalCenterOffset: 3 } text: game.facts[0]; color: root.c.muted; font.pixelSize: 16 }
                        Dashes { x: from.x + from.width + 14; y: 37; width: Math.max(0, (many.text ? many.x - 14 : parent.width) - x); pattern: [1, 2]; weight: 2; color: root.c.dots }
                        Mono { id: many; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: 3 } text: game.hours; color: game.index ? root.c.fg : root.c.acc }
                        Dashes { y: 57; width: parent.width; color: root.c.line }
                    }
                }
                Serif { t: root.t; visible: !recto.games.length; y: 370; width: parent.width; height: 34; text: recto.swapped ? "Nothing is open." : "No games on this machine yet."; color: root.c.muted; font { pixelSize: 28; italic: true } }
                Dashes { y: parent.height - 84; width: parent.width; color: root.c.muted }
                Row {
                    y: parent.height - 66
                    spacing: 8
                    Key { t: root.t; ink: root.c.fg; key: "super" }
                    Key { t: root.t; ink: root.c.fg; key: "v"; label: "opens the index on the clipboard" }
                }
            }
        }
    }
}
