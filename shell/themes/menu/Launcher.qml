import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// Command: the launcher. services/Command.qml finds and does things, this draws them and reads the keys.
// Everything is drawn on a sheet 1440 units high and scaled to the screen.
PanelWindow {
    id: root
    required property var t
    readonly property var c: t.dark
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property real wide: (screen?.width ?? 2560) / unit
    property bool over: false       // opened on purpose over a fullscreen window, where there is no bar
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    readonly property int shown: Command.home ? 6 : 8
    readonly property int row: Command.sel - Command.tiles.length
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    margins.top: over ? 0 : 56 * unit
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

    Item {
        width: root.wide
        height: 1440
        y: -root.margins.top
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { anchors.fill: parent; color: root.c.bg }
        MouseArea { anchors.fill: parent; onClicked: root.visible = false }

        Slant { x: root.wide - 840; lean: 320 / 1440; width: 50; height: 1440; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.deep } }
        Slant { x: root.wide - 760; lean: 320 / 1440; width: 1000; height: 1440; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc } }

        // The picture is somebody's, see wallpapers/others/README.md. Without it the slice stays black.
        Slant {
            id: slice
            x: -150; y: 59
            width: 760; height: 1381
            Item {
                anchors { fill: parent; rightMargin: 8 }
                clip: true
                Slant {
                    lean: -slice.lean
                    width: parent.width; height: parent.height
                    Image {
                        // The part of a 2048 x 1180 picture that shows, at 1.25 times its size.
                        x: 149.5
                        width: 757.5; height: 1381
                        source: Themes.pictures + "menu/panel.png"
                        sourceClipRect: Qt.rect(714, 0, 606, 1105)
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
            Display { id: head; t: root.t; text: "command"; color: root.c.fg; font.pixelSize: 150 }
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
                t: root.t
                text: ">"
                color: root.c.acc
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
                            Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc }
                        }
                    }
                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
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
                        Mono { id: name; anchors.centerIn: parent; text: tab.modelData; color: tab.on ? root.c.bg : root.c.fg; font.bold: tab.on }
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
                    Emblem { width: 96; height: 96; t: root.t; on: tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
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
        Caption {
            readonly property bool play: Command.home && Command.about === "play"
            readonly property int launchers: Object.keys(Games.counts).length
            x: Command.home ? 736 : 776
            y: Command.home ? 627 : 435
            text: Command.about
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
                    readonly property color ink: on ? root.c.bg : root.c.fg
                    visible: entry
                    x: 716 - 18 * index + (Command.home ? 0 : 41)
                    y: 86 * index
                    width: 900; height: 76
                    Rectangle { anchors.fill: parent; antialiasing: true; color: line.on ? root.c.acc : root.c.card }
                    Slant {
                        id: straight
                        lean: -line.lean
                        anchors.fill: parent
                        Emblem {
                            visible: !!line.entry?.app
                            x: 22; y: 10
                            width: 56; height: 56
                            t: root.t
                            on: line.on
                            app: line.entry?.app ?? ({ emblem: "", name: " " })
                        }
                        Mono {
                            visible: !!line.entry?.plain
                            anchors { left: parent.left; leftMargin: line.entry?.app ? 100 : 36; right: note.left; rightMargin: 24; verticalCenter: parent.verticalCenter }
                            text: line.entry?.plain ? line.entry.name : ""
                            color: line.ink
                            font.pixelSize: 20
                        }
                        Mono {
                            id: note
                            anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter }
                            width: Math.min(implicitWidth, line.entry?.plain ? 400 : Math.max(200, 740 - name.implicitWidth))
                            elide: Text.ElideMiddle
                            text: line.asks ? "enter again: yes · esc: no" : line.entry?.note ?? ""
                            color: line.on ? "#2f3d00" : root.c.muted
                        }
                    }
                    Display {
                        id: name
                        visible: !line.entry?.plain
                        t: root.t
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
                }
            }
        }

        Row {
            x: 596; y: 1208
            spacing: 28
            Chip { t: root.t; size: 14; visible: Command.tab !== "keys" || Command.sum || Command.order; key: "enter"; label: Command.sum || Command.tab === "clipboard" ? "copy" : "start"; fill: root.c.acc }
            Chip { t: root.t; size: 14; key: "↑|↓"; label: "move" }
            Chip { t: root.t; size: 14; key: "tab"; label: "next list" }
            Chip { t: root.t; size: 14; key: "ctrl k"; label: "key cheat sheet" }
            Chip { t: root.t; size: 14; key: ">"; label: "commands" }
        }

        Loader {
            active: root.over
            sourceComponent: Bar { t: root.t; width: root.wide }
        }
    }
}
