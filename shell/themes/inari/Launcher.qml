import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "cut.js" as Shapes

// Two strokes cut a slanted band out of the screen, and she runs through it. What is typed stands over a yellow cut, and what is found
// goes up from there: so the key up goes to the next one. services/Command.qml finds and does things, this draws them and reads the keyboard.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property var p: t.dark      // on the picture: it is as dark by day
    readonly property var none: ({ emblem: "", name: "" })
    readonly property var deep: Object.assign({}, p, { lit: p.onTab })      // a button on the red plate
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real high: (screen?.height ?? 1440) / unit
    readonly property real left: Math.max(0, (wide - 2560) / 2)      // of the page: 2560 by 1440, in the middle of a larger screen
    readonly property real upper: (high - 1440) / 2
    readonly property real slope: 144 / 2560                          // of the band
    readonly property int pitch: Command.home ? 92 : small ? 66 : keyed ? 66 : 100
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool heads: Command.tab === "keys" && !Command.text      // the shortcuts stand in their groups
    readonly property bool small: Command.emoji      // one line each, without a picture
    readonly property bool keyed: Command.tab === "keys" && !small      // what it does, and the keys under it
    readonly property int shown: Command.home ? 3 : small ? 9 : keyed ? 7 : 6
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    readonly property var names: ({ clipboard: "clips", projects: "repos" })
    readonly property var acts: ({ lock: "lock", light: "light", dark: "moon", "wi-fi": "net", bluetooth: "bt", "night light": "moon", "do not disturb": "bell", "stay awake": "cup", "volume mute": "mute", "brightness up": "light",
        "brightness down": "light", timer: "clock", screenshot: "cam", record: "rec", colour: "drop", emoji: "face", "copy text": "find", wallpaper: "pic", theme: "eye", settings: "gear", sleep: "moon", "log out": "out", restart: "again", "shut down": "off" })
    function kind(entry) { return entry?.id.split(":")[0] ?? "" }
    // The sign for what has no emblem of its own.
    function sign(entry) {
        const is = kind(entry), name = entry?.name.toLowerCase() ?? "";
        if (is === "file") return entry.app.emblem === "dolphin" ? "folder" : /\.(png|jpe?g|webp|gif|svg|avif)$/.test(name) ? "pic" : /\.(mp4|mkv|webm|mov|avi)$/.test(name) ? "film" : /\.(mp3|flac|ogg|wav)$/.test(name) ? "note" : "file";
        if (is === "do") return acts[entry.name] ?? "gear";
        return ({ project: "code", web: "globe", sum: "sum", timer: "clock", task: "plus", key: "key", clip: "clip" })[is] ?? "";
    }
    function word(entry) { return Command.tab !== "all" || Command.home ? "" : ({ app: "program", game: "game", file: entry?.app?.emblem === "dolphin" ? "folder" : "file", project: "repo", do: "action", key: "key", web: "web" })[kind(entry)] ?? "" }
    // The letters that were typed, in a name of somebody else: "" when there are none, or the name is written in a way that cannot be cut.
    function mark(name, ink) {
        const bare = Command.plain(name), words = Command.sum || Command.task ? [] : Command.plain(Command.order || Command.emoji ? Command.text.slice(1) : Command.text).split(/\s+/).filter(word => word);
        if (bare.length !== name.length) return "";
        const hit = [];
        for (const word of words) { const at = bare.indexOf(word); if (at >= 0) for (let i = 0; i < word.length; i++) hit[at + i] = true }
        if (!hit.length) return "";
        let out = "";
        for (let i = 0; i < name.length; i++) {
            if (hit[i] && !hit[i - 1]) out += `<font color="${ink}">`;
            out += ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" })[name[i]] ?? name[i];
            if (hit[i] && !hit[i + 1]) out += "</font>";
        }
        return out;
    }
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    // As large as the screen beside the bar: Hyprland may give the keys to a window under the pointer otherwise.
    anchors { left: true; right: true; top: true; bottom: true }
    margins.bottom: 42 * unit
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
        if (Look.motion === "full" && !Busy.on) stroke.restart();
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
    property real drawn: 1          // how far the two strokes are
    NumberAnimation { id: stroke; target: root; property: "drawn"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic }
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
        id: scene
        width: root.wide; height: root.high
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real turn: Math.atan(root.slope) * 180 / Math.PI
        // Where the upper and the lower edge of the band are.
        function edge(x) { return root.upper + 144 - root.slope * (x - root.left) }
        function low(x) { return edge(x) + 1181 }

        Rectangle { width: parent.width; height: parent.height; color: root.p.ground; opacity: 0.74 }
        // ---- the band: a box that is turned, and what is in it is turned back
        Item {
            x: -400; y: scene.edge(-400)
            width: (root.wide + 800) / Math.cos(scene.turn * Math.PI / 180); height: 1179
            rotation: -scene.turn
            transformOrigin: Item.TopLeft
            clip: true
            Item {
                rotation: scene.turn
                transformOrigin: Item.TopLeft
                Item {
                    x: 400; y: -scene.edge(-400)
                    width: root.wide; height: root.high
                    Rectangle { y: root.upper - 200; width: parent.width; height: 1700; gradient: Gradient { GradientStop { position: 0; color: "#7d1020" } GradientStop { position: 0.55; color: "#4a0a12" } GradientStop { position: 0.8; color: root.p.ground } } }
                    // She keeps her size: on a wider screen the light behind her goes on to the left.
                    Image { id: her; x: Math.max(0, root.wide - 2560); y: root.upper - 40; width: 2560; height: 1440; source: root.visible ? Themes.pictures + "inari/pieces/sprint.jpg" : ""; sourceSize.width: Math.round(2560 * root.unit); asynchronous: true }
                    Image { visible: her.x > 0; y: her.y; width: her.x + 1; height: 1440; source: visible ? her.source : ""; sourceClipRect: Qt.rect(0, 0, 4, 1440); asynchronous: true }
                    Rectangle { width: root.left + 1300; height: parent.height; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#8c0a0507" } GradientStop { position: 0.75; color: "#6a0a0507" } GradientStop { position: 1; color: "#000a0507" } } }
                    Text { x: root.left + 20; y: root.upper + 150; text: "稲荷"; color: root.p.acc; opacity: 0.14; lineHeightMode: Text.FixedHeight; lineHeight: 600; font { family: "Yuji Boku"; pixelSize: 600 } }
                }
            }
        }
        // The light of the strokes.
        component Shine: RectangularShadow { x: -300; width: (root.wide + 600) / Math.cos(scene.turn * Math.PI / 180); height: 24; transformOrigin: Item.TopLeft; rotation: -scene.turn; color: "#ff1a26"; blur: 64; spread: 4; opacity: 0.6 * root.drawn }
        Shine { y: scene.edge(x) - 12 }
        Shine { y: scene.low(x) - 12 }
        Slash { x1: -300; y1: scene.edge(x1); x2: x1 + (root.wide + 640) * root.drawn; y2: scene.edge(x2); thick: 17 }
        Slash { x1: root.wide + 340; y1: scene.low(x1); x2: x1 - (root.wide + 640) * root.drawn; y2: scene.low(x2); thick: 17 }
        Star { visible: root.drawn > 0.6; x: root.wide - 510; y: scene.low(x); r: 104 }
        Runner { visible: root.visible; foot: root.high - 42; by: 3; from: root.left + 120; to: root.left + 800; lively: Look.motion === "full" && !Busy.on }

        // The sign of an empty desktop reaches out of the bar: it stays as bright as the rest of it.
        Crest { visible: Windows.bare.includes(root.screen?.name ?? ""); x: (root.wide - width) / 2; y: root.high - 128; high: 116 }

        Item {
            id: page
            x: root.left; y: root.upper
            readonly property int words: 180      // where the words begin
            readonly property int till: 1060    // and end
            MouseArea { x: -root.left; y: 170; width: root.left + 1130; height: 980; onWheel: event => Command.move(event.angleDelta.y < 0 ? -1 : 1) }

            // ---- what is asked, over a yellow cut
            Sign { x: 82; y: 912; size: 58; name: "find"; ink: root.p.fg; hole: "#2a0a0c" }
            Slash { x1: -root.left; y1: 990; x2: 1240; y2: 990; thick: 6; ink: "#ffd75a" }
            TextInput {
                id: input
                x: page.words - 4; y: 862; width: page.till - x; height: 132
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.p.over
                selectionColor: root.p.lit
                selectedTextColor: root.p.litFg
                font { family: root.t.fonts.display; pixelSize: text.length > 25 ? 50 : text.length > 15 ? 74 : 124 }
                // Does not blink: an open menu that nobody uses draws nothing.
                cursorDelegate: Item { width: 14; Slab { x: 4; y: parent.height * 0.14; width: 14; height: parent.height * 0.72; lean: 7; fill: root.p.acc } }
                Keys.onPressed: event => {
                    if (Command.pick(event, root.first, root.shown)) return;
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    event.accepted = true;
                    switch (event.key) {
                    case Qt.Key_Escape: if (Command.armed) Command.armed = ""; else root.visible = false; break;
                    case Qt.Key_Return: case Qt.Key_Enter: if (!event.isAutoRepeat) Command.go(); break;
                    case Qt.Key_Up: Command.move(1); break;
                    case Qt.Key_Down: Command.move(-1); break;
                    case Qt.Key_PageUp: Command.move(root.shown); break;
                    case Qt.Key_PageDown: Command.move(-root.shown); break;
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
            Say { visible: !input.text; t: root.t; size: 38; x: page.words + 32; y: 862; height: 132; verticalAlignment: Text.AlignVCenter; text: "a name, = 2+2 or > lock"; color: root.p.muted }

            // ---- the start: what is opened most
            Repeater {
                model: Command.home ? 8 : 0
                Item {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    visible: !!entry
                    x: 62 + 250 * (index % 4) + (index > 3 ? 17 : 0); y: 710 - 146 * Math.floor(index / 4)
                    width: 240; height: 140
                    Slab { visible: tile.on; anchors { fill: parent; margins: -5 } lean: 27; lit: true; fill: root.p.litFg }
                    Slab { visible: tile.on || at.containsMouse; anchors.fill: parent; lean: 25; fill: tile.on ? root.p.lit : root.p.ghost }
                    AppSign { t: root.t; ink: tile.on ? root.p.litFg : root.p.fg; anchors.horizontalCenter: parent.horizontalCenter; y: 16; size: 66; app: tile.entry?.app ?? root.none }
                    Say { t: root.t; size: 26; x: 14; y: 95; width: parent.width - 28; horizontalAlignment: Text.AlignHCenter; text: tile.entry?.app.name.toLowerCase() ?? ""; color: root.p.litFg }
                    MouseArea {
                        id: at
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                        onClicked: if (tile.entry) Command.run(tile.entry)
                    }
                }
            }
            Head { visible: Command.home; t: root.t; c: root.p; x: page.words + 32; y: (Command.rows.length ? 548 - root.pitch * Math.min(root.shown, Command.rows.length) : 480) - 60; width: page.till - x; text: Command.about === "play" ? "games" : "open windows" }
            Say { t: root.t; visible: !Command.rows.length; size: 34; x: page.words + 32 * Command.home; y: Command.home ? 486 : 788; width: page.till - x; text: Command.home ? "no window is open" : Command.empty; color: root.p.muted }

            // ---- the rows, from the word up
            Column {
                y: (Command.home ? 548 : 858) - height
                Repeater {
                    model: 9
                    Item {
                        id: line
                        required property int index
                        readonly property int slot: 8 - index
                        readonly property int place: slot + root.first
                        readonly property var entry: slot < root.shown ? Command.rows[place] ?? null : null
                        readonly property var copied: entry?.clip ?? null
                        readonly property bool on: place === root.row
                        readonly property bool asks: !!entry && Command.armed === entry.id
                        readonly property string group: root.heads && entry && (slot === root.shown - 1 || Command.rows[place + 1]?.group !== entry.group) ? entry.group ?? "" : ""
                        readonly property int above: group ? 40 : 0
                        readonly property int high: root.pitch
                        readonly property bool plain: root.small || root.keyed      // one low line
                        readonly property color ink: on ? root.p.litFg : root.p.fg
                        readonly property color soft: on ? "#ffe3dc" : root.p.muted
                        readonly property string name: !entry ? "" : /^(app|do)/.test(entry.id) ? entry.name.toLowerCase() : entry.name
                        readonly property string note: entry?.note ?? ""
                        readonly property string word: root.word(entry)      // what it is; the note is under the name then, in the chosen row
                        readonly property string cut: entry && !copied ? root.mark(name, on ? root.p.over : root.p.acc) : ""
                        readonly property int lean: Math.round(slot * high * 0.11) + (Command.home ? 32 : 0)
                        visible: !!entry
                        width: 1330; height: high + above
                        Big { t: root.t; visible: line.group; size: 28; x: page.words + line.lean; y: 4; text: line.group; color: root.p.over }
                        // The chosen one: a red plate with a white edge that comes from the left edge of the screen.
                        Item {
                            visible: line.on
                            x: -root.left; y: line.above + line.high / 2
                            readonly property real h: line.plain ? 30 : Command.home ? 50 : 58
                            readonly property real far: root.left + 1010
                            readonly property real tip: far + h * 5.5
                            Glow { x: 0; y: -parent.h; width: parent.far + 60; height: 2 * parent.h; opacity: 0.8 }
                            Cut { path: line.on ? `M-10 ${4 - parent.h}L${parent.far} ${-parent.h - 6}L${parent.tip} -2L${parent.far + parent.h * 1.4} ${parent.h - 2}L-10 ${parent.h + 4}Z` : ""; fill: "#ffffff" }
                            Cut { path: line.on ? `M-10 ${10 - parent.h}L${parent.far - 10} ${-parent.h}L${parent.tip - 40} -2L${parent.far + parent.h * 1.4 - 10} ${parent.h - 9}L-10 ${parent.h - 4}Z` : ""; fill: root.p.lit }
                        }
                        Slab { visible: !line.on && over.containsMouse; x: 60 + line.lean; y: line.above + 4; width: page.till - 30; height: line.high - 8; lean: 14; fill: root.p.ghost; opacity: 0.7 }
                        MouseArea {
                            id: over
                            width: page.till + 80; height: parent.height
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                            onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                            onWheel: event => Command.move(event.angleDelta.y < 0 ? -1 : 1)
                        }
                        Say { t: root.t; visible: !line.plain; size: 20; x: 40 + line.lean; y: line.above + (line.high - height) / 2; text: line.slot + 1; color: line.soft }
                        Item {
                            visible: !line.plain
                            readonly property int size: line.on ? 62 : 48
                            x: 106 + line.lean - size / 2; y: line.above + (line.high - size) / 2
                            width: size; height: size
                            Sign { id: own; visible: name && !shot.visible; name: root.sign(line.entry); size: parent.size; ink: line.ink; hole: line.on ? root.p.lit : "#4a0a10"; spot: line.on ? root.p.onLit : root.p.acc }
                            AppSign { visible: !own.name; t: root.t; size: parent.size; ink: line.ink; app: line.entry?.app ?? root.none }
                            Image { id: shot; visible: status === Image.Ready; anchors { centerIn: parent } width: 84; height: 76; source: line.copied?.picture ?? ""; sourceSize.height: 152; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        }
                        Item {
                            id: what
                            x: page.words + line.lean - (line.plain ? 40 : 0); y: line.above
                            width: end.x - x - 24; height: line.high
                            readonly property bool two: line.on && (line.asks || line.word && line.note) && !line.plain
                            readonly property int loudest: two ? 52 : Command.home ? 62 : 74
                            Big { id: loud; t: root.t; visible: line.on && !line.plain && !line.copied && implicitWidth <= parent.width; size: parent.loudest; y: parent.two ? line.high / 2 - 51 : Math.round((parent.height - height) / 2); width: parent.width; textFormat: line.cut ? Text.StyledText : Text.PlainText; text: line.cut || line.name; color: line.ink }
                            Say { t: root.t; visible: !loud.visible; size: line.plain ? 32 : line.copied ? 28 : 38; lineHeightMode: line.copied ? Text.FixedHeight : Text.ProportionalHeight; lineHeight: line.copied ? 34 : 1; y: parent.two ? line.high / 2 - 46 : Math.round((parent.height - height) / 2); width: parent.width; wrapMode: line.copied ? Text.Wrap : Text.NoWrap; maximumLineCount: 2; textFormat: line.cut ? Text.StyledText : Text.PlainText; text: line.cut || line.name; color: line.ink }
                            Say { t: root.t; visible: parent.two; size: 25; y: line.high / 2 + 10; width: parent.width; elide: /^(file|project)$/.test(root.kind(line.entry)) ? Text.ElideMiddle : Text.ElideRight; text: line.asks ? "enter again: yes, esc: no" : line.note; color: line.soft }
                        }
                        Item {
                            id: end
                            x: page.till + line.lean - width; y: line.above
                            width: keys.visible ? 136 : pin.visible ? 32 : says.text ? says.width : 0; height: line.high
                            Say { id: says; t: root.t; size: 27; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: line.copied ? "" : line.word || line.note; elide: /^(file|project)$/.test(root.kind(line.entry)) ? Text.ElideMiddle : Text.ElideRight; color: line.soft; width: Math.min(implicitWidth, line.plain ? 460 : 390) }
                            Sign { id: pin; visible: !!line.copied?.pinned && !line.on; name: "pin"; ink: root.p.fg; size: 32; anchors.verticalCenter: parent.verticalCenter }
                            Row {
                                id: keys
                                visible: !!line.copied && line.on
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Press { t: root.t; c: root.deep; width: 66; sign: "pin"; on: line.copied?.pinned ?? false; onClicked: Clipboard.pin(line.copied) }
                                Press { t: root.t; c: root.deep; width: 66; sign: "x"; onClicked: Clipboard.remove(line.copied) }
                            }
                        }
                    }
                }
            }

            // ---- the lists
            Row {
                x: page.words - 10; y: 1026
                spacing: 2
                Repeater {
                    model: Command.tabs
                    Slab {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: Math.ceil(called.implicitWidth) + 46; height: 44
                        lean: 13; lit: on
                        fill: on ? root.p.lit : near.containsMouse ? root.p.ghost : "#990a0507"
                        ink: on ? root.p.lit : near.containsMouse ? root.p.acc : root.p.line; thick: 2
                        Say { id: called; t: root.t; size: 24; anchors.centerIn: parent; text: root.names[tab.modelData] ?? tab.modelData; color: tab.on ? root.p.litFg : root.p.fg }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                    }
                }
            }
            Say { id: which; t: root.t; size: 25; x: page.words; y: 1090; text: Command.sum || Command.order || Command.emoji || Command.task ? Command.about + ": " : ""; color: root.p.fg }
            Say { t: root.t; size: 25; x: page.words + which.width; y: 1090; width: page.till - x - (clear.visible ? clear.width + 16 : 0); text: Command.tab === "clipboard" ? Clipboard.rule : Command.text ? `${Command.rows.length || "none"} found    enter opens it    esc goes back` : "enter opens it    tab for more    ctrl k: keys    esc goes back"; color: root.p.muted }
            Press { id: clear; visible: Command.tab === "clipboard" && Clipboard.items.length > 0; t: root.t; c: root.p; size: 24; x: page.till - width; y: 1084; height: 44; text: "clear"; onClicked: Clipboard.forget() }
        }
    }
}
