import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/calc.js" as Calc

// The launcher: the hair opens to a wide sheet of paper. It finds on the left of it, and the settings (Panel.qml) come beside
// it a moment later. Over a fullscreen window it is one narrow column. services/Command.qml finds and does things, this draws them and reads the keys.
PanelWindow {
    id: root
    required property var t
    // Paper by day and by night.
    readonly property var k: Object.assign({}, t, { c: Object.assign({}, t.dark, t.light) })
    readonly property var c: k.c
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property real wide: (screen?.width ?? 2560) / unit
    property bool over: false       // opened on purpose over a fullscreen window, where there is no bar
    readonly property bool narrow: over || wide < 1120      // or on a screen that stands upright: the settings do not come beside it
    property real openedAt          // when the key was pressed, for the frame log
    property var still: null        // where the pointer was when it opened: only a mouse that moves chooses
    // The page of "all" shows a few of everything. Another list, or going on past its last row, takes the whole column.
    readonly property bool page: Command.tab === "all" && !Command.sum && !Command.order && row < 6
    readonly property int shown: page ? 6 : 11
    readonly property int row: Command.sel - Command.tiles.length
    readonly property var entry: Command.tiles[Command.sel] ?? Command.rows[row] ?? null
    property int first: 0           // the entry in the first row on the screen
    onRowChanged: first = Math.max(0, Math.min(Math.max(first, row - shown + 1), row))

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    readonly property bool bare: !!screen && Windows.bare.includes(screen.name)
    readonly property real under: over || bare ? 0 : 36 * unit      // the bar stays in view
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
    // The lists at the bottom come after the first frame.
    property bool settled: false
    Timer { id: lower; interval: 40; onTriggered: root.settled = true }
    onVisibleChanged: {
        // Closed a moment later: Win+X first hides this and then makes a panel of the column beside it, which must not go in between.
        if (visible) Command.open = true; else Qt.callLater(() => Command.open = root.visible);
        settled = false;
        if (visible) lower.restart(); else lower.stop();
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
    // In the place of the settings: the end of their grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: root.visible; windows: [root, Busy.guest].filter(w => w); onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.visible = false }
    Timer { id: again; interval: 50; onTriggered: grab.active = Qt.binding(() => root.visible) }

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

    component M: Mono { k: root.k }
    component Dim: Mono { k: root.k; color: root.c.muted; font.pixelSize: 14 }

    // The window lies over the bar too, clear there: with the pointer on another window than this one the keys could go away.
    MouseArea { width: root.width; height: root.under; onClicked: root.visible = false }
    Item {
        y: root.under
        width: root.width; height: root.height - y
        clip: true

        Item {
            width: root.wide
            height: 1440
            y: -root.under
            scale: root.unit
            transformOrigin: Item.TopLeft

            MouseArea { anchors.fill: parent; onClicked: root.visible = false }

            Item {
                id: sheet
                // As in the desktop, which fits 2560x1440 into the right side of the screen.
                x: root.wide - (root.narrow ? 636 : 1120)
                width: root.narrow ? 660 : 1144; height: 1440
                BorderImage { width: parent.width; height: 1440; border { left: 200; right: 200 } source: root.k.dir + "art/sheet.png" }
                MouseArea { anchors { fill: parent; leftMargin: 60; rightMargin: 50 } }

                Item {
                    x: root.narrow ? 124 : 140
                    width: 420; height: 1440

                    // ---- what is typed
                    Dim { y: 64; text: "// find" }
                    Dim { anchors.right: parent.right; y: 64; text: Command.home ? "super + space" : (Command.rows.length === 1 ? "1 hit" : Command.rows.length + " hits") }
                    TextInput {
                        id: input
                        y: 92
                        width: parent.width; height: 80
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        maximumLength: 200
                        text: Command.query
                        onTextEdited: Command.query = text
                        color: root.c.fg
                        selectionColor: root.c.fg
                        selectedTextColor: root.c.bg
                        font { family: root.k.fonts.display; pixelSize: length < 12 ? 64 : length < 20 ? 38 : 26 }
                        // Does not blink: an open launcher that nobody uses draws nothing.
                        cursorDelegate: Item { Rectangle { x: 3; y: (parent.height - height) / 2; width: 4; height: input.length < 12 ? 60 : 38; color: root.c.deep } }
                        Keys.onPressed: event => {
                            if (Command.pick(event, root.first, root.shown)) return;
                            const ctrl = event.modifiers & Qt.ControlModifier, clip = Command.tab === "clipboard" ? root.entry?.clip : null;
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
                            case Qt.Key_P: if (ctrl && clip) Clipboard.pin(clip); else event.accepted = false; break;
                            case Qt.Key_Delete: if (clip && cursorPosition === length) Clipboard.remove(clip); else event.accepted = false; break;
                            case Qt.Key_K: if (ctrl) Command.show("keys"); else event.accepted = false; break;
                            default: event.accepted = false;
                            }
                        }
                    }
                    Dim { visible: !input.text; x: 20; anchors.verticalCenter: input.verticalCenter; text: "a name, a window, a file, a sum"; font.pixelSize: 16 }

                    // ---- the lists
                    Row {
                        y: 1396
                        spacing: (420 - lists.wide) / 6
                        Repeater {
                            id: lists
                            model: Command.tabs
                            property int made: 0
                            onItemAdded: made++
                            readonly property real wide: { let all = 0; for (let i = 0; i < made; i++) all += itemAt(i)?.width ?? 0; return all }
                            M {
                                id: tab
                                required property string modelData
                                readonly property bool on: modelData === Command.tab
                                text: modelData
                                color: on || point.containsMouse ? root.c.fg : root.c.muted
                                font { pixelSize: 14; bold: on }
                                Rectangle { visible: tab.on; y: 22; width: parent.width; height: 3; color: root.c.deep }
                                MouseArea { id: point; anchors { fill: parent; margins: -7 } hoverEnabled: true; onClicked: Command.tab = tab.modelData }
                            }
                        }
                    }

                    // ---- the apps used most
                    Dim { visible: Command.home; y: 194; text: "// apps" }
                    Dim { visible: Command.home; anchors.right: parent.right; y: 194; text: "most used" }
                    Grid {
                        y: 222
                        columns: 4
                        Repeater {
                            model: 8
                            Item {
                                id: tile
                                required property int index
                                readonly property var entry: Command.tiles[index] ?? null
                                readonly property bool on: index === Command.sel
                                visible: entry
                                width: 105; height: 98
                                Rectangle { visible: tile.on; anchors { fill: parent; margins: 2 } color: root.c.fg }
                                Emblem { x: 27; y: 11; width: 50; height: 50; k: root.k; paper: !tile.on; app: tile.entry?.app ?? ({ emblem: "", name: " " }) }
                                M { y: 68; x: 5; width: 95; horizontalAlignment: Text.AlignHCenter; text: tile.entry?.app.name.toLowerCase() ?? ""; color: tile.on ? root.c.bg : root.c.fg; font.pixelSize: 14 }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onPositionChanged: event => { if (root.hover(this, event)) Command.sel = tile.index }
                                    onClicked: Command.run(tile.entry)
                                }
                            }
                        }
                    }
                    Dim { visible: Command.home; y: 440; text: Command.about === "play" ? "// games" : "// " + Command.about }
                    Dim { visible: Command.home && Command.about === "play"; anchors.right: parent.right; y: 440; text: Games.all + " installed" }

                    // ---- what was found
                    Brush {
                        visible: !Command.rows.length && text
                        y: Command.home ? 480 : 200
                        width: parent.width
                        k: root.k
                        text: { const why = Command.empty || (Command.home ? "no window is open" : ""); return why ? why[0].toUpperCase() + why.slice(1) + "." : "" }
                        wrapMode: Text.Wrap
                        font.pixelSize: 26
                    }
                    Item {
                        x: -14; y: Command.home ? 468 : 190
                        Repeater {
                            model: 11
                            Rectangle {
                                id: line
                                required property int index
                                readonly property int place: index + root.first
                                readonly property var entry: index < root.shown ? Command.rows[place] ?? null : null
                                readonly property bool on: place === root.row
                                readonly property bool asks: !!entry && Command.armed === entry.id
                                readonly property string kind: entry?.id.split(":")[0] ?? ""
                                // A key stands in the list as itself, and what it does beside it.
                                readonly property string title: !entry ? "" : kind === "key" ? entry.note : /^(app|game|do)$/.test(kind) ? entry.name.toLowerCase() : entry.name
                                readonly property var clip: entry?.clip ?? null
                                readonly property string group: Command.tab === "keys" && !Command.text && (!index || entry?.group !== Command.rows[place - 1]?.group) ? entry?.group ?? "" : ""
                                // In a list of everything each says what it is.
                                readonly property string more: !entry ? "" : asks ? "enter again: yes" : !Command.home && Command.tab === "all" && ({ app: "program", do: "action", game: "game", file: "file", project: "project" })[kind] || (kind === "key" ? entry.name : kind === "window" ? entry.note.split(" · ").pop() : entry.note) || ({ clip: "copied", app: "app" })[kind] || ""
                                visible: entry
                                y: 60 * index
                                width: 448; height: 60
                                color: on ? root.c.fg : "transparent"
                                Dim { visible: line.group; x: 14; y: 3; text: "// " + line.group; color: line.on ? root.k.dark.muted : root.c.muted }
                                Image { id: small; visible: !!line.clip?.picture; x: 14; y: 6; width: 90; height: 48; fillMode: Image.PreserveAspectCrop; source: line.clip?.picture ?? ""; sourceSize.height: 96; asynchronous: true; cache: false }
                                Emblem {
                                    visible: !!line.entry?.app
                                    x: 14; anchors.verticalCenter: parent.verticalCenter
                                    width: 34; height: 34
                                    k: root.k
                                    paper: !line.on
                                    app: line.entry?.app ?? ({ emblem: "", name: " " })
                                }
                                M {
                                    id: words
                                    x: line.entry?.app ? 62 : small.visible ? 118 : 14
                                    anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: line.group ? 10 : 0 }
                                    width: Math.min(implicitWidth, line.kind === "key" ? 210 : 420 - x - Math.min(also.implicitWidth, 130) - (line.clip ? 60 : 34))
                                    text: line.title + (line.asks ? "?" : "")
                                    color: line.on ? root.c.bg : root.c.fg
                                    font { pixelSize: 16; bold: line.asks }
                                }
                                M {
                                    id: also
                                    visible: !tools.visible
                                    anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter; verticalCenterOffset: line.group ? 10 : 0 }
                                    width: Math.min(implicitWidth, 412 - words.x - words.width - 14)
                                    text: line.more
                                    elide: line.kind === "file" || line.kind === "project" ? Text.ElideMiddle : Text.ElideRight
                                    color: line.on ? root.k.dark.muted : root.c.muted
                                    font.pixelSize: 14
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onPositionChanged: event => { if (root.hover(this, event)) Command.sel = Command.tiles.length + line.place }
                                    onClicked: { Command.sel = Command.tiles.length + line.place; Command.run(line.entry) }
                                    onWheel: event => Command.move(event.angleDelta.y < 0 ? 1 : -1)
                                }
                                // Alt and this number takes it.
                                M { visible: line.index < 9; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: line.index + 1; color: line.on ? root.k.dark.muted : root.c.line; font.pixelSize: 14 }
                                Row {
                                    id: tools
                                    visible: !!line.clip && line.on
                                    anchors { right: parent.right; rightMargin: 34; verticalCenter: parent.verticalCenter }
                                    Repeater {
                                        model: tools.visible ? [line.clip.pinned ? "unpin" : "pin", "×"] : []
                                        Rectangle {
                                            id: tool
                                            required property string modelData
                                            width: tooth.width + 14; height: 30
                                            color: here.containsMouse ? root.c.bg : root.c.fg
                                            M { id: tooth; anchors.centerIn: parent; text: tool.modelData; color: here.containsMouse ? root.c.fg : root.c.bg; font.pixelSize: tool.modelData === "×" ? 22 : 14 }
                                            MouseArea { id: here; anchors.fill: parent; hoverEnabled: true; onClicked: if (tool.modelData === "×") Clipboard.remove(line.clip); else Clipboard.pin(line.clip) }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Reading { visible: !root.page && entry; y: 880; width: 420; height: 400; k: root.k; entry: root.entry; showing: root.visible && !root.page }

                    // ---- a few of everything else
                    component Few: Column {
                        id: few
                        property string text
                        property string note
                        property var list: []
                        visible: root.page && list.length > 0
                        width: parent.width
                        Item {
                            width: parent.width; height: 32
                            Dim { text: "// " + few.text }
                            Dim { anchors.right: parent.right; text: few.note }
                        }
                        default property alias above: hold.data
                        Item { id: hold; width: parent.width; height: childrenRect.height }
                        Repeater {
                            model: root.page ? few.list : []
                            Item {
                                id: thing
                                required property var modelData
                                width: 420; height: 30
                                Rectangle { visible: point.containsMouse; anchors { fill: parent; leftMargin: -8; rightMargin: -8 } color: root.c.ghost }
                                M { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 408 - about.width); text: thing.modelData.name }
                                Dim { id: about; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 250); elide: Text.ElideMiddle; text: thing.modelData.note; font.pixelSize: 15 }
                                MouseArea { id: point; enabled: !!thing.modelData.run; anchors.fill: parent; hoverEnabled: true; onClicked: Command.run(thing.modelData) }
                            }
                        }
                    }
                    Few {
                        y: 590
                        visible: root.page && !Command.home && list.length > 0
                        text: "games"; note: "last played"
                        list: root.settled ? Command.games.slice(0, 3).map(game => ({ id: game.id, name: game.name.toLowerCase(), note: game.note.split(" · ").filter((part, i, all) => !i || i === all.length - 1).join(" · "), run: game.run })) : []
                        Row {
                            id: shops
                            readonly property var names: ["steam", "heroic", "lutris", "faugus"].filter(name => Games.counts[name])
                            bottomPadding: 16
                            spacing: names.length > 1 ? Math.min(66, (420 - 56 * names.length) / (names.length - 1)) : 0
                            Repeater {
                                model: shops.names
                                Item {
                                    required property string modelData
                                    width: 56; height: 84
                                    Emblem { width: 56; height: 56; k: root.k; paper: true; app: parent.modelData === "faugus" ? { emblem: "", name: "faugus", icon: "io.github.Faugus.faugus-launcher" } : { emblem: parent.modelData, name: parent.modelData } }
                                    M { y: 60; anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData; font.pixelSize: 14 }
                                }
                            }
                        }
                    }
                    Few { y: 860; text: "folders"; note: "in the editor"; list: root.settled ? Command.projects.slice(0, 4) : [] }
                    Few { y: 1058; text: "clipboard"; note: "super + v"; list: root.settled ? Command.clips.slice(0, 3) : [] }
                    Few { y: 1226; text: "keys"; note: "ctrl + k shows all"; list: [["super + letter", "that app, or starts it"], ["super + tab", "the parting"], ["super + 1-9", "workspace"], ["super + l", "lock"]].map(key => ({ name: key[0], note: key[1] })) }

                    // ---- the keys
                    readonly property bool clips: Command.tab === "clipboard"
                    Dim { visible: !root.page; y: 1310; text: parent.clips ? "// " + Clipboard.rule : "// keys"; width: 420; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13 }
                    Dim { visible: !root.page && !parent.clips; anchors.right: parent.right; y: 1310; text: "ctrl + k shows all" }
                    Row {
                        visible: parent.clips
                        y: 1338
                        spacing: 14
                        Btn { k: root.k; text: "clear"; onClicked: Clipboard.forget() }
                        Dim { anchors.verticalCenter: parent.verticalCenter; text: "ctrl + p pins, delete removes" }
                    }
                    Row {
                        visible: !root.page && !parent.clips
                        y: 1338
                        spacing: 20
                        Repeater {
                            model: [["tab", "next list"], ["alt + 1–9", "that row"]]
                            Row {
                                id: hint
                                required property var modelData
                                spacing: 8
                                Key { k: root.k; text: hint.modelData[0] }
                                M { anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[1]; font.pixelSize: 14 }
                            }
                        }
                    }
                }
            }
        }
    }
}
