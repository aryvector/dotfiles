import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "words.js" as Words

// The launcher. services/Command.qml finds and does things; this draws them and reads the keys. The table comes nearer, and what was
// found stands on the label of the jam jar. Over a fullscreen window only the label comes.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: Command.home ? 3 : 5           // the apps of the first page take the room of two rows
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

    readonly property var letters: Words.letters(Binds.list)
    readonly property bool scene: !over && Themes.sourceOf("Bar", Themes.now) === "jam"

    Item {
        id: sheet
        width: root.width / root.unit
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { visible: !root.scene || !table.hers && !table.lost; anchors.fill: parent; color: root.over ? "transparent" : root.c.veil }
        Item {
            visible: root.scene
            y: 60; width: parent.width; height: parent.height - 60
            clip: true
            Table {
                id: table
                readonly property int ears: lost ? 700 : 542        // the upper end of the one in the jar
                y: -60; width: parent.width; height: sheet.height
                t: root.t; light: Look.light; picture: Look.picture("jam"); needed: root.visible
                k: Math.max(1.47, (height - 70) / (1707 - ears), width / 2560 * 1.2)
                at: Qt.point(width > height ? 2560 - width / k : 1640 - width / k / 2, ears - 70 / k)     // upright: the jar in the middle
            }
            Rectangle { visible: !table.hers && !table.lost; anchors.fill: parent; color: root.c.veil }
            Choc { y: -64; width: parent.width; c: root.c }
        }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Paper {
            id: book
            readonly property real jar: root.scene && !(!table.hers && !table.lost) ? (1640 - table.at.x) * table.k : parent.width / 2
            width: 900; height: 512
            x: Math.max(40, Math.min(parent.width - width - 40, jar - width / 2))
            y: root.scene && !(!table.hers && !table.lost) ? Math.min(parent.height - height - 44, 70 + 558 * table.k) : Math.max(130, parent.height * .4 - 256)
            c: root.c; seed: 7; r: 20
            stops: true

            Rectangle {
                id: field
                x: 28; y: 24
                width: parent.width - 56; height: 66
                radius: 22
                color: root.c.field
                border { width: 4; color: Look.light ? root.c.line : root.c.rim }
                Sign { x: 22; anchors.verticalCenter: parent.verticalCenter; name: "find"; size: 30; thick: 2.8; color: root.c.fg }
                TextInput {
                    id: input
                    x: 70
                    width: 460; height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    maximumLength: 200
                    text: Command.query
                    onTextEdited: Command.query = text
                    color: root.c.fg
                    selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
                    font { family: root.t.fonts.display; pixelSize: 34 }
                    // Does not blink: an open launcher that nobody uses draws nothing.
                    cursorDelegate: Item { Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 38; radius: 2; color: root.c.accText } }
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
                Word {
                    t: root.t
                    anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                    text: !Command.text ? "an app, a window, a file, a sum" : Command.rows.length > root.shown ? `${Math.max(1, root.row + 1)} of ${Command.rows.length} found` : Command.rows.length ? `${Command.rows.length} found` : ""
                    color: root.c.muted
                    font.pixelSize: 19
                }
            }

            Row {
                x: 28; y: 102
                transformOrigin: Item.TopLeft
                scale: Math.min(1, (parent.width - 56 - (clear.visible ? 110 : 0)) / implicitWidth)
                Repeater {
                    model: Command.tabs
                    Rectangle {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: called.implicitWidth + 32; height: 38; radius: 15
                        color: on ? root.c.acc : pick.containsMouse ? root.c.raised : "transparent"
                        Word { id: called; t: root.t; anchors.centerIn: parent; text: tab.modelData; color: tab.on ? root.c.onAcc : root.c.muted; font.pixelSize: 19 }
                        MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                    }
                }
            }
            Push { id: clear; visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); x: parent.width - width - 28; y: 102; t: root.t; c: root.c; text: "clear"; size: 18; onClicked: Clipboard.forget() }

            // ---- the apps used most, on the first page
            Row {
                visible: Command.home
                x: 24; y: 150
                Repeater {
                    model: Command.tiles
                    Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool on: index === Command.sel
                        width: 106.5; height: 114
                        Rectangle { visible: tile.on; anchors { fill: parent; margins: 2 } radius: 20; color: root.c.acc }
                        Emblem { x: 21; y: 9; width: 64; height: 64; t: root.t; app: tile.modelData.app; on: tile.on }
                        Word { t: root.t; y: 80; x: 5; width: parent.width - 10; horizontalAlignment: Text.AlignHCenter; text: tile.modelData.app.name.toLowerCase(); color: tile.on ? root.c.onAcc : root.c.fg; font.pixelSize: 17 }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index } onClicked: Command.run(tile.modelData) }
                    }
                }
            }

            // ---- what was found
            Word { t: root.t; visible: !Command.rows.length; x: 44; y: Command.home ? 288 : 176; width: parent.width - 88; maximumLineCount: 3; wrapMode: Text.Wrap; text: Command.home ? "no window is open yet. enter starts what is chosen above." : Command.empty; color: root.c.muted }
            Repeater {
                model: 5
                MouseArea {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                    readonly property bool on: place === root.row
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property color ink: on ? root.c.onAcc : root.c.fg
                    readonly property string looked: input.text.trim().toLowerCase()
                    readonly property int found: looked && !asks ? (entry?.name ?? "").toLowerCase().indexOf(looked) : -1
                    visible: entry
                    x: 28; y: (Command.home ? 270 : 150) + 62 * index
                    width: book.width - 56; height: 62
                    hoverEnabled: true
                    onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + place }
                    onClicked: { Command.sel = Command.tiles.length + place; Command.run(entry) }
                    onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)

                    Rectangle { visible: line.on; anchors { fill: parent; topMargin: 1; bottomMargin: 1 } radius: 20; color: root.c.acc }
                    Emblem { visible: !!line.entry?.app; x: 16; y: 8; width: 46; height: 46; t: root.t; app: line.entry?.app ?? ({ emblem: "", name: " " }); on: line.on }
                    Sign { visible: !line.entry?.app && !shot.visible; x: 24; y: 16; size: 30; name: Words.sign(line.entry?.id ?? ""); color: line.ink }
                    // What was typed, underlined where it stands in the name.
                    TextMetrics { id: before; font: name.font; text: name.text.slice(0, line.found) }
                    TextMetrics { id: match; font: name.font; text: name.text.slice(Math.max(0, line.found), Math.max(0, line.found) + line.looked.length) }
                    TextMetrics { id: whole; font: name.font; text: name.text }
                    Rectangle { visible: line.found >= 0 && name.visible; x: name.x + before.advanceWidth; y: name.y + 30; width: Math.min(match.advanceWidth, name.width - before.advanceWidth); height: 3; radius: 1.5; color: line.on ? root.c.onAcc : root.c.accText }
                    // A new group of shortcuts begins, or goes on from above the first line.
                    Word { id: group; t: root.t; visible: Command.tab === "keys" && !!line.entry?.group && (!line.index || Command.rows[line.place - 1]?.group !== line.entry.group); x: 78; y: 3; text: line.entry?.group ?? ""; color: line.on ? root.c.onAcc : root.c.accText; font.pixelSize: 16 }
                    Word {
                        id: name
                        t: root.t
                        visible: !shot.visible
                        x: 78; y: group.visible ? 23 : 15
                        width: Math.min(Math.ceil(whole.advanceWidth) + 3, line.width - 78 - caps.width - 24 - Math.min(200, fact.implicitWidth))
                        text: (line.entry?.name ?? "") + (line.asks ? "?" : "")
                        color: line.ink
                        font.pixelSize: 24
                    }
                    Word {
                        id: fact
                        t: root.t
                        visible: !shot.visible
                        x: name.x + name.width + 18; y: 19; width: line.width - x - caps.width - 24
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideMiddle
                        text: line.asks ? "enter again: yes, esc: no" : [Command.tab === "all" ? Words.kind(line.entry?.id ?? "") : "", line.entry?.note ?? ""].filter(part => part).join(" · ")
                        color: line.on ? root.c.onAcc : root.c.muted
                        font.pixelSize: 18
                    }
                    // A copied picture, as high as the line.
                    Image { id: shot; visible: status === Image.Ready; x: 18; y: 6; height: 50; width: Math.min(300, height * implicitWidth / Math.max(1, implicitHeight)); fillMode: Image.PreserveAspectCrop; source: line.entry?.clip?.picture ?? ""; sourceSize.height: 100; asynchronous: true; cache: false; Rectangle { anchors { fill: parent; margins: -3 } radius: 6; color: "transparent"; border { width: 3; color: line.on ? root.c.onAcc : root.c.line } } }
                    Row {
                        id: caps
                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        // Of a window only when its app has no other: the key goes to the one used last.
                        readonly property bool alone: /^app:/.test(line.entry?.id ?? "") || /^window:/.test(line.entry?.id ?? "") && Windows.all.filter(w => Apps.of(w).emblem === line.entry.app.emblem).length === 1
                        readonly property string letter: alone ? root.letters[line.entry.app.emblem] ?? "" : ""
                        Cap { visible: !!caps.letter; text: "super " + caps.letter; on: line.on }
                        Push { visible: !!line.entry?.clip; t: root.t; c: root.c; size: 17; text: line.entry?.clip?.pinned ? "pinned" : "pin"; on: (line.entry?.clip?.pinned ?? false) && !line.on; onClicked: Clipboard.pin(line.entry.clip) }
                        Push { visible: !!line.entry?.clip; t: root.t; c: root.c; size: 17; sign: "x"; onClicked: Clipboard.remove(line.entry.clip) }
                        Word { t: root.t; visible: !!line.entry?.run; width: 50; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: line.on ? "enter" : "alt " + (line.index + 1); color: line.on ? root.c.onAcc : root.c.muted; font.pixelSize: 17 }
                    }
                }
            }

            // ---- the last line: what does not fit is a key or a turn of the wheel away, and what can be typed
            Word {
                id: more
                readonly property int below: Command.rows.length - root.first - root.shown
                // Of the windows the first page gets six from the service: the others have to be typed.
                readonly property int untold: Command.open && Command.home ? Command.windows().length - Command.rows.length : 0
                t: root.t; x: 34; y: 470
                text: Command.rows.length > root.shown ? below > 0 ? `${below + untold} more below` : untold ? `${untold} more: type a name` : `${root.first} more above` : untold > 0 ? `${untold} more: type a name` : ""
                color: root.c.accText; font.pixelSize: 17
                MouseArea { anchors { fill: parent; margins: -8 } onClicked: Command.sel = Command.tiles.length + (more.below > 0 ? Math.min(Command.rows.length - 1, root.first + 2 * root.shown - 1) : 0) }
            }
            Word {
                t: root.t; anchors { right: parent.right; rightMargin: 34 } y: 470
                width: Math.min(implicitWidth, 660)
                text: Command.tab === "clipboard" ? Clipboard.rule : ">  commands     =  a sum     tab  next     ctrl k  every key"
                color: root.c.muted; font.pixelSize: 17
            }
        }

        // ---- a card beside it with something to play
        Paper {
            id: play
            visible: Command.home && !root.over && Command.games.length > 0 && book.x > 400
            c: root.c; seed: 23
            width: 350; height: 76 + 62 * games.count
            x: book.x - width - 34; y: book.y + book.height - height
            rotation: -1.5
            stops: true
            Big { t: root.t; x: 24; y: 16; text: "something to play"; color: root.c.accText; font.pixelSize: 23 }
            Repeater {
                id: games
                model: Command.open && Command.home ? Command.games.slice(0, 4) : []
                MouseArea {
                    id: game
                    required property var modelData
                    required property int index
                    readonly property var facts: modelData.note.split(" · ")
                    x: 14; y: 58 + 62 * index; width: play.width - 28; height: 60
                    hoverEnabled: true
                    onClicked: Command.run(modelData)
                    Rectangle { visible: game.containsMouse; anchors.fill: parent; radius: 18; color: root.c.raised }
                    Emblem { x: 8; y: 8; width: 44; height: 44; t: root.t; app: game.modelData.app }
                    Word { t: root.t; x: 64; y: 7; width: parent.width - 74; text: game.modelData.name.toLowerCase(); color: root.c.fg; font.pixelSize: 20 }
                    Word { t: root.t; x: 64; y: 33; width: parent.width - 74; text: [game.facts[0], game.facts.find(fact => / h$/.test(fact)) ?? game.facts[1]].filter(fact => fact).join(" · "); color: root.c.muted; font.pixelSize: 16 }
                }
            }
        }
    }

    // A key of the keyboard.
    component Cap: Rectangle {
        property alias text: letter.text
        property bool on: false
        anchors.verticalCenter: parent?.verticalCenter
        width: letter.implicitWidth + 20; height: 30; radius: 11
        color: "transparent"
        border { width: 2.5; color: on ? root.c.onAcc : root.c.faint }
        Word { id: letter; t: root.t; anchors.centerIn: parent; color: parent.on ? root.c.onAcc : root.c.muted; font.pixelSize: 16 }
    }
}
