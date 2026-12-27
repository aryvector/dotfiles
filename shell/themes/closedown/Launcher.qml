import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/share.js" as Share
import "layout.js" as Layout
import "../../services/calc.js" as Calc

// The launcher. What is typed stands in the lamp in the letters of the card, and what it finds under it. On the left the
// apps that have a letter and the games, on the right what can be switched. services/Command.qml finds and does things,
// this draws them and reads the keys. The lamp is lit in both looks, the rest follows them. The hours of the day take the place of the bar.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    // On an upright screen the lamp stands between the blocks and not beside them.
    readonly property bool upright: !!screen && screen.width < 1.2 * screen.height
    readonly property real unit: upright ? screen.width / 1500 : (screen?.height ?? 1440) / 1440
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit
    readonly property var at: upright ? { left: wide / 2 - 576, right: wide / 2 + 24, lamp: 1582, games: 2196, walls: 588, song: 2196 }
        : { left: 56, right: wide - 608, lamp: 720, games: 984, walls: 1016, song: 1156 }
    readonly property color ink: "#0a0a08"
    property bool over: false       // opened on purpose over a fullscreen window, where there is no bar
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: 6
    readonly property int tall: Command.home ? 76 : 96
    readonly property int list: Command.home ? 576 : 470                   // where the rows begin
    readonly property int below: list + tall * Math.min(shown, Command.rows.length || 1) + 14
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

    component Ink: Mono { t: root.t; color: root.ink; height: 38; font { pixelSize: 20; bold: true } }
    component Cap: Key { t: root.t; ink: root.ink; size: 18; anchors.verticalCenter: parent.verticalCenter }
    component Block: Box { t: root.t; c: root.c; MouseArea { anchors.fill: parent; z: -1 } }
    component Said: Mono { t: root.t; color: root.c.fg; font { pixelSize: 20; bold: true } height: 38 }
    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 16; height: 22 }
    // One of a few, side by side: [[word, on, what to do], …]
    component Either: Row {
        id: choice
        property var from: []
        spacing: -2
        Repeater { model: choice.from; Key { required property var modelData; t: root.t; ink: root.c.fg; size: 20; button: true; text: modelData[0]; on: modelData[1]; onClicked: modelData[2]() } }
    }

    Item {
        width: root.wide
        height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft

        Card { id: card; t: root.t; c: root.c; light: Look.light; width: parent.width; height: parent.height; centre: root.at.lamp; radius: root.upright ? 590 : Math.min(660, middle - 620); picture: root.t.dir + "art/lamp.jpg" }
        Month { t: root.t; c: root.c; width: parent.width }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        // ---- the lamp
        Item {
            x: card.middle - 510; y: card.centre - 720
            width: 1020; height: 1440
            scale: card.radius / 660
            MouseArea { y: 130; width: parent.width; height: 960 }      // between the rows is not beside the list

            Ink { visible: !!input.text; anchors.horizontalCenter: parent.horizontalCenter; y: 144; color: "#474d43"; font.pixelSize: 24; text: Command.tab === "all" ? "type · the list narrows" : Command.about }
            Ink { visible: !input.text; anchors.horizontalCenter: parent.horizontalCenter; y: 144; color: "#474d43"; font.pixelSize: 24; text: "type · the list narrows" }
            TextMetrics { id: natural; text: input.text; font { family: root.t.fonts.display; pixelSize: 236 } }
            TextInput {
                id: input
                readonly property real size: Math.max(40, Math.min(236, Math.floor(236 * 760 / Math.max(1, natural.advanceWidth))))
                x: 60 - 0.245 * size; width: 900      // the text and its cursor together are in the middle
                // The line of this font is 1.5 em high; its letters stand 1.18 em under the top of it.
                y: 398 - 1.18 * size
                horizontalAlignment: TextInput.AlignHCenter
                clip: natural.advanceWidth * 40 / 236 > 760
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.ink
                selectionColor: root.t.dark.lifted
                selectedTextColor: root.ink
                font { family: root.t.fonts.display; pixelSize: size }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item {
                    readonly property bool end: input.cursorPosition === input.length
                    readonly property real tall: Math.max(14, 0.15 * input.size)
                    Rectangle {
                        x: parent.end ? 0.06 * input.size : 0
                        y: parent.end ? 1.18 * input.size - height : 0.26 * input.size
                        width: parent.end ? Math.max(26, 0.43 * input.size) : 7
                        height: parent.end ? parent.tall : 0.92 * input.size
                        color: root.ink
                        Rectangle { anchors { fill: parent; margins: parent.parent.end ? 4 : 2 } color: root.t.dark.acc }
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
                    default: event.accepted = false;
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 1184
                spacing: 6
                Repeater {
                    model: Command.tabs
                    Key {
                        required property string modelData
                        t: root.t; ink: root.ink; size: 18; button: true
                        text: modelData; on: modelData === Command.tab
                        onClicked: Command.tab = modelData
                    }
                }
            }

            // the apps used most, only while nothing is typed
            Repeater {
                model: 8
                Item {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    visible: !!entry
                    x: 1020 / 8 * index; y: 448
                    width: 1020 / 8; height: 116
                    Rectangle { visible: tile.on; anchors { fill: parent; leftMargin: 4; rightMargin: 4 } color: root.ink }
                    Emblem { x: (parent.width - 68) / 2; y: 8; width: 68; height: 68; t: root.t; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                    Mono { t: root.t; x: 8; y: 82; width: parent.width - 16; height: 26; horizontalAlignment: Text.AlignHCenter; text: tile.entry?.app.name.toLowerCase() ?? ""; color: tile.on ? root.t.dark.fg : root.ink; font { pixelSize: 17; bold: true } }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                        onClicked: Command.run(tile.entry)
                    }
                }
            }

            // ---- the rows
            Ink { visible: !Command.rows.length; anchors.horizontalCenter: parent.horizontalCenter; y: Command.home ? 620 : 520; font.pixelSize: 26; text: Command.empty }
            Repeater {
                model: root.shown
                Item {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: Command.rows[place] ?? null
                    readonly property bool on: !!entry && place === root.row
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property real tall: root.tall
                    readonly property color text: on ? root.t.dark.fg : root.ink
                    readonly property color faint: on ? "#aab3a0" : "#3a4037"
                    readonly property var clip: entry?.clip ?? null
                    readonly property string group: Command.tab === "keys" && !Command.text && (!index || entry?.group !== Command.rows[place - 1]?.group) ? entry?.group ?? "" : ""
                    // In a list of everything each says what it is.
                    readonly property string kind: Command.home || Command.tab !== "all" ? "" : ({ do: "action · ", game: "game · ", file: "file · ", project: "project · ", key: "keys · " })[entry?.id.split(":")[0]] ?? ""
                    readonly property string key: entry?.id.startsWith("app:") ? Layout.LETTER[entry.app?.emblem] ?? "" : ""
                    // Of an app: where it is open.
                    readonly property string where: {
                        if (!entry?.id.startsWith("app:")) return "";
                        const on = Windows.teams.filter(team => team.windows.some(w => { const app = Apps.of(w); return app.emblem ? app.emblem === entry.app.emblem : app.name === entry.app.name })).map(team => Windows.called(team));
                        return "program · " + (on.length ? "open on " + [on.slice(0, -1).join(", "), on[on.length - 1]].filter(part => part).join(" and ") : "not running");
                    }
                    visible: !!entry
                    y: root.list + index * tall
                    width: 1020; height: tall
                    Rectangle { visible: line.on; anchors.fill: parent; color: root.ink }
                    Rectangle { visible: !line.on; y: parent.height - 2; width: parent.width; height: 2; color: root.ink }
                    Row {
                        id: wedge
                        visible: line.on
                        anchors { right: parent.right; rightMargin: 108 }
                        height: parent.height
                        Repeater { model: 4; Rectangle { required property int index; width: 92; height: wedge.height; color: root.t.wedge.dark[7 - index] } }
                    }
                    // Alt and this number takes it.
                    Mono { visible: line.index < 9; t: root.t; x: 9; height: parent.height; text: line.index + 1; color: line.faint; font.pixelSize: 15 }
                    Mono { visible: line.group; z: 1; t: root.t; x: 32; y: 8; height: 22; text: "// " + line.group; color: line.faint; font.pixelSize: 15 }
                    Image { id: small; visible: !!line.clip?.picture; x: 32; y: 6; width: 150; height: parent.height - 14; fillMode: Image.PreserveAspectCrop; source: line.clip?.picture ?? ""; sourceSize.height: 180; asynchronous: true; cache: false }
                    Emblem { id: sign; visible: !!line.entry?.app; x: 32; anchors.verticalCenter: parent.verticalCenter; width: line.tall * 0.6; height: width; t: root.t; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                    // The words push the wedge back.
                    Rectangle { visible: line.on; x: words.x; width: words.width + 16; height: parent.height; color: root.ink }
                    Row {
                        id: words
                        x: line.entry?.app ? sign.width + 50 : small.visible ? 200 : 32
                        y: line.group ? 12 : 0
                        height: parent.height
                        spacing: 22
                        readonly property real room: 1020 - x - end.width - 40
                        Anton {
                            id: name
                            visible: !line.entry?.plain
                            t: root.t
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, words.room - Math.min(note.implicitWidth + 22, 300))
                            text: line.entry && !line.entry.plain ? line.entry.name + (line.asks ? "?" : "") : ""
                            color: line.text
                            font { pixelSize: Math.round(line.tall * 0.62); capitalization: Font.AllUppercase; letterSpacing: 1.5 }
                        }
                        Mono {
                            visible: !!line.entry?.plain
                            t: root.t
                            height: parent.height
                            width: Math.min(implicitWidth, words.room - Math.min(note.implicitWidth + 22, 340))
                            text: line.entry?.plain ? line.entry.name : ""
                            color: line.text
                            font { pixelSize: 24; bold: true }
                        }
                        Mono {
                            id: note
                            t: root.t
                            height: parent.height
                            width: Math.min(implicitWidth, words.room - 22 - (line.entry?.plain ? words.children[1].width : name.width))
                            elide: Text.ElideMiddle
                            text: line.asks ? "enter again: yes · esc: no" : line.where || line.kind + (line.entry?.note ?? "")
                            color: line.asks ? root.t.dark.acc : line.faint
                            font { pixelSize: 20; bold: true }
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
                            Key { t: root.t; size: 18; button: true; ink: root.t.dark.acc; ground: root.ink; text: line.clip?.pinned ? "unpin" : "pin"; onClicked: Clipboard.pin(line.clip) }
                            Key { t: root.t; size: 18; button: true; ink: root.t.dark.acc; ground: root.ink; text: "×"; onClicked: Clipboard.remove(line.clip) }
                        }
                        Key {
                            id: cap
                            visible: !tools.visible && (line.on || line.key)
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            t: root.t; size: 18
                            ink: line.on ? root.t.dark.acc : root.ink
                            text: line.on ? "enter" : "super+" + line.key.toLowerCase()
                        }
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
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.below
                spacing: 8
                Ink { visible: Command.rows.length > 0; text: `${Math.max(1, root.row + 1)} of ${Command.rows.length}  ` }
                Cap { text: "tab" } Ink { text: "next  " }
                Cap { text: "enter" } Ink { text: Command.sum || Command.tab === "clipboard" ? "copy  " : "go  " }
                Row {
                    visible: Command.tab !== "clipboard"
                    spacing: 8
                    Cap { text: "alt 1–6" } Ink { text: "that row  " }
                    Cap { text: "=" } Ink { text: "sum  " }
                    Cap { text: ">" } Ink { text: "command  " }
                    Cap { text: "ctrl k" } Ink { text: "keys" }
                }
                Row {
                    visible: Command.tab === "clipboard"
                    spacing: 8
                    Cap { text: "ctrl p" } Ink { text: "pin  " }
                    Cap { text: "delete" } Ink { text: "out  " }
                    Cap { button: true; text: "clear all"; onClicked: Clipboard.forget() }
                }
            }
            Ink { visible: Command.tab === "clipboard"; anchors.horizontalCenter: parent.horizontalCenter; y: root.below + 40; color: "#3a4037"; font { pixelSize: 18; bold: false } text: Clipboard.rule }
            Row {
                readonly property var list: {
                    const seen = [];
                    if (root.visible) for (const w of [].concat(...Windows.teams.map(team => team.windows)).sort((a, b) => Windows.age(a) - Windows.age(b))) {
                        const app = Apps.of(w);
                        if (!seen.some(one => one.app.name === app.name)) seen.push({ app, address: w.address });
                    }
                    return seen.slice(0, 5);
                }
                id: lately
                readonly property real most: Share.most(lately, 1000)       // as wide as the circle is here
                visible: list.length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(984, root.below + (Command.tab === "clipboard" ? 84 : 62))
                spacing: 30
                Mono { t: root.t; height: 44; verticalAlignment: Text.AlignVCenter; text: "last used"; color: "#2f332c"; font.pixelSize: 19 }
                Repeater {
                    model: parent.list
                    Row {
                        id: used
                        readonly property real wish: 54 + called.implicitWidth
                        required property var modelData
                        spacing: 10
                        Emblem { width: 44; height: 44; t: root.t; app: used.modelData.app }
                        Mono { id: called; t: root.t; width: Math.min(implicitWidth, lately.most - 54); height: 44; verticalAlignment: Text.AlignVCenter; text: used.modelData.app.name.toLowerCase(); color: root.ink; font { pixelSize: 19; bold: true; underline: go.hovered } }
                        HoverHandler { id: go }
                        TapHandler { onTapped: { root.visible = false; Windows.go(used.modelData) } }
                    }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 1226
                readonly property int all: Windows.teams.reduce((n, s) => n + s.windows.length, 0)
                readonly property int many: Windows.teams.filter(s => s.windows.length).length
                Ink { height: 40; text: Quickshell.env("USER") + "/index"; font.pixelSize: 22 }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 19; height: 30; color: root.ink; Rectangle { x: 3; y: 23; width: 13; height: 3; color: root.t.dark.acc } }
                Ink { height: 40; font.pixelSize: 22; text: parent.all ? ` · ${parent.all} window${parent.all === 1 ? "" : "s"} on ${parent.many} workspace${parent.many === 1 ? "" : "s"}` : " · nothing open" }
            }
        }

        // ---- the apps that have a letter
        Block {
            x: root.at.left; y: 52
            height: 916
            head: "super + letter"
            note: "go there · start it if closed"
            Grid {
                y: 40
                columns: 3
                Repeater {
                    model: ["brave", "kitty", "dolphin", "code", "editor", "steam", "heroic", "blender", "obs", "mpv", "bitwarden", "claude"]
                    Item {
                        id: app
                        required property string modelData
                        readonly property var windows: root.visible ? [].concat(...Windows.teams.map(s => s.windows)).filter(w => Apps.of(w).emblem === modelData).sort((a, b) => Windows.age(a) - Windows.age(b)) : []
                        readonly property var entry: Command.apps.find(e => e.app.emblem === modelData) ?? null
                        readonly property bool on: windows.length > 0
                        readonly property bool there: on || !!entry
                        width: 520 / 3; height: 212
                        opacity: press.containsMouse && there ? 0.8 : 1
                        Emblem { width: 112; height: 112; t: root.t; bare: false; dim: !app.on; app: ({ emblem: app.modelData, name: app.modelData }) }
                        Anton { t: root.t; x: 124; y: -2; text: Layout.LETTER[app.modelData]; color: app.on ? root.c.fg : root.c.muted; font.pixelSize: 62 }
                        Mono { t: root.t; y: 118; width: 160; height: 28; text: Apps.known.find(k => k[1] === app.modelData)?.[2] ?? app.modelData; color: app.on ? root.c.fg : root.c.muted; font { pixelSize: 20; bold: true } }
                        Row {
                            y: 146
                            spacing: 4
                            Repeater { model: Math.min(6, app.windows.length); Rectangle { y: 5; width: 8; height: 13; color: root.c.fg } }
                            Small { text: (app.on ? " " : "") + (app.on ? "open" : app.there ? "closed" : "not installed") }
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
        // ---- the games
        Block {
            x: root.at.left; y: root.at.games
            height: Games.all ? 404 : 132
            head: "games"
            note: Games.all ? [Games.all, ...Object.entries(Games.counts).filter(l => l[1]).map(l => l.join(" "))].join(" · ") : ""
            Said { visible: !Games.all; y: 40; text: "none installed yet" }
            Small { visible: !Games.all; y: 78; text: "games from steam, heroic, lutris and faugus show here" }
            Repeater {
                model: Command.games.slice(0, 5)
                Item {
                    id: game
                    required property var modelData
                    required property int index
                    readonly property var parts: modelData.note.split(" · ").slice(1)
                    y: 34 + 68 * index
                    width: 520; height: 68
                    Rectangle { width: parent.width; height: 1; color: root.c.line }
                    Rectangle { visible: chosen.containsMouse; anchors.fill: parent; color: root.c.ghost }
                    Anton { t: root.t; x: 8; anchors.verticalCenter: parent.verticalCenter; text: game.index + 1; color: root.c.fg; font.pixelSize: 40 }
                    Emblem { x: 54; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; t: root.t; app: game.modelData.app }
                    Said { x: 102; height: 68; width: 408 - since.width; text: game.modelData.name; font.pixelSize: 22 }
                    Mono { id: since; t: root.t; anchors.right: parent.right; height: 68; width: Math.min(implicitWidth, 200); horizontalAlignment: Text.AlignRight; maximumLineCount: 2; lineHeight: 21; lineHeightMode: Text.FixedHeight; color: root.c.muted; font.pixelSize: 16; text: game.parts.slice(-2).join("\n") }
                    MouseArea { id: chosen; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(game.modelData) }
                }
            }
        }

        // ---- what can be switched
        Block {
            id: control
            readonly property var now: Weather.now
            function order(name) { return Command.commands.find(entry => entry.name === name) }
            x: root.at.right; y: 52
            height: 34 + 58 * lines.count + 24
            head: "control"
            note: [up.words, Updates.list.length ? Updates.list.length + " updates" : ""].filter(part => part).join(" · ")
            FileView {
                id: up
                readonly property real since: Date.now() - 1000 * parseFloat(text())
                readonly property string words: { const h = Math.floor((clock.date - since) / 3600000); return "up " + (h > 23 ? `${Math.floor(h / 24)} d ${h % 24} h` : h > 0 ? h + " h" : "less than 1 h") }
                path: "/proc/uptime"; blockLoading: true; printErrors: false
            }
            component Line: Item {
                property string label
                width: 520; height: 58
                Mono { t: root.t; height: 58; text: parent.label; color: root.c.muted; font.pixelSize: 20 }
            }
            component Slider: Item {
                id: slider
                property var node
                property bool off
                readonly property real value: node?.audio?.volume ?? 0
                x: 86; width: 270; height: 58
                visible: !!node
                Steps { y: 11; width: 270; t: root.t; light: Look.light; value: Math.min(1, slider.value); off: slider.off }
                MouseArea {
                    anchors.fill: parent
                    function set(x) { if (slider.node?.audio) slider.node.audio.volume = Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100 }
                    onPressed: event => set(event.x)
                    onPositionChanged: event => set(event.x)
                    onWheel: event => { if (slider.value <= 1 || event.angleDelta.y < 0) set(width * (slider.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))) }
                }
            }
            Column {
                id: lines
                readonly property int count: visibleChildren.length
                y: 34
                Line {
                    label: "today"
                    Said { x: 86; height: 58; width: 434; text: [control.now ? Weather.name(control.now.current.weather_code) + " " + Math.round(control.now.current.temperature_2m) + "°" : "no weather", Todo.next ? (Todo.next.time ? Settings.time(Todo.next.when) + " " : "") + Todo.next.what : Todo.tasks.length ? Todo.tasks.length + " to do" : "nothing to do"].join(" · ") }
                }
                // A click on the number mutes.
                Line {
                    label: "vol"
                    Slider { node: Audio.speaker; off: Audio.muted }
                    Said { anchors.right: parent.right; height: 58; width: Math.min(implicitWidth, 152); text: !Audio.speaker ? "no speaker" : (Audio.muted ? "muted" : Audio.volume) + " · " + (Audio.name(Audio.speaker) || "speakers"); MouseArea { anchors.fill: parent; onClicked: if (Audio.speaker) Audio.mute() } }
                }
                Line {
                    label: "mic"
                    Slider { node: Audio.microphone; off: Audio.deaf }
                    Said { anchors.right: parent.right; height: 58; text: !Audio.microphone?.audio ? "no microphone" : Audio.deaf ? "off" : Math.round(100 * Audio.microphone.audio.volume); MouseArea { anchors.fill: parent; onClicked: if (Audio.microphone?.audio) Audio.microphone.audio.muted = !Audio.deaf } }
                }
                Line {
                    readonly property bool on: Vpn.state === "connected"
                    label: "vpn"
                    Either { visible: Vpn.state !== ""; x: 86; anchors.verticalCenter: parent.verticalCenter; from: [["on", parent.on, () => { if (Vpn.state === "disconnected") Vpn.connect() }], ["off", Vpn.state === "disconnected" || Command.armed === "do:vpn off", () => { if (Vpn.state !== "disconnected") Command.run({ id: "do:vpn off", ask: true, run: () => Vpn.disconnect() }) }]] }
                    Said { x: Vpn.state === "" ? 86 : 210; height: 58; font.bold: false; color: Command.armed === "do:vpn off" ? root.c.warn : root.c.fg; text: Command.armed === "do:vpn off" ? "again: your address shows" : Vpn.state === "" ? "not installed" : parent.on ? Vpn.place : Vpn.state === "disconnected" ? "" : Vpn.state === "error" ? "blocked" : Vpn.state }
                }
                Line {
                    readonly property var tooth: Switches.here.find(one => one.name === "bluetooth") ?? null
                    label: tooth ? "bluetooth" : "quiet"
                    Either { visible: !!parent.tooth; x: 122; anchors.verticalCenter: parent.verticalCenter; from: [["on", parent.tooth?.on ?? false, () => { if (!parent.tooth.on) parent.tooth.press() }], ["off", !(parent.tooth?.on ?? false), () => { if (parent.tooth.on) parent.tooth.press() }]] }
                    Mono { visible: !!parent.tooth; t: root.t; x: 260; height: 58; text: "quiet"; color: root.c.muted; font.pixelSize: 20 }
                    Either { x: parent.tooth ? 334 : 86; anchors.verticalCenter: parent.verticalCenter; from: [["on", Notifs.quiet, () => { if (!Notifs.quiet) Notifs.toggleQuiet() }], ["off", !Notifs.quiet, () => { if (Notifs.quiet) Notifs.toggleQuiet() }]] }
                }
                Line {
                    label: "look"
                    Either { x: 86; anchors.verticalCenter: parent.verticalCenter; from: [["dark", !Look.light && !Choice.data.sun, () => Choice.set({ look: "dark", sun: false })], ["light", Look.light && !Choice.data.sun, () => Choice.set({ look: "light", sun: false })], ["by the sun", Choice.data.sun, () => Choice.set({ sun: true })]] }
                }
                Line {
                    label: "motion"
                    Either { x: 86; anchors.verticalCenter: parent.verticalCenter; from: [["off", "none"], ["less", "less"], ["full", "full"]].map(m => [m[0], Look.motion === m[1], () => Choice.set({ motion: m[1] })]) }
                }
                Power { visible: !walls.visible }
            }
        }
        component Power: Line {
            label: "power"
            Either { x: 86; anchors.verticalCenter: parent.verticalCenter; from: [["lock", "lock"], ["sleep", "sleep"], ["restart", "restart"], ["shut down", "shut down"]].map(p => [p[0], Command.armed === "do:" + p[1], () => Command.run(control.order(p[1]))]) }
            Said { visible: /^do:(sleep|restart|shut down)$/.test(Command.armed); anchors.right: parent.right; height: 58; text: "again"; color: root.c.warn }
        }

        // ---- the pictures for the circle, when there is a choice
        FolderListModel { id: folder; folder: Themes.pictures + "closedown"; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"] }
        Block {
            id: walls
            readonly property string hung: Choice.data.wallpaper.closedown ?? root.t.picture
            readonly property var files: folder.status !== FolderListModel.Ready ? [] : Look.walls(Array.from({ length: folder.count }, (_, i) => folder.get(i, "fileName")))
            visible: files.length > 1
            x: root.at.right; y: root.at.walls
            height: 380
            head: "wallpaper"
            note: files.includes(hung) ? `${files.indexOf(hung) + 1} of ${files.length} · ${hung.replace(/^\d+-/, "").replace(/\.\w+$/, "")}` : files.length + " pictures"
            Grid {
                y: 34
                columns: 3
                spacing: 14
                Repeater {
                    model: Look.six(walls.files, walls.hung)
                    Image {
                        id: thumb
                        required property string modelData
                        readonly property bool on: modelData === walls.hung
                        width: 164; height: 92
                        source: Themes.pictures + "closedown/" + encodeURIComponent(modelData)
                        sourceSize: Qt.size(328, 184)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        Rectangle { anchors { fill: parent; margins: thumb.on ? -4 : -1 } color: "transparent"; border { width: thumb.on ? 4 : 1; color: thumb.on || see.containsMouse ? root.c.fg : root.c.dim } }
                        MouseArea { id: see; anchors.fill: parent; hoverEnabled: true; onClicked: Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { closedown: thumb.modelData }) }) }
                    }
                }
            }
            Power { y: 248 }
            Small { y: 314; text: "super + space opens this · super + x the panel" }
        }

        // ---- what plays
        Block {
            visible: !walls.visible
            x: root.at.right; y: root.at.song
            height: 232
            head: Media.player ? Media.playing ? "playing" : "paused" : "sound"
            note: Media.player ? Media.time.replace(/\b0(\d:)/g, "$1") : ""
            Anton { t: root.t; y: 34; width: 520; height: 76; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 34; text: Media.player ? Media.title : "silence"; color: root.c.fg; font { pixelSize: 68; letterSpacing: 1 } }
            Said { y: 112; width: 520; text: Media.player ? Media.artist || "unknown artist" : "nothing is playing"; font.bold: false }
            Either {
                visible: !!Media.player
                y: 158
                from: [["back", false, () => Media.previous()], [Media.playing ? "pause" : "play", false, () => Media.toggle()], ["next", false, () => Media.next()]]
            }
        }
        Hours { y: parent.height - 44; t: root.t; c: root.c; width: parent.width }
    }
}
