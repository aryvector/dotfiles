import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc
import "skin.js" as Skin

// Command: the launcher. services/Command.qml finds and does things, this draws them and reads the keys.
// Everything is drawn on a sheet 1440 units high and scaled to the screen.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property bool roomy: !screen || screen.width >= 1.55 * screen.height      // else the words stand alone, without the picture and config
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / (roomy ? 2454 : 1200))
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real tall: (screen?.height ?? 1440) / unit
    readonly property real under: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000) * 56      // the bar
    property bool over: false       // opened on purpose over a fullscreen window, where there is no bar
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property bool keys: Command.tab === "keys" && !Command.order && !Command.sum
    readonly property int shown: Command.home ? 6 : keys ? 7 : 8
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

    component Mono: Text { color: root.c.muted; textFormat: Text.PlainText; elide: Text.ElideRight; font { family: root.t.fonts.mono; pixelSize: 14; features: ({ calt: 0 }) } }
    // "// apps · most used", with a Japanese word in the middle.
    component Caption: Row {
        property string text
        property string japanese
        property string more
        spacing: 9
        Mono { text: "// " + parent.text; font.letterSpacing: 1.1 }
        Mono { visible: text; text: parent.japanese; font { family: "Noto Sans CJK JP"; weight: Font.Black } }
        Mono { visible: text; text: parent.more; font.letterSpacing: 1.1 }
    }

    // The window lies over the bar too, clear there: with the pointer on another window than this one the keys could go away.
    MouseArea { width: root.width; height: page.y; onClicked: root.visible = false }
    Item {
        id: page
        y: root.over ? 0 : root.under
        width: root.width
        height: root.height - y
        clip: true

        Item {
            x: root.roomy ? 0 : -560 * root.unit
            width: root.wide - x / root.unit
            height: root.tall
            y: -parent.y
            scale: root.unit
            transformOrigin: Item.TopLeft

            Rectangle { anchors.fill: parent; color: root.c.bg }
            MouseArea { anchors.fill: parent; onClicked: root.visible = false }

            Slant { visible: root.roomy; x: root.wide - 840; lean: 320 / 1440; width: 50; height: root.tall; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.deep } }
            Slant { visible: root.roomy; x: root.wide - 760; lean: 320 / 1440; width: 1000; height: root.tall; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.slab } }

            // The picture is somebody's, see wallpapers/others/README.md. Without it the slice stays black.
            Slant {
                id: slice
                visible: root.roomy
                x: -150; y: 59
                width: 760; height: root.tall - y
                Item {
                    anchors { fill: parent; rightMargin: 8 }
                    clip: true
                    Slant {
                        lean: -slice.lean
                        width: parent.width; height: parent.height
                        Image {
                            // The part of a 2048 x 1180 picture that shows, at 1.25 times its size.
                            x: 149.5
                            width: 757.5; height: slice.height
                            source: Themes.pictures + "menu/panel.png"
                            sourceClipRect: Qt.rect(714, 0, 606, slice.height / 1.25)
                            smooth: false
                        }
                    }
                }
                Rectangle { anchors.right: parent.right; width: 8; height: parent.height; antialiasing: true; color: root.c.fg }
            }

            Slant {
                lean: 0.1405
                x: 858; y: 92
                width: head.width; height: 150
                Display { id: head; t: root.s; text: "command"; color: root.c.fg; font.pixelSize: 150 }
                Text {
                    anchors { left: head.right; leftMargin: 20; bottom: parent.bottom; bottomMargin: 15 }
                    text: "起動"
                    color: root.c.fg
                    font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 32 }
                }
            }

            Slant {
                id: field
                x: 800; y: 268
                width: 900; height: 84
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.bg; border { width: 4; color: root.c.fg } }
                MouseArea { anchors.fill: parent }
                Display {
                    id: arrow
                    x: 40
                    anchors.verticalCenter: parent.verticalCenter
                    t: root.s
                    text: ">"
                    color: root.c.accText
                    font.pixelSize: 52
                }
                Slant {
                    lean: -field.lean
                    anchors { left: arrow.right; leftMargin: 18; right: parent.right; rightMargin: 40; top: parent.top; bottom: parent.bottom }
                    TextInput {
                        id: input
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        maximumLength: 200
                        text: Command.query
                        onTextEdited: Command.query = text
                        color: root.c.fg
                        selectionColor: root.c.deep
                        font { family: root.t.fonts.mono; pixelSize: 24 }
                        // Does not blink: an open launcher that nobody uses draws nothing.
                        cursorDelegate: Item {
                            Slant {
                                y: (parent.height - height) / 2
                                width: input.cursorPosition === input.length ? 22 : 3
                                height: 48
                                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.accText }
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
                            case Qt.Key_Delete: if (clip && !input.selectedText && input.cursorPosition === input.length) Clipboard.remove(clip); else event.accepted = false; break;
                            default: event.accepted = false;
                            }
                        }
                    }
                    Mono {
                        visible: !input.text
                        x: 40
                        anchors.verticalCenter: parent.verticalCenter
                        text: "a name, a window, a file, = 2+2 or > lock"
                        font.pixelSize: 16
                    }
                }
            }

            Row {
                x: 800; y: 376
                spacing: 8
                Repeater {
                    model: Command.tabs
                    Slant {
                        id: tab
                        required property string modelData
                        readonly property bool on: modelData === Command.tab
                        width: name.implicitWidth + 32; height: 32
                        Rectangle { anchors.fill: parent; antialiasing: true; color: tab.on ? root.c.acc : "transparent"; border { width: tab.on ? 0 : 2; color: root.c.fg } }
                        Slant {
                            lean: -parent.lean
                            anchors.fill: parent
                            Mono { id: name; anchors.centerIn: parent; text: tab.modelData; color: tab.on ? root.c.black : root.c.fg; font.bold: tab.on }
                        }
                        MouseArea { anchors.fill: parent; onClicked: Command.tab = tab.modelData }
                    }
                }
            }

            // the apps used most
            Caption { visible: Command.home; x: 776; y: 435; text: "apps · most used" }
            Row {
                x: 770; y: 468
                spacing: 14
                Repeater {
                    model: 8
                    Item {
                        id: tile
                        required property int index
                        readonly property var entry: Command.tiles[index] ?? null
                        readonly property bool on: index === Command.sel
                        visible: entry
                        width: 96; height: 124
                        Emblem { width: 96; height: 96; t: root.s; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                        Mono {
                            y: 103
                            width: 104
                            x: -4
                            horizontalAlignment: Text.AlignHCenter
                            text: tile.entry?.app.name.toLowerCase() ?? ""
                            color: root.c.fg
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                            onClicked: Command.run(tile.entry)
                        }
                    }
                }
            }

            // the rows
            Press { visible: Command.tab === "clipboard" && Clipboard.items.some(item => !item.pinned); x: 1490; y: 424; height: 32; t: root.s; text: "clear"; onClicked: Clipboard.forget() }
            Caption {
                visible: !root.keys || !Command.rows.length
                readonly property bool play: Command.home && Command.about === "play"
                readonly property int launchers: Object.keys(Games.counts).length
                x: Command.home ? 736 : 776
                y: Command.home ? 627 : 435
                text: Command.tab === "clipboard" && !Command.order && !Command.sum ? Clipboard.rule : Command.about
                japanese: play ? "遊ぶ" : ""
                more: play ? `· ${launchers} launcher${launchers === 1 ? "" : "s"}, ${Games.all} game${Games.all === 1 ? "" : "s"}`
                    : !Command.home && Command.rows.length > root.shown ? `· ${root.row + 1} of ${Command.rows.length}` : ""
            }
            Mono { visible: !Command.rows.length; x: 776; y: Command.home ? 670 : 480; text: Command.empty; font.pixelSize: 16 }
            Item {
                id: rows
                y: Command.home ? 660 : 468
                Repeater {
                    model: 8
                    Slant {
                        id: line
                        required property int index
                        readonly property int place: index + root.first
                        readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                        readonly property bool on: place === root.row
                        readonly property bool asks: !!entry && Command.armed === entry.id
                        readonly property color ink: on ? root.c.black : root.c.fg
                        visible: entry
                        readonly property var clip: entry?.clip ?? null
                        readonly property string sort: Command.tab === "all" && !Command.home ? ({ app: "program", window: "window", do: "action", key: "key", game: "game", file: "file", project: "project", web: "web" })[entry?.id.split(":")[0] ?? ""] ?? "" : ""
                        // In "keys" a heading where the group changes; every one above pushes the row down.
                        readonly property bool head: root.keys && !!entry && (index === 0 || entry.group !== Command.rows[place - 1]?.group)
                        readonly property int heads: { if (!root.keys) return 0; let n = 0; for (let i = root.first; i <= place; i++) if (i > root.first && Command.rows[i]?.group !== Command.rows[i - 1]?.group) n++; return n }
                        x: 716 - 18 * index + (Command.home ? 0 : 41) - 9 * heads
                        y: 86 * index + 40 * heads
                        width: 900; height: 76
                        Rectangle { anchors.fill: parent; antialiasing: true; color: line.on ? root.c.acc : root.c.card }
                        Mono { visible: line.head; x: 24; y: -24; text: "// " + (line.entry?.group ?? ""); color: root.c.accText; font { pixelSize: 16; letterSpacing: 1.1 } }
                        // With Alt it takes the row.
                        Mono { visible: !!line.entry?.run; x: -34; anchors.verticalCenter: parent.verticalCenter; text: line.index + 1; color: line.on ? root.c.accText : root.c.muted; font.pixelSize: 18 }
                        Slant {
                            id: straight
                            lean: -line.lean
                            anchors.fill: parent
                            Emblem {
                                visible: !!line.entry?.app
                                x: 22; y: 10
                                width: 56; height: 56
                                t: root.s
                                on: line.on
                                app: line.entry?.app ?? ({ emblem: "", name: " " })
                            }
                            Mono {
                                visible: !!line.entry?.plain
                                anchors { left: parent.left; leftMargin: line.clip?.picture ? 176 : line.entry?.app ? 100 : 36; right: note.left; rightMargin: 24; verticalCenter: parent.verticalCenter }
                                text: line.entry?.plain ? line.entry.name : ""
                                color: line.ink
                                font.pixelSize: 20
                            }
                            Mono {
                                id: note
                                anchors { right: parent.right; rightMargin: line.clip ? hold.width + 50 : 36; verticalCenter: parent.verticalCenter }
                                width: Math.min(implicitWidth, line.clip ? 200 : line.entry?.plain ? 400 : Math.max(200, 740 - name.implicitWidth))
                                elide: Text.ElideMiddle
                                text: line.asks ? "enter again: yes · esc: no" : [line.sort, line.entry?.note ?? ""].filter(part => part).join(" · ")
                                color: line.on ? "#2f3d00" : root.c.muted
                            }
                            Rectangle {
                                visible: !!line.clip?.picture
                                x: 26; y: 8
                                width: 130; height: 60
                                color: root.c.bg
                                border { width: 2; color: line.ink }
                                Image { anchors { fill: parent; margins: 2 } source: line.clip?.picture ?? ""; sourceSize.height: 160; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                            }
                        }
                        Display {
                            id: name
                            visible: !line.entry?.plain
                            t: root.s
                            x: line.entry?.app ? 100 : 36
                            anchors.verticalCenter: parent.verticalCenter
                            width: 900 - x - note.width - 60
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: line.entry && !line.entry.plain ? line.entry.name + (line.asks ? "?" : "") : ""
                            color: line.ink
                            font.pixelSize: 44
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
                            anchors { right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter }
                            spacing: 10
                            Press { lean: 0; t: root.s; height: 36; edge: line.ink; ground: line.on ? ({ fg: root.c.black, bg: root.c.acc }) : root.c; text: line.clip?.pinned ? "unpin" : "pin"; onClicked: Clipboard.pin(line.clip) }
                            Press { lean: 0; t: root.s; height: 36; edge: line.ink; ground: line.on ? ({ fg: root.c.black, bg: root.c.acc }) : root.c; text: "delete"; onClicked: Clipboard.remove(line.clip) }
                        }
                    }
                }
            }

            Row {
                x: 596; y: 1208
                spacing: 28
                Chip { t: root.s; size: 14; visible: Command.tab !== "keys" || Command.sum || Command.order; key: "enter"; label: Command.sum || Command.tab === "clipboard" ? "copy" : "start"; fill: root.c.acc }
                Chip { t: root.s; size: 14; key: "↑|↓"; label: "move" }
                Chip { t: root.s; size: 14; key: "tab"; label: "next list" }
                Chip { t: root.s; size: 14; key: "ctrl k"; label: "key cheat sheet" }
                Chip { t: root.s; size: 14; visible: Command.tab !== "clipboard"; key: ">"; label: "commands" }
                Chip { t: root.s; size: 14; visible: Command.tab === "clipboard"; key: "ctrl p"; label: "pin" }
                Chip { t: root.s; size: 14; visible: Command.tab === "clipboard"; key: "del"; label: "delete" }
            }

            Loader {
                active: root.over
                sourceComponent: Bar { t: root.s; x: root.roomy ? 0 : 560; width: root.wide }
            }
        }
    }
}
