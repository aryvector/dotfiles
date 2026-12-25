import QtQuick
import qs.core

// The town of the weather, and the way to set it: one line for a dashboard. It shows the name, or "set a town" without one. A
// click opens a field in its place, with the towns it finds under it; Enter takes the first, Esc closes only the field.
//   Town { id: town; t: root.t; width: 420 }     and on the weather beside it: TapHandler { onTapped: town.open = true }
Item {
    id: root
    required property var t
    property bool open: false
    property bool up: false             // the towns stand above the field: there is no room under it
    property bool field: false          // it looks like a field while it is closed too
    property int size: 20
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    property color ink: c.fg
    property color faint: c.muted
    property color ground: c.card
    property color accent: c.accText ?? c.acc
    property string family: t.fonts[t.settings?.words ?? "mono"]
    property real radius: t.settings?.radius ? 10 : 0
    property int sel: 0
    implicitWidth: 420
    implicitHeight: size + 24
    z: open ? 1 : 0

    property Item before: null          // who had the keys
    onOpenChanged: {
        sel = 0;
        entry.text = "";
        Weather.find("");
        if (open) { before = Window.activeFocusItem; entry.forceActiveFocus() }
        else { entry.focus = false; before?.forceActiveFocus() }
    }
    function take(match) { if (match) { Weather.choose(match); open = false } }
    // Enter before the towns are there: the first is taken when they come.
    property bool eager: false
    Connections { target: Weather; function onMatchesChanged() { root.sel = 0; if (root.eager && Weather.matches.length) { root.eager = false; root.take(Weather.matches[0]) } } }

    component Words: Text {
        color: root.ink
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        font { family: root.family; pixelSize: root.size }
    }
    Rectangle {
        visible: root.open || root.field
        anchors.fill: parent
        radius: root.radius
        color: root.open ? root.ground : "transparent"
        border { width: 2; color: root.open ? root.accent : root.faint }
    }
    Words {
        id: closed
        visible: !root.open
        anchors { fill: parent; leftMargin: root.field ? 14 : 0; rightMargin: root.field ? 14 : 0 }
        text: Weather.town || "set a town"
        color: over.hovered ? root.accent : root.ink
        font.underline: !root.field && over.hovered
    }
    HoverHandler { id: over; cursorShape: root.open ? Qt.IBeamCursor : Qt.PointingHandCursor }
    TapHandler { enabled: !root.open; onTapped: root.open = true }
    TextInput {
        id: entry
        visible: root.open
        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 80
        color: root.ink; selectionColor: root.accent; selectedTextColor: root.ground
        font { family: root.family; pixelSize: root.size }
        onTextEdited: { root.eager = false; Weather.find(text) }
        onActiveFocusChanged: if (!activeFocus && root.open) root.open = false      // a click elsewhere
        Keys.onPressed: event => {
            event.accepted = true;
            const k = event.key;
            if (k === Qt.Key_Escape) root.open = false;
            else if (k === Qt.Key_Down) root.sel = Math.min(Weather.matches.length - 1, root.sel + 1);
            else if (k === Qt.Key_Up) root.sel = Math.max(0, root.sel - 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                if (Weather.matches.length) root.take(Weather.matches[root.sel]);
                else { root.eager = true; Weather.find(text, true) }
            } else event.accepted = k === Qt.Key_Tab || k === Qt.Key_Backtab;
        }
        Words { visible: !entry.text; anchors.fill: parent; text: "the name of your town"; color: root.faint }
    }

    // ---- what it found, or why there is nothing
    Rectangle {
        visible: root.open && (Weather.matches.length > 0 || Weather.searching || Weather.trouble !== "")
        y: root.up ? -height - 4 : root.height + 4
        width: parent.width; height: list.height + 8
        radius: root.radius
        color: root.ground
        border { width: 2; color: root.accent }
        MouseArea { anchors.fill: parent }
        Column {
            id: list
            x: 4; y: 4
            width: parent.width - 8
            Words { visible: !Weather.matches.length; width: parent.width; leftPadding: 10; height: root.size + 24; color: root.faint; text: Weather.searching ? "looking …" : Weather.trouble }
            Repeater {
                model: Weather.matches
                Rectangle {
                    id: match
                    required property var modelData
                    required property int index
                    width: list.width; height: root.size + 24
                    radius: root.radius
                    color: root.sel === index ? root.c.ghost : "transparent"
                    Words { id: called; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, parent.width * 0.55); text: match.modelData.name; color: root.sel === match.index ? root.accent : root.ink }
                    Words { anchors { left: called.right; leftMargin: 12; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignRight; text: match.modelData.where; color: root.faint; font.pixelSize: Math.max(14, root.size - 4) }
                    HoverHandler { onHoveredChanged: if (hovered) root.sel = match.index }
                    TapHandler { onTapped: root.take(match.modelData) }
                }
            }
        }
    }
}
