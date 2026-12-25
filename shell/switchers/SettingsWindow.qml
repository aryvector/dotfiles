import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The settings: one window for every theme, in the colours, the fonts and the corners of the one that is on. What it
// looks like stands under "settings" in the theme.json. SettingsRows.qml says what can be set, SettingsFrame.qml draws
// the edge. The keys and the mouse share one mark, `sel`. Sizes are in 1/1440 of the screen height.
PanelWindow {
    id: root
    readonly property var t: Themes.of(Themes.now.theme)
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property var s: Object.assign({ edge: "fg", line: 2, radius: 0, head: "plain", on: ["fg", "bg"], big: "display", words: "mono", size: 46 }, t.settings)
    function colour(name) { return !name ? "transparent" : name[0] === "#" ? name : c[name] }
    readonly property color accent: c.accText ?? c.acc
    readonly property color hair: Qt.alpha(c.fg, 0.16)      // some themes draw `line` in full ink
    readonly property color fill: colour(s.on[0])
    readonly property color inFill: colour(s.on[1])
    readonly property real corner: s.radius ? Math.max(6, s.radius - 6) : 0
    readonly property real unit: screen.height / 1440
    property real openedAt: Date.now()

    readonly property var rows: list.rows
    property int sel: 0
    property string opened: ""      // the row whose choices stand under it
    readonly property var lines: [].concat(...rows.map(row => row.id !== opened ? [row] : [row, ...row.all.map(one => ({ id: "one " + one.id, name: one.name, note: "", kind: "one", on: one.id === row.now, run: () => { row.set(one.id); aim(row.id); opened = "" } }))]))
    readonly property var line: lines[sel] ?? null
    function aim(id) { sel = Math.max(0, lines.findIndex(line => line.id === id)) }
    onLinesChanged: if (sel >= lines.length) sel = Math.max(0, lines.length - 1)
    function solid(line) { return line && line.kind !== "head" }
    function step(by) {
        let i = sel + by;
        while (lines[i] && !solid(lines[i])) i += by;
        if (lines[i]) sel = i;
        view.positionViewAtIndex(sel, ListView.Contain);
    }
    function turn(by) {
        if (!line) return;
        if (line.kind === "switch" && line.on !== by > 0) press(line);
        if (line.kind === "step") line.by(by);
        if (line.kind === "choice") { const i = line.all.findIndex(one => one[0] === line.value) + by; if (line.all[i]) line.set(line.all[i][0]) }
    }
    function press(line) {
        if (line.kind === "switch") line.set(!line.on);
        else if (line.kind === "button" || line.kind === "one") line.run();
        else if (line.kind === "pick") opened = opened === line.id ? "" : line.id;
        else if (line.kind === "choice") line.set(line.all[(line.all.findIndex(one => one[0] === line.value) + 1) % line.all.length][0]);
        else if (line.kind === "town") view.itemAtIndex(sel)?.type();
    }
    function go(by) { const all = Settings.sections; Settings.section = all[(all.indexOf(Settings.section) + by + all.length) % all.length] }
    function leave() { if (opened) { aim(opened); opened = "" } else Settings.open = false }
    Connections { target: Settings; function onSectionChanged() { root.opened = ""; root.sel = Math.max(0, root.lines.findIndex(root.solid)); Settings.said = ""; view.positionViewAtBeginning() } }

    SettingsRows { id: list }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-settings"
    Component.onCompleted: { Themes.loadFonts(t.id); Busy.popout = root }
    Component.onDestruction: if (Busy.popout === root) Busy.popout = null
    onVisibleChanged: if (!visible) Settings.open = false       // another screen of ours was opened
    onTChanged: Themes.loadFonts(t.id)
    // The end of the grab of the launcher or the config panel can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: true; windows: [root]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else Settings.open = false }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: true; Component.onDestruction: running = false } }

    component Words: Text {
        color: root.c.fg
        textFormat: Text.PlainText
        verticalAlignment: Text.AlignVCenter
        font { family: root.t.fonts[root.s.words]; pixelSize: 20; features: { "calt": 0 } }
    }
    component Button: Rectangle {
        id: button
        property string text
        property bool on: false
        signal clicked
        width: label.implicitWidth + 36; height: 44
        radius: Math.min(root.corner, height / 2)
        color: on ? root.fill : hover.hovered ? root.c.ghost : "transparent"
        border { width: root.s.line > 1 ? 2 : 1; color: on ? root.fill : root.c.muted }
        Words { id: label; anchors.centerIn: parent; text: button.text; color: button.on ? root.inFill : root.c.fg; font.pixelSize: 18 }
        HoverHandler { id: hover }
        TapHandler { onTapped: button.clicked() }
    }

    Rectangle { anchors.fill: parent; color: root.c.bg; opacity: 0.55; MouseArea { anchors.fill: parent; onClicked: Settings.open = false; onWheel: {} } }
    Item {
        id: sheet
        readonly property real room: root.width / root.unit
        anchors.centerIn: parent
        width: Math.max(1100, Math.min(1480, room - 60)); height: 1040
        // A screen that stands upright is not wide enough for 1480.
        scale: root.unit * Math.min(1, (room - 60) / 1100)
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            const k = event.key;
            if (k === Qt.Key_Escape) root.leave();
            else if (k === Qt.Key_Tab || k === Qt.Key_PageDown) root.go(1);
            else if (k === Qt.Key_Backtab || k === Qt.Key_PageUp) root.go(-1);
            else if (k === Qt.Key_Down) root.step(1);
            else if (k === Qt.Key_Up) root.step(-1);
            else if (k === Qt.Key_Right) root.turn(1);
            else if (k === Qt.Key_Left) root.turn(-1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) { if (root.line) root.press(root.line) }
            else event.accepted = false;
        }
        MouseArea { anchors.fill: parent; onClicked: sheet.forceActiveFocus() }     // a click beside a button is not a click elsewhere

        SettingsFrame { anchors.fill: parent; w: root; section: list.title(Settings.section) }

        // ---- the sections
        Column {
            x: 32; y: 132
            width: 316
            spacing: 6
            Repeater {
                model: Settings.sections
                Rectangle {
                    id: tab
                    required property string modelData
                    readonly property bool on: Settings.section === modelData
                    width: parent.width; height: 62
                    radius: root.corner
                    color: on ? root.fill : over.hovered ? root.c.ghost : "transparent"
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -(root.s.lean ?? 0), 0, (root.s.lean ?? 0) * 31, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Rectangle { visible: tab.on && !!root.s.slip; z: -1; x: 5; y: 5; width: parent.width; height: parent.height; color: root.colour(root.s.slip) }
                    Rectangle { visible: tab.on && !!root.s.slip; anchors.fill: parent; color: root.fill }
                    Words {
                        anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                        text: list.title(tab.modelData)
                        color: tab.on ? root.inFill : root.c.fg
                        font { family: root.t.fonts[root.s.names ?? root.s.words]; pixelSize: root.s.nameSize ?? 22; capitalization: root.s.caps ? Font.AllUppercase : Font.MixedCase }
                    }
                    HoverHandler { id: over }
                    TapHandler { onTapped: { Settings.section = tab.modelData; sheet.forceActiveFocus() } }
                }
            }
        }
        Rectangle { x: 372; y: 132; width: 1; height: parent.height - 132 - 84; color: root.hair }

        // ---- the rows
        ListView {
            id: view
            x: 396; y: 124
            width: parent.width - x - 32; height: parent.height - y - 80
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // By name, so that a row stays the same item while its value changes.
            model: ScriptModel { values: root.lines.map(line => line.id) }
            delegate: Item {
                id: row
                required property string modelData
                required property int index
                property var line: ({})
                readonly property var now: root.lines.find(line => line.id === modelData)
                onNowChanged: if (now) line = now       // a row that goes keeps its last words
                readonly property bool on: root.sel === index
                readonly property bool head: line.kind === "head"
                function type() { if (town.item) town.item.open = true }
                z: town.item?.open ? 1 : 0          // the towns it finds lie over the rows below
                width: ListView.view.width - 16
                height: head ? 58 : line.kind === "one" ? 52 : line.kind === "line" ? Math.max(48, says.height + 24) : 92
                Rectangle { anchors { fill: parent; topMargin: 2; bottomMargin: 2 } visible: row.on && !row.head; radius: root.corner; color: root.c.ghost }
                Rectangle { visible: row.on && !row.head && !root.corner; width: 4; height: parent.height - 4; y: 2; color: root.accent }
                Rectangle { visible: !row.on && row.index > 0 && line.kind !== "one" && root.sel !== row.index - 1; width: parent.width; height: 1; color: root.hair }
                HoverHandler { onPointChanged: if (!row.head && root.sel !== row.index) root.sel = row.index }
                TapHandler { enabled: ["pick", "one"].includes(row.line.kind); onTapped: root.press(row.line) }

                Column {
                    id: says
                    x: row.line.kind === "one" ? 56 : 20
                    width: (row.line.kind === "line" ? parent.width * 0.62 : parent.width - controls.width - 48) - x
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Words { width: parent.width; elide: Text.ElideRight; wrapMode: Text.Wrap; maximumLineCount: row.line.kind === "line" ? 2 : 1; text: row.line.name ?? ""; color: row.line.alarm || row.head ? root.accent : root.c.fg; font.pixelSize: row.head ? 20 : 23 }
                    Words { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: row.line.note ?? ""; color: root.c.muted; font.pixelSize: 17 }
                }
                // the one that is chosen of a list
                Rectangle {
                    visible: row.line.kind === "one"
                    x: 24; anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18; radius: root.s.radius ? 9 : 0
                    color: "transparent"
                    border { width: 2; color: row.line.on ? root.accent : root.c.muted }
                    Rectangle { visible: !!row.line.on; anchors { fill: parent; margins: 5 } radius: parent.radius; color: root.accent }
                }

                Row {
                    id: controls
                    anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    Repeater {
                        model: row.line.kind === "choice" ? row.line.all.length : 0
                        Button { required property int index; readonly property var one: row.line.all[index] ?? ["", ""]; text: one[1]; on: one[0] === row.line.value; onClicked: row.line.set(one[0]) }
                    }
                    Words { visible: row.line.kind === "switch"; height: 36; text: row.line.on ? "on" : "off"; color: row.line.on ? root.c.fg : root.c.muted; font.pixelSize: 18; rightPadding: 6 }
                    Rectangle {
                        visible: row.line.kind === "switch"
                        width: 68; height: 36
                        radius: root.s.radius ? 18 : 0
                        color: row.line.on ? root.fill : "transparent"
                        border { width: 2; color: row.line.on ? root.fill : root.c.muted }
                        Rectangle {
                            x: row.line.on ? 38 : 8; anchors.verticalCenter: parent.verticalCenter
                            width: 22; height: 22
                            radius: root.s.radius ? 11 : 0
                            color: row.line.on ? root.inFill : root.c.muted
                            Behavior on x { enabled: Look.motion === "full"; NumberAnimation { duration: 90 } }
                        }
                        TapHandler { onTapped: root.press(row.line) }
                    }
                    Button { visible: row.line.kind === "step"; text: "−"; onClicked: row.line.by(-1) }
                    Words { visible: ["step", "line", "pick"].includes(row.line.kind); height: 44; width: row.line.kind === "step" ? 110 : Math.min(implicitWidth, row.width * 0.4); elide: Text.ElideRight; horizontalAlignment: row.line.kind === "step" ? Text.AlignHCenter : Text.AlignRight; text: row.line.value ?? ""; color: row.line.kind === "line" && !row.line.alarm ? root.c.muted : row.line.alarm ? root.accent : root.c.fg; font.pixelSize: 18 }
                    Button { visible: row.line.kind === "step"; text: "+"; onClicked: row.line.by(1) }
                    Words { visible: row.line.kind === "pick"; height: 44; text: root.opened === row.line.id ? "▴" : "▾"; color: root.c.fg; font.pixelSize: 26 }
                    Button { visible: row.line.kind === "button"; text: row.line.value ?? ""; onClicked: row.line.run() }
                    Loader { id: town; active: row.line.kind === "town"; visible: active; sourceComponent: Town { t: root.t; width: 460; field: true } }
                }
            }
        }

        // ---- what the last change said, or the keys
        Words {
            anchors { left: parent.left; leftMargin: 396; right: parent.right; rightMargin: 40; bottom: parent.bottom; bottomMargin: 24 }
            height: 32
            elide: Text.ElideRight
            color: Settings.said ? root.accent : root.c.muted
            font.pixelSize: 16
            text: Settings.working ? "one moment …" : Settings.said || "↑ ↓ row     ← → change     enter choose     tab next page     esc close"
        }
    }
}
