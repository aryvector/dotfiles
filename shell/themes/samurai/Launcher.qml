import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "kit.js" as Kit
import "skin.js" as Skin
import "sword.js" as Sword

// The launcher: what is typed stands on a drawn sword. services/Command.qml finds and does things, this draws them and reads the keys.
// 1440 units are the screen's height.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 1340)
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real tall: (screen?.height ?? 1440) / unit
    readonly property real bars: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000) / unit
    property bool over: false       // opened on purpose over a fullscreen window
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool games: Games.all > 0
    function called(entry) { return entry.id.startsWith("window:") ? Kit.title(entry.app, entry.name) : entry.name }
    readonly property var signs: ({ lock: "lock", light: "sun", dark: "moon", "wi-fi": "wifi", bluetooth: "bt", "do not disturb": "dnd", "night light": "moon", "stay awake": "awake", "volume mute": "mute", sleep: "moon", "log out": "out", restart: "again", "shut down": "power", screenshot: "shot", record: "cam", timer: "clock", "power off": "power" })
    readonly property bool keys: Command.tab === "keys" && !Command.order
    readonly property int shown: Command.home ? 4 : keys ? 13 : 9
    // Where the row in that place begins and how high it is. The first place is the large one, whichever is chosen: nothing moves under the pointer.
    function top(i) { return Command.home ? 676 + 74 * i : keys ? 356 + 62 * i : i ? 506 + 100 * (i - 1) : 356 }
    function high(i) { return Command.home ? 66 : keys ? 54 : i ? 88 : 134 }
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))
    onShownChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))
    // Super+letter, from hypr/summon.lua.
    readonly property var letters: ({ brave: "b", kitty: "t", dolphin: "e", code: "c", editor: "n", steam: "g", heroic: "h", blender: "r", obs: "o", mpv: "m", bitwarden: "k", claude: "i" })
    // "2 open, 1 home": what is open of an app, and where the last one is.
    function open(app) {
        const found = [].concat(...Windows.teams.map(team => team.windows.map(w => ({ team, w })))).filter(({ w }) => { const a = Apps.of(w); return app.emblem ? a.emblem === app.emblem : a.name === app.name })
            .sort((a, b) => Windows.age(a.w) - Windows.age(b.w));
        return found.length ? `${found.length > 1 ? found.length + " open" : "open"}, ${Windows.called(found[0].team)}` : "";
    }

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
        height: root.tall
        scale: root.unit
        transformOrigin: Item.TopLeft

        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Item {
            id: page
            readonly property real tall: Math.min(1412, root.tall - 28)
            x: 42; y: 84
            width: 1246; height: tall - y
            MouseArea { anchors.fill: parent }
            Draw {
                anchors.fill: parent
                pad: 160
                on: [root.s, page.height]
                draw: (c, w, h) => {
                    const s = root.s, C = Kit.C;
                    Kit.claw(c, w * .5, h - 80, w + 150, h - 8, 70, 20); Kit.claw(c, w - 30, 476, w + 84, 96, 54, 20, Kit.SEAS);
                    Kit.sheet(c, [[40, 0], [w, 0], [w - 18, h], [0, h], [0, 44]], s.sheet, () => Kit.path(c, `M${w} 0V246C${w - 120} 216 ${w - 90} 76 ${w - 330} 0Z`, s.sheet3));
                    c.save(); c.translate(236, 216); c.scale(.86, .86); Sword.sword(c, Sword.arc(0, 0, -1.6, 16000), 1000, 100, false, true); c.restore();
                }
            }
            Spirit { visible: !Busy.guest && !Windows.bare.includes(root.screen?.name); x: 1140; y: -38; scale: 0.45; transformOrigin: Item.TopLeft }

            // ---- the kinds: the open one is cut free
            Row {
                x: 44; y: 20
                Repeater {
                    model: Command.tabs
                    Lean {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: label.implicitWidth + 46; height: 40
                        fill: on ? root.s.acc : overTab.containsMouse ? root.s.over : "transparent"
                        Mono { id: label; anchors.centerIn: parent; s: root.s; color: tab.on ? root.s.onRed : root.s.sub; font { pixelSize: 17; bold: true } text: tab.modelData }
                        MouseArea { id: overTab; anchors.fill: parent; hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                    }
                }
            }

            // ---- what is typed
            TextInput {
                id: input
                x: 260
                y: 184 - baselineOffset
                width: 730
                clip: true
                focus: true
                maximumLength: 200
                text: Command.query
                onTextEdited: Command.query = text
                color: root.s.fg
                selectionColor: root.s.acc
                selectedTextColor: root.s.onRed
                font { family: root.s.display; pixelSize: words.advanceWidth < 690 ? 118 : words.advanceWidth < 1240 ? 66 : 40 }
                // Does not blink: an open launcher that nobody uses draws nothing.
                cursorDelegate: Item { width: 26; Rectangle { x: 6; y: input.baselineOffset - height + 2; width: input.font.pixelSize > 60 ? 16 : 10; height: input.font.pixelSize * 0.75; color: root.s.caret } }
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
                    case Qt.Key_Delete: if (clip && !input.selectedText && input.cursorPosition === input.length) Clipboard.remove(clip); else event.accepted = false; break;
                    default: event.accepted = false;
                    }
                }
            }
            TextMetrics { id: words; font { family: root.s.display; pixelSize: 118 } text: input.text }
            Mono { visible: !input.text; x: 300; base: 178; s: root.s; color: root.s.muted; font.pixelSize: 20; text: Command.tab === "clipboard" ? Clipboard.rule : "an app, a window, a file, a project, a sum" }
            Mono {
                readonly property int many: Command.rows.length
                visible: !!input.text
                x: Math.min(1000, 292 + words.advanceWidth * input.font.pixelSize / 118); base: 178
                width: 1200 - x
                s: root.s; color: root.s.muted
                text: !many ? "nothing" : many > root.shown ? `${root.row + 1} of ${many}` + (x < 860 ? ", type more to narrow" : "") : many === 1 ? "one" : `${many} found`
            }
            Btn { visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); x: 1010; y: 74; s: root.s; text: "clear all but pins"; onClicked: Clipboard.forget() }

            // ---- home: the apps used most
            Repeater {
                model: 8
                Lean {
                    id: tile
                    required property int index
                    readonly property var entry: Command.tiles[index] ?? null
                    readonly property bool on: index === Command.sel
                    visible: !!entry
                    x: 44 + index % 4 * 290 - 14 * Math.floor(index / 4); y: 272 + Math.floor(index / 4) * 138
                    width: 294; height: 126; by: 16
                    ink: "#080607"
                    fill: on ? root.s.acc : root.s.row
                    tail: on ? "#e0402a" : "transparent"; tailed: 60
                    Emblem { x: 32; y: 26; width: 72; height: 72; s: root.s; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                    Big { x: 120; base: 66; width: 158; s: root.s; color: tile.on ? root.s.onRed : root.s.fg; font.pixelSize: 28; text: tile.entry?.app.name.toLowerCase() ?? "" }
                    Mono { x: 118; base: 94; width: 150; s: root.s; color: tile.on ? root.s.onRed2 : root.s.muted; font.pixelSize: 15; text: tile.entry ? root.open(tile.entry.app) || "start" : "" }
                    Key { readonly property string letter: root.letters[tile.entry?.app.emblem] ?? ""; visible: !!letter; x: 246; y: 10; s: root.s; on: tile.on; text: letter }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                        onClicked: Command.run(tile.entry)
                    }
                }
            }
            Head { visible: Command.home && Command.rows.length > 0; x: 44; y: 552; width: 1156; seam: false; s: root.s; text: Command.about === "play" ? "games" : Command.about; note: Command.about === "play" ? "all of them" : ""; link: true; onClicked: Command.show("play") }

            // ---- what was found
            Repeater {
                model: 13
                Lean {
                    id: line
                    required property int index
                    readonly property int place: index + root.first
                    readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                    readonly property bool on: place === root.row
                    readonly property bool big: height > 100
                    readonly property bool flat: height < 80          // one line, not two
                    readonly property bool asks: !!entry && Command.armed === entry.id
                    readonly property var clip: entry?.clip ?? null
                    readonly property string id: entry?.id.split(":")[0] ?? ""
                    readonly property string sort: ({ app: "app", window: "window", do: "action", key: "key", game: "game", file: "file", project: "project", web: "web", sum: "sum", clip: "clipboard" })[id] ?? ""
                    readonly property string act: ({ app: "start", window: "go there", do: "do it", key: "do it", game: "play", file: "open", project: "open", web: "search", sum: "copy", clip: "copy" })[id] ?? ""
                    readonly property color words: on ? root.s.onRed : root.s.fg
                    // In "keys" a heading where the group changes; every one above pushes the row down.
                    readonly property bool head: root.keys && !!entry && (index === 0 || entry.group !== Command.rows[place - 1]?.group)
                    readonly property int heads: { if (!root.keys) return 0; let n = 0; for (let i = root.first; i <= place; i++) if (i === root.first || Command.rows[i]?.group !== Command.rows[i - 1]?.group) n++; return n }
                    visible: !!entry
                    x: 40; y: root.top(index) - page.y + 34 * heads
                    width: 1162; height: root.high(index); by: height * 0.18
                    ink: "#080607"
                    fill: on ? root.s.acc : root.s.row
                    tail: on ? "#e0402a" : "transparent"; tailed: flat ? 180 : 250
                    Mono { visible: line.head; x: 4; y: -28; s: root.s; color: root.s.accText; font.bold: true; text: "// " + (line.entry?.group ?? "") }
                    Lean { visible: line.on; x: line.by * 0.95; width: parent.width - x; height: 5; by: 1; fill: "#ff9a78" }
                    Lean { visible: !line.on; width: line.by + 8; height: parent.height; by: line.by; fill: ({ app: "#ffb52e", do: root.s.gold, sum: root.s.sea, web: root.s.sea, game: root.s.acc })[line.id] ?? "#8b888d" }

                    readonly property real middle: big ? 78 : 62
                    Emblem { visible: !!line.entry?.app && !["file", "web", "do"].includes(line.id); x: line.middle - width / 2; anchors.verticalCenter: parent.verticalCenter; width: line.big ? 84 : line.flat ? 40 : 54; height: width; s: root.s; on: line.on; app: line.entry?.app ?? ({ emblem: "", name: " " }) }
                    Sign { readonly property string sort: ({ file: line.entry?.app?.emblem === "dolphin" ? "folder" : "file", web: "search", do: root.signs[line.entry?.name] ?? "gear", clip: line.clip?.picture ? "" : "clip" })[line.id] ?? ""; visible: !!sort; name: sort; x: line.middle - width / 2; anchors.verticalCenter: parent.verticalCenter; width: line.big ? 50 : line.flat ? 26 : 34; height: width; ink: line.words }
                    Big { visible: line.id === "sum"; x: line.middle - width / 2; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: line.on ? root.s.onRed : root.s.sea; font.pixelSize: line.big ? 76 : 50; text: "=" }
                    Item {
                        visible: !!line.clip?.picture
                        x: line.middle - 42; y: line.big ? 20 : 10; width: line.big ? 160 : 112; height: parent.height - 2 * y
                        Rectangle { anchors { fill: parent; margins: -2 } color: "#080607" }
                        Image { anchors.fill: parent; source: line.clip?.picture ?? ""; sourceSize.height: 200; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    }
                    readonly property real from: clip?.picture ? big ? 216 : 150 : id === "key" ? 30 : big ? 142 : 116
                    readonly property real till: line.clip ? pins.x - 20 : id === "key" ? caps.x : verb.x - 24
                    readonly property var keyed: flat && id === "key" ? (entry?.note ?? "").split(" + ") : []
                    Row { id: caps; x: parent.width - width - 34; anchors.verticalCenter: parent.verticalCenter; spacing: 6; Repeater { model: line.keyed; Key { required property string modelData; s: root.s; on: line.on; text: modelData } } }
                    // A name, or a text to read.
                    Big { visible: line.big && !line.entry?.plain; x: line.from; base: 62; width: line.till - x; s: root.s; color: line.words; font.pixelSize: 44; text: line.big && line.entry ? root.called(line.entry) + (line.asks ? "?" : "") : "" }
                    Mono { visible: !line.big || !!line.entry?.plain; x: line.from; base: line.big ? 60 : line.flat ? line.height / 2 + 7 : 39; width: (line.flat ? about.x - 20 : line.till) - x; s: root.s; color: line.words; font { pixelSize: line.big ? 24 : line.flat ? 18 : 20; bold: !line.clip } text: line.entry ? root.called(line.entry) + (line.asks ? "?" : "") : "" }
                    Mono { id: kind; visible: !line.flat; x: line.from - (line.big ? 4 : 3); base: line.big ? 100 : 65; s: root.s; color: line.on ? root.s.onRed2 : root.s.gold; font { pixelSize: line.big ? 17 : 15; bold: true } text: line.sort }
                    Mono {
                        id: about
                        visible: !line.keyed.length

                        x: line.flat ? line.till - width : kind.x + kind.width + 14; base: line.flat ? line.height / 2 + 6 : line.big ? 100 : 65
                        width: Math.min(implicitWidth, line.flat ? 440 : line.till - x)
                        elide: line.id === "file" ? Text.ElideMiddle : Text.ElideRight
                        s: root.s; color: line.on ? root.s.onRed2 : root.s.muted
                        font { pixelSize: line.big ? 17 : 15; bold: line.on }
                        text: line.asks ? "enter again is yes, esc is no" : line.id === "sum" ? "enter copies it" : (line.entry?.note ?? "").replace(/ · /g, ", ")
                    }
                    Mono { id: verb; visible: !line.clip; x: cap.x - width - 18; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: line.on ? root.s.onRed : root.s.sub; font.bold: line.on; text: !line.entry?.run ? "" : line.asks ? "sure?" : line.act }
                    Key { id: cap; visible: line.index < 9 && !!line.entry?.run; x: parent.width - (line.big ? 130 : 112); anchors.verticalCenter: parent.verticalCenter; width: line.on ? 84 : 72; s: root.s; on: line.on; text: line.on ? "enter" : "alt+" + (line.index + 1) }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                        onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                        onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                    }
                    Row {
                        id: pins
                        visible: !!line.clip
                        x: cap.x - width - 14; anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Btn { s: root.s; onRed: line.on; on: line.clip?.pinned ?? false; sign: "pin"; text: line.clip?.pinned ? "pinned" : "pin"; onClicked: Clipboard.pin(line.clip) }
                        Btn { s: root.s; onRed: line.on; sign: "x"; text: "delete"; onClicked: Clipboard.remove(line.clip) }
                    }
                }
            }
            Big { visible: !Command.rows.length && !Command.home; x: 60; base: 340; width: 1100; s: root.s; color: root.s.muted; text: Command.empty }

            // ---- home: the last projects, the last texts that were copied, and keys to know. For the mouse: the keys have the kinds above.
            component Bit: Lean {
                id: bit
                property var entry: null
                property string sign
                visible: !!entry
                width: 572; height: 52; by: 10
                fill: bitOver.containsMouse ? root.s.over : root.s.row
                Sign { x: 24; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: bit.sign; ink: root.s.sub }
                Mono { x: 60; anchors.verticalCenter: parent.verticalCenter; width: 480; s: root.s; font.bold: !bit.entry?.plain; text: bit.entry?.name ?? "" }
                MouseArea { id: bitOver; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(bit.entry) }
            }
            Row {
                visible: Command.home
                x: 44; y: Command.rows.length ? 896 : 560
                spacing: 12
                Column {
                    visible: Command.projects.length > 0
                    spacing: 6
                    Head { width: 566; height: 32; seam: false; s: root.s; text: "projects"; note: "all"; link: true; onClicked: Command.show("projects") }
                    Repeater { model: 3; Bit { required property int index; entry: Command.home ? Command.projects[index] ?? null : null; sign: "folder" } }
                }
                Column {
                    visible: Command.clips.length > 0
                    spacing: 6
                    Head { width: 566; height: 32; seam: false; s: root.s; text: "clipboard"; note: "all"; link: true; onClicked: Command.show("clipboard") }
                    Repeater { model: 3; Bit { required property int index; entry: Command.home ? Command.clips[index] ?? null : null; sign: entry?.clip?.pinned ? "pin" : "clip" } }
                }
            }
            Grid {
                visible: Command.home
                x: 44; y: 1136
                columns: 3
                columnSpacing: 18; rowSpacing: 10
                Repeater {
                    model: [["super+tab", "every window"], ["super+v", "clipboard"], ["super+a", "notes"], ["super+b", "app by letter"], ["super+l", "lock"], ["ctrl+k", "all keys"]]
                    Item {
                        id: hint
                        required property var modelData
                        width: 372; height: 30
                        Key { id: hintKey; s: root.s; text: hint.modelData[0] }
                        Mono { x: hintKey.width + 10; base: 20; s: root.s; color: root.s.muted; text: hint.modelData[1] }
                    }
                }
            }

            Row {
                x: 44; y: page.height - 40
                spacing: 24
                Repeater {
                    model: Command.tab === "clipboard" ? [["enter", "copy"], ["ctrl+p", "pin"], ["del", "delete"], ["alt+1-9", "that row"], ["esc", "close"]] : [["tab", "next kind"], ["up down", "choose"], ["alt+1-9", "take it at once"], ["=", "sum"], [">", "command"], ["esc", "close"]]
                    Row {
                        id: foot
                        required property var modelData
                        spacing: 9
                        Key { s: root.s; text: foot.modelData[0] }
                        Mono { height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.sub; text: foot.modelData[1] }
                    }
                }
            }
        }
    }
}
